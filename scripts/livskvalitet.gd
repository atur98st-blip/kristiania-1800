class_name Livskvalitet
extends RefCounted
## Sju forhold per strøk, veid ulikt av hver gruppe, og stemningen som følger av
## det. Vekter og grunntall ligger i data/livskvalitet.json.
##
## Livskvalitet = 100 x (bolig/100)^v1 x (vann/100)^v2 x ... x (grønt/100)^v7,
## der vektene summerer til 1. Ett lavt tall drar derfor hele resultatet ned.


static func beregn_alle(m: Bymodell) -> void:
	var fabrikker: Array[Vector2] = []
	for s in m.strok:
		for t in s["tomter"]:
			if t["bygg"] == "fabrikk":
				fabrikker.append(t["midt"])
	for s in m.strok:
		_beregn(m, s, fabrikker)


static func _beregn(m: Bymodell, s: Dictionary, fabrikker: Array[Vector2]) -> void:
	var regler: Dictionary = m.regler_lk
	var lokalt: Dictionary = regler["strok"][s["id"]]
	var kapasitet := Befolkning.kapasitet(m, s)
	var utnyttelse := float(s["folk"]) / maxf(1.0, kapasitet)
	var trang := clampf((utnyttelse - 0.85) / 0.4, 0.0, 1.0)
	var slumandel := Befolkning.folk_i_slum(m, s) / maxf(1.0, float(s["folk"]))

	var sum := 0.0
	var vekt := 0.0
	var ledige := 0
	var parker := 0.0
	var bygget := 0
	for t in s["tomter"]:
		var type: String = t["bygg"]
		var plass := Befolkning.plass(m, type)
		if plass > 0:
			sum += plass * (float(regler["boligstandard"][type]) + Innovasjon.sum_i(m, "boligstandard", type))
			vekt += plass
		if type == "lokke":
			ledige += 1
		elif type == "park":
			parker += 1.0
		else:
			bygget += 1
			if type == "hageby":
				# Hagene teller som en halv park.
				parker += 0.5
	var standard := sum / vekt if vekt > 0.0 else 50.0
	var n := maxf(1.0, s["tomter"].size())

	var midt: Vector2 = s["midt"]
	var nær := 0.0
	for f in fabrikker:
		nær += maxf(0.0, 1.0 - midt.distance_to(f) / 60.0)
	var bypark := false
	for park in m.data["parker"]:
		if midt.distance_to(Bymodell.punkt(park["pos"])) < 38.0:
			bypark = true

	var arbeidsbydel: Dictionary = m.arbeidsreiser["bydeler"][s["bydel"]]
	var sysselsatte := int(arbeidsbydel["lokalt"]) + int(arbeidsbydel["pendlere"])
	var sysselsetting := sysselsatte / maxf(1.0, float(arbeidsbydel["sokere"]))
	var lokal_andel := int(arbeidsbydel["lokalt"]) / maxf(1.0, sysselsatte)
	var pendlerandel := int(arbeidsbydel["pendlere"]) / maxf(1.0, sysselsatte)
	var transport := float(lokalt["transport"]) + m.tiltakseffekt(s, "transport")
	var dekning_transport := clampf((transport + Innovasjon.sum_i(m, "forhold", "transport")) / 100.0, 0.0, 1.0)
	var verdier := {
		"bolig": standard * (1.0 - 0.5 * trang),
		"vann": (float(lokalt["vann"]) + m.tiltakseffekt(s, "vann")) * (1.0 - 0.3 * trang) * (1.0 - 0.4 * slumandel),
		"luft": 86.0 - 7.0 * nær - 18.0 * bygget / n + 5.0 * minf(parker, 4.0) + (6.0 if bypark else 0.0),
		"arbeid": clampf(40.0 + (sysselsetting - 0.9) * 300.0, 5.0, 72.0) + 16.0 * lokal_andel - 8.0 * pendlerandel * (1.0 - dekning_transport),
		# Mange fabrikker tett i tett gir lange dager, støy og farlig arbeid.
		"forhold": 40.0 - maxf(0.0, 0.95 - sysselsetting) * 150.0 - minf(14.0, 3.0 * nær) + m.tiltakseffekt(s, "forhold"),
		"transport": transport,
		"gront": 12.0 + 60.0 * ledige / n + 12.0 * minf(parker, 4.0) + (20.0 if bypark else 0.0),
	}
	var rekkevidde := innovasjonsrekkevidde(m, s)
	for id in verdier:
		verdier[id] = clampf(verdier[id] + Innovasjon.sum_i(m, "forhold", id) * rekkevidde, float(regler["laveste_verdi"]), 95.0)
	s["forhold"] = verdier
	s["detaljer"] = {"standard": standard, "utnyttelse": utnyttelse, "fabrikker": nær,
			"sysselsetting": sysselsetting, "parker": parker, "ledige": ledige, "bypark": bypark,
			"rekkevidde": rekkevidde}


