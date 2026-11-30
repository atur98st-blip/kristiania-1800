class_name Politikk
extends RefCounted
## Bystyret, valgene, stemmeretten og den politiske kapitalen (spilldesignet
## avsnitt 6 og 14). Tallene ligger i data/valg.json.
##
## Borgermesteren kan gjøre hva han vil, men vedtak partiene i bystyret er imot,
## koster politisk kapital. Mangler han kapital, går vedtaket gjennom med fullmakt,
## og velgerne til partiene som var imot, blir mindre lojale.


static func start(m: Bymodell) -> void:
	m.kapital = int(m.regler_valg["kapital"]["start"])
	m.valg = []
	m.fullmaktsminne = {}
	m.fullmakter = 0
	var forste := valgresultat(m)
	m.bystyre = forste["andeler"]
	forste["aar"] = m.aar() - 1
	forste["kapital"] = 0
	m.valg.append(forste)


static func partier(m: Bymodell) -> Array:
	return m.regler_valg["partier"]


static func parti(m: Bymodell, id: String) -> Dictionary:
	for p in partier(m):
		if p["id"] == id:
			return p
	return {}


## Andelen av gruppen som har stemmerett i perioden.
static func stemmerett(m: Bymodell, id: String) -> float:
	var verdi := float(m.regler_samfunn["grupper"][id]["stemmerett"])
	for endring in m.regler_valg.get("stemmerett", []):
		if m.periode >= int(endring["periode"]):
			verdi = float(endring["grupper"][id])
	return verdi


## Hvor mange av 100 innbyggere som kan stemme.
static func med_stemmerett(m: Bymodell) -> float:
	var sum := 0.0
	for id in Samfunn.ider(m):
		sum += Samfunn.folk(m, id) * stemmerett(m, id)
	return sum / maxf(1.0, Befolkning.folk_totalt(m))


static func neste_valg(m: Bymodell) -> int:
	for p in m.regler_valg["valgperioder"]:
		if int(p) > m.periode:
			return int(m.oppsett["start_aar"]) + int(p) * int(m.oppsett["aar_per_periode"])
	return 0


## Hvordan hver gruppe stemmer: støtten fra datafila, men radikalismen trekker
## stemmer over til det radikale partiet.
static func stemmer_i(m: Bymodell, id: String) -> Dictionary:
	var radikalt: String = m.regler_valg["radikalt_parti"]
	var flytt := clampf(float(m.stemning[id]["radikalisme"]) / 100.0 * float(m.regler_valg["radikal_vekt"]), 0.0, 1.0)
	var ut := {}
	var sum := 0.0
	for p in partier(m):
		ut[p["id"]] = float(p["stotte"][id])
		sum += ut[p["id"]]
	for p in ut:
		ut[p] /= maxf(0.000001, sum)
	var radikal_for: float = ut[radikalt]
	var radikal_etter := radikal_for + (1.0 - radikal_for) * flytt
	for p in ut:
		if p == radikalt:
			ut[p] = radikal_etter
		else:
			ut[p] *= (1.0 - radikal_etter) / maxf(0.000001, 1.0 - radikal_for)
	return ut


static func valgresultat(m: Bymodell) -> Dictionary:
	var stemmer := {}
	for p in partier(m):
		stemmer[p["id"]] = 0.0
	var oppmote: Dictionary = m.regler_valg["oppmote"]
	var per_gruppe := {}
	for id in Samfunn.ider(m):
		var velgere := Samfunn.folk(m, id) * stemmerett(m, id)
		var kom := velgere * clampf(float(oppmote["grunn"]) + float(oppmote["per_bevissthet"]) * float(m.stemning[id]["bevissthet"]) / 100.0, 0.0, 1.0)
		var fordelt := stemmer_i(m, id)
		per_gruppe[id] = {"velgere": velgere, "stemte": kom, "partier": fordelt}
		for p in fordelt:
			stemmer[p] += kom * fordelt[p]
	var mandater := Befolkning.fordel_helt(int(m.regler_valg["mandater"]), stemmer)
	var andeler := {}
	for p in mandater:
		andeler[p] = float(mandater[p]) / float(m.regler_valg["mandater"])
	return {"aar": m.aar(), "stemmer": stemmer, "mandater": mandater, "andeler": andeler,
			"grupper": per_gruppe, "med_stemmerett": med_stemmerett(m), "tillit": Samfunn.tillit(m)}


## Det partiene i bystyret mener om et vedtak. Nøkkelen er "innovasjon:id",
## "bygg:id" eller "tiltak:id".
static func standpunkt(m: Bymodell, nokkel: String) -> Dictionary:
	return m.regler_valg["standpunkt"].get(nokkel, {})


## Andelen av bystyret som er imot vedtaket.
static func motandel(m: Bymodell, nokkel: String) -> float:
	var sum := 0.0
	for p in standpunkt(m, nokkel).get("mot", []):
		sum += float(m.bystyre.get(p, 0.0))
	return sum


static func kostnad(m: Bymodell, nokkel: String) -> int:
	var st := standpunkt(m, nokkel)
	if st.is_empty():
		return 0
	return roundi(float(st["kapital"]) * 2.0 * motandel(m, nokkel))


