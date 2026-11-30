class_name Arbeidsreiser
extends RefCounted
## Fordeler arbeidssøkere til jobber i hele personer per bydel og samfunnsgruppe.


static func beregn(m: Bymodell) -> Dictionary:
	var regler: Dictionary = m.regler_folk["arbeid"]
	var bydeler := _bydeler(m, regler)
	var bor := {}
	for s in m.strok:
		if not bor.has(s["bydel"]):
			bor[s["bydel"]] = {}
		for gruppe in Samfunn.ider(m):
			bor[s["bydel"]][gruppe] = float(bor[s["bydel"]].get(gruppe, 0.0)) + Samfunn.folk_i(m, s, gruppe)
	var grupper := {}
	var vekter := {}
	var minst: Dictionary = regler["minst_reiser"]
	for fra in bydeler:
		for gruppe in Samfunn.ider(m):
			var id: String = "%s/%s" % [fra, gruppe]
			grupper[id] = {"bydel": fra, "gruppe": gruppe, "minst": float(minst[gruppe]),
					"lokalt": 0, "pendlere": 0, "reisemaal": {}}
			vekter[id] = float(bor.get(fra, {}).get(gruppe, 0.0))

	var antall := roundi(Befolkning.folk_totalt(m) * float(regler["andel_i_arbeid"]))
	var sokere := Befolkning.fordel_helt(antall, vekter)
	var reserver := {}
	var ledige := {}
	for fra in bydeler:
		ledige[fra] = bydeler[fra]["jobber"]
	for id in grupper:
		grupper[id]["sokere"] = sokere[id]
		reserver[id] = ceili(int(sokere[id]) * float(grupper[id]["minst"]))

	# Finn reiser til dem som minst må ut, fyll lokale jobber, og bruk resten hvor det er plass.
	_pendle(grupper, bydeler, ledige, reserver)
	_lokalt(grupper, ledige)
	var behov := {}
	for id in grupper:
		var g: Dictionary = grupper[id]
		behov[id] = int(g["sokere"]) - int(g["lokalt"]) - int(g["pendlere"])
	_pendle(grupper, bydeler, ledige, behov)
	_lokalt(grupper, ledige)

	var sysselsatte := 0
	for g: Dictionary in grupper.values():
		var hjem: Dictionary = bydeler[g["bydel"]]
		g["uten_arbeid"] = int(g["sokere"]) - int(g["lokalt"]) - int(g["pendlere"])
		hjem["grupper"][g["gruppe"]] = g
		for felt in ["sokere", "lokalt", "pendlere", "uten_arbeid"]:
			hjem[felt] += g[felt]
		for til in g["reisemaal"]:
			var reiser := int(g["reisemaal"][til])
			hjem["reisemaal"][til] = int(hjem["reisemaal"].get(til, 0)) + reiser
			bydeler[til]["innpendlere"] += reiser
		sysselsatte += int(g["lokalt"]) + int(g["pendlere"])
	return {"bydeler": bydeler, "sokere": antall, "sysselsatte": sysselsatte}


static func _bydeler(m: Bymodell, regler: Dictionary) -> Dictionary:
	var bydeler := {}
	var privat := Befolkning.fordel_helt(maxi(0, roundi(m.privat_arbeid)), regler["private_jobber_bydel"])
	var per_fabrikk := int(regler["jobber_per_fabrikk"])
	for id in m.data["bydeler"]:
		bydeler[id] = {"folk": 0, "jobber": privat.get(id, 0), "midt": Vector2.ZERO,
				"transport": 0.0, "vekt": 0.0, "sokere": 0, "lokalt": 0, "pendlere": 0,
				"innpendlere": 0, "uten_arbeid": 0, "reisemaal": {}, "grupper": {}}
	for s in m.strok:
		var bydel: Dictionary = bydeler[s["bydel"]]
		var vekt := maxf(1.0, float(s["folk"]))
		bydel["folk"] += int(s["folk"])
		bydel["midt"] += s["midt"] * vekt
		var transport := float(m.regler_lk["strok"][s["id"]]["transport"]) + m.tiltakseffekt(s, "transport")
		bydel["transport"] += clampf((transport + Innovasjon.sum_i(m, "forhold", "transport")) / 100.0, 0.0, 1.0) * vekt
		bydel["vekt"] += vekt
		for t in s["tomter"]:
			if t["spiller"] and t["bygg"] == "fabrikk":
				bydel["jobber"] += per_fabrikk
	for bydel: Dictionary in bydeler.values():
		var vekt := maxf(1.0, float(bydel["vekt"]))
		bydel["midt"] /= vekt
		bydel["transport"] /= vekt
	return bydeler