## Hvor mye av innovasjonene som når fram i strøket. Det kommunen bygger og
## innfører i et strøk, er det som bringer de nye ordningene ut til folk.
static func innovasjonsrekkevidde(m: Bymodell, s: Dictionary) -> float:
	var r: Dictionary = m.regler_lk.get("innovasjonsrekkevidde", {})
	var grunn := float(r.get("grunn", 1.0))
	if grunn >= 1.0:
		return 1.0
	var innsats := float(s["tiltak"].size()) * float(r.get("per_tiltak", 1.0))
	for t in s["tomter"]:
		if t["spiller"]:
			innsats += 1.0
	return grunn + (1.0 - grunn) * clampf(innsats / maxf(1.0, float(r.get("full_ved", 3.0))), 0.0, 1.0)


## Livskvaliteten en gruppe ville hatt med disse forholdene.
static func samlet(m: Bymodell, forhold: Dictionary, gruppe: Dictionary) -> float:
	var gulv := float(m.regler_lk["laveste_verdi"])
	var produkt := 1.0
	for id in gruppe["vekter"]:
		produkt *= pow(maxf(float(forhold[id]), gulv) / 100.0, float(gruppe["vekter"][id]))
	return 100.0 * produkt


## Deler poengene som mangler opp til 100 på forholdene som er skyld i dem.
static func tap(m: Bymodell, forhold: Dictionary, gruppe: Dictionary) -> Dictionary:
	var gulv := float(m.regler_lk["laveste_verdi"])
	var bidrag := {}
	var sum := 0.0
	for id in gruppe["vekter"]:
		bidrag[id] = float(gruppe["vekter"][id]) * log(maxf(float(forhold[id]), gulv) / 100.0)
		sum += bidrag[id]
	var mangler := 100.0 - samlet(m, forhold, gruppe)
	for id in bidrag:
		bidrag[id] = mangler * bidrag[id] / sum if sum < 0.0 else 0.0
	return bidrag


## Teksten i verktøytipset for ett forhold i ett strøk.
static func forklaring(m: Bymodell, s: Dictionary, id: String) -> String:
	var d: Dictionary = s["detaljer"]
	match id:
		"bolig":
			return "Standarden på husene er %d.\nDet bor %d prosent av det det er plass til.\nTrangboddhet og slum trekker ned. Nye boliger hjelper." % [roundi(d["standard"]), roundi(d["utnyttelse"] * 100.0)]
		"vann":
			return "Ledningsnettet i strøket er %d.\nTrangboddhet og slum gjør det dårligere.\nTiltaket Vann og kloakk gir et løft." % roundi(float(m.regler_lk["strok"][s["id"]]["vann"]) + m.tiltakseffekt(s, "vann"))
		"luft":
			return "Fabrikker i nærheten trekker ned (samlet styrke %s).\nTett bebyggelse trekker også ned. Parker hjelper." % ("%.1f" % d["fabrikker"]).replace(".", ",")
		"arbeid":
			return Arbeidsreiser.forklaring(m, s["bydel"])
		"forhold":
			return "Blir dårligere når det er lite arbeid å få, og når mange fabrikker ligger tett.\nEt møtelokale gir et løft."
		"transport":
			return "Avhenger av avstanden til sentrum.\nSporvei gir et løft."
		"gront":
			return "Ledige tomter: %d. Parker du har bygget: %d.%s\nUtbygging tar grøntarealet." % [d["ledige"], floori(d["parker"]), "\nEn av byens parker ligger i nærheten." if d["bypark"] else ""]
	return ""