## Hvor mye lojalitet hver gruppe mister om vedtaket tas med fullmakt.
static func fullmaktstap(m: Bymodell, nokkel: String) -> Dictionary:
	var mangler := kostnad(m, nokkel) - m.kapital
	var ut := {}
	if mangler <= 0:
		return ut
	var mot: Array = standpunkt(m, nokkel).get("mot", [])
	for id in Samfunn.ider(m):
		var andel := 0.0
		var fordelt := stemmer_i(m, id)
		for p in mot:
			andel += float(fordelt.get(p, 0.0))
		var tap := mangler * float(m.regler_valg["fullmakt"]["lojalitet_per_kapital"]) * andel
		if tap >= 0.5:
			ut[id] = tap
	return ut


## Trekker kapitalen. Mangler den, går vedtaket gjennom med fullmakt.
static func betal(m: Bymodell, nokkel: String) -> void:
	var kost := kostnad(m, nokkel)
	if kost <= 0:
		return
	if m.kapital >= kost:
		m.kapital -= kost
		return
	for id in fullmaktstap(m, nokkel):
		m.fullmaktsminne[id] = float(m.fullmaktsminne.get(id, 0.0)) - float(fullmaktstap(m, nokkel)[id])
	m.kapital = 0
	m.fullmakter += 1


## Teksten spilleren ser før vedtaket. Tom når ingen i bystyret er imot.
static func forklaring(m: Bymodell, nokkel: String) -> String:
	var st := standpunkt(m, nokkel)
	var kost := kostnad(m, nokkel)
	if st.is_empty() or kost <= 0:
		return ""
	var mot: Array = []
	var mandater := 0
	for p in st["mot"]:
		mot.append(parti(m, p)["navn"])
		mandater += roundi(float(m.bystyre.get(p, 0.0)) * int(m.regler_valg["mandater"]))
	var tekst := "%s er imot. %s\n%s har %d av %d mandater i bystyret." % [
			" og ".join(mot), st.get("hvorfor", ""), " og ".join(mot), mandater, int(m.regler_valg["mandater"])]
	tekst += "\nKoster %d politisk kapital. Du har %d." % [kost, m.kapital]
	var tap := fullmaktstap(m, nokkel)
	if m.kapital < kost:
		var navn: Array = []
		for id in tap:
			navn.append("%s %d" % [str(Samfunn.info(m, id)["kort"]).to_lower(), -roundi(tap[id])])
		tekst += "\nResten tas med fullmakt. Lojalitet: %s." % (", ".join(navn) if not navn.is_empty() else "liten virkning")
	return tekst


## Kort tekst til prislappen, for eksempel "4 kapital" eller "fullmakt".
static func merkelapp(m: Bymodell, nokkel: String) -> String:
	var kost := kostnad(m, nokkel)
	if kost <= 0:
		return ""
	return "fullmakt" if m.kapital < kost else "%d kapital" % kost


## Ett periodeskifte: kapital, nye stemmeretter og valg.
static func periodeskifte(m: Bymodell) -> Dictionary:
	var r: Dictionary = m.regler_valg
	var meldinger: Array = []
	for endring in r.get("stemmerett", []):
		if int(endring["periode"]) == m.periode:
			meldinger.append({"id": "stemmerett", "tittel": endring["tittel"], "tekst": endring["tekst"]})
	var kapital := int(r["kapital"]["per_periode"])
	var resultat := {}
	if r["valgperioder"].has(float(m.periode)) or r["valgperioder"].has(m.periode):
		if m.slutt == "" or m.slutt == "fullført":
			resultat = valgresultat(m)
			var fra: Dictionary = r["kapital"]["fra_valg"]
			var gevinst := clampi(roundi(float(fra["grunn"]) + (float(resultat["tillit"]) - 40.0) * float(fra["per_tillit_over_40"])), 0, int(fra["maks"]))
			resultat["kapital"] = gevinst
			resultat["for"] = m.bystyre.duplicate()
			kapital += gevinst
			m.bystyre = resultat["andeler"]
			m.valg.append(resultat)
	m.kapital = mini(int(r["kapital"]["tak"]), m.kapital + kapital)
	if not m.historie.is_empty():
		for melding in meldinger:
			m.historie[-1]["hendelser"].append(melding["tittel"])
		if not resultat.is_empty():
			m.historie[-1]["hendelser"].append("Valg")
	return {"valg": resultat, "kapital": kapital, "meldinger": meldinger}


## Partiene med flest mandater først.
static func sortert(m: Bymodell, andeler: Dictionary) -> Array:
	var ut: Array = andeler.keys()
	ut.sort_custom(func(a, b): return float(andeler[a]) > float(andeler[b]))
	return ut


## Verktøytipset til kapitalen i topplinjen.
static func tips(m: Bymodell) -> String:
	var linjer: Array = ["Politisk kapital: støtte og velvilje i bystyret.",
		"Vedtak som partiene i bystyret er imot, koster kapital.",
		"Har du ikke nok, går vedtaket gjennom med fullmakt, men velgerne til dem som var imot, blir mindre lojale.",
		"",
		"Du får %d hver periode, og mer etter valg når tilliten er høy." % int(m.regler_valg["kapital"]["per_periode"]),
		"",
		"Bystyret nå (%d mandater):" % int(m.regler_valg["mandater"])]
	for p in sortert(m, m.bystyre):
		linjer.append("%s: %d" % [parti(m, p)["navn"], roundi(float(m.bystyre[p]) * int(m.regler_valg["mandater"]))])
	linjer.append("")
	linjer.append("%d av 100 innbyggere har stemmerett." % roundi(med_stemmerett(m) * 100.0))
	var neste := neste_valg(m)
	if neste > 0:
		linjer.append("Neste valg: %d." % neste)
	if m.fullmakter > 0:
		linjer.append("Du har brukt fullmakt %d ganger." % m.fullmakter)
	return "\n".join(linjer)