## Alle bydeler konkurrerer om de samme jobbene. Overtegnede reisemål fordeler
## plassene forholdsmessig, og de som mangler en plass prøver de ledige målene igjen.
static func _pendle(grupper: Dictionary, bydeler: Dictionary, ledige: Dictionary, behov: Dictionary) -> void:
	while true:
		var onsker := {}
		for id in grupper:
			var g: Dictionary = grupper[id]
			if int(behov[id]) <= 0:
				continue
			var fra: String = g["bydel"]
			var vekter := {}
			for til in ledige:
				var antall := int(ledige[til])
				if til == fra or antall == 0:
					continue
				var avstand: float = bydeler[fra]["midt"].distance_to(bydeler[til]["midt"])
				var transport := (float(bydeler[fra]["transport"]) + float(bydeler[til]["transport"])) / 2.0
				var andel := float(antall) / maxf(1.0, float(bydeler[til]["jobber"]))
				vekter[til] = antall * sqrt(andel) / (1.0 + avstand / (55.0 + 85.0 * transport))
			var forslag := Befolkning.fordel_helt(int(behov[id]), vekter)
			for til in forslag:
				if int(forslag[til]) <= 0:
					continue
				if not onsker.has(til):
					onsker[til] = {}
				onsker[til][id] = forslag[til]
		if onsker.is_empty():
			return
		for til in onsker:
			var onsket := 0
			for antall in onsker[til].values():
				onsket += int(antall)
			var plass := mini(onsket, int(ledige[til]))
			var tildelt := Befolkning.fordel_helt(plass, onsker[til])
			for id in tildelt:
				var antall := int(tildelt[id])
				if antall == 0:
					continue
				var g: Dictionary = grupper[id]
				g["reisemaal"][til] = int(g["reisemaal"].get(til, 0)) + antall
				g["pendlere"] += antall
				behov[id] -= antall
			ledige[til] -= plass


## Lokale plasser har et tak avledet av reisene som faktisk fikk en jobb.
## Slik gjelder minsteandelen også når det er færre jobber enn arbeidssøkere.
static func _lokalt(grupper: Dictionary, ledige: Dictionary) -> void:
	for bydel in ledige:
		if int(ledige[bydel]) == 0:
			continue
		var vekter := {}
		var onsket := 0
		for id in grupper:
			var g: Dictionary = grupper[id]
			if g["bydel"] != bydel:
				continue
			var pendlere := int(g["pendlere"])
			var minst := float(g["minst"])
			var tak := int(g["sokere"]) - pendlere
			if minst > 0.0:
				tak = mini(tak, floori(pendlere / minst - pendlere + 0.000001))
			var mulig := maxi(0, tak - int(g["lokalt"]))
			vekter[id] = mulig
			onsket += mulig
		var plass := mini(onsket, int(ledige[bydel]))
		var tildelt := Befolkning.fordel_helt(plass, vekter)
		for id in tildelt:
			grupper[id]["lokalt"] += tildelt[id]
		ledige[bydel] -= plass


static func forklaring(m: Bymodell, id: String) -> String:
	var bydel: Dictionary = m.arbeidsreiser["bydeler"][id]
	var linjer := PackedStringArray([
		"%s arbeidsplasser i bydelen. %s arbeidssøkere bor her." % [Bymodell.tusen(bydel["jobber"]), Bymodell.tusen(bydel["sokere"])],
		"%s jobber lokalt, %s reiser ut, %s står uten arbeid." % [
			Bymodell.tusen(bydel["lokalt"]), Bymodell.tusen(bydel["pendlere"]), Bymodell.tusen(bydel["uten_arbeid"])],
	])
	var maal: Dictionary = bydel["reisemaal"]
	if not maal.is_empty():
		linjer.append("")
		linjer.append("Hvor pendlerne reiser")
		var sortert := maal.keys()
		sortert.sort_custom(func(a, b): return int(maal[a]) > int(maal[b]))
		for til in sortert:
			linjer.append("%s: %s (%d %%)" % [m.data["bydeler"][til]["navn"], Bymodell.tusen(maal[til]),
				roundi(100.0 * int(maal[til]) / maxf(1.0, float(bydel["pendlere"])))])
	linjer.append("")
	linjer.append("Pendlerandel etter gruppe, blant dem som har jobb")
	for id_gruppe in bydel["grupper"]:
		var g: Dictionary = bydel["grupper"][id_gruppe]
		var sysselsatte := int(g["lokalt"]) + int(g["pendlere"])
		var andel := "%d %%" % roundi(100.0 * int(g["pendlere"]) / sysselsatte) if sysselsatte > 0 else "ingen i arbeid"
		linjer.append("%s: %s pendler, %s (minst %d %%)" % [
			Samfunn.info(m, id_gruppe)["kort"], Bymodell.tusen(g["pendlere"]), andel, roundi(100.0 * float(g["minst"]))])
	return "\n".join(linjer)
