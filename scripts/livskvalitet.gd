class_name Livskvalitet
extends RefCounted
## Sju forhold per strøk, veid ulikt av hver gruppe, og stemningen som følger av
## det. Vekter og grunntall ligger i data/livskvalitet.json.
##
## Livskvalitet = 100 x (bolig/100)^v1 x (vann/100)^v2 x ... x (grønt/100)^v7,
## der vektene summerer til 1. Ett lavt tall drar derfor hele resultatet ned.


static func beregn_alle(m: Bymodell) -> void:
	var sysselsetting := Befolkning.sysselsetting(m)
	var fabrikker: Array[Vector2] = []
	for s in m.strok:
		for t in s["tomter"]:
			if t["bygg"] == "fabrikk":
				fabrikker.append(t["midt"])
	for s in m.strok:
		_beregn(m, s, sysselsetting, fabrikker)


static func _beregn(m: Bymodell, s: Dictionary, sysselsetting: float, fabrikker: Array[Vector2]) -> void:
	var regler: Dictionary = m.regler_lk
	var lokalt: Dictionary = regler["strok"][s["id"]]
	var kapasitet := Befolkning.kapasitet(m, s)
	var utnyttelse := float(s["folk"]) / maxf(1.0, kapasitet)
	var trang := clampf((utnyttelse - 0.85) / 0.4, 0.0, 1.0)
	var slumandel := Befolkning.folk_i_slum(m, s) / maxf(1.0, float(s["folk"]))

	var sum := 0.0
	var vekt := 0.0
	var ledige := 0
	var parker := 0
	var bygget := 0
	for t in s["tomter"]:
		var type: String = t["bygg"]
		var plass := Befolkning.plass(m, type)
		if plass > 0:
			sum += plass * float(regler["boligstandard"][type])
			vekt += plass
		if type == "lokke":
			ledige += 1
		elif type == "park":
			parker += 1
		else:
			bygget += 1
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

	var verdier := {
		"bolig": standard * (1.0 - 0.5 * trang),
		"vann": (float(lokalt["vann"]) + m.tiltakseffekt(s, "vann")) * (1.0 - 0.3 * trang) * (1.0 - 0.4 * slumandel),
		"luft": 86.0 - 7.0 * nær - 18.0 * bygget / n + 5.0 * mini(parker, 4) + (6.0 if bypark else 0.0),
		"arbeid": clampf(40.0 + (sysselsetting - 0.9) * 300.0, 5.0, 72.0) + minf(18.0, 5.0 * nær) + float(lokalt.get("arbeid", 0.0)),
		"forhold": 40.0 - maxf(0.0, 0.95 - sysselsetting) * 150.0 + m.tiltakseffekt(s, "forhold"),
		"transport": float(lokalt["transport"]) + m.tiltakseffekt(s, "transport"),
		"gront": 12.0 + 60.0 * ledige / n + 12.0 * mini(parker, 4) + (20.0 if bypark else 0.0),
	}
	for id in verdier:
		verdier[id] = clampf(verdier[id], float(regler["laveste_verdi"]), 95.0)
	s["forhold"] = verdier
	s["detaljer"] = {"standard": standard, "utnyttelse": utnyttelse, "fabrikker": nær,
			"sysselsetting": sysselsetting, "parker": parker, "ledige": ledige, "bypark": bypark}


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


static func start_stemning(m: Bymodell) -> void:
	for s in m.strok:
		s["stemning"] = {}
		for g in m.regler_lk["grupper"]:
			s["stemning"][g["id"]] = {"lojalitet": 50.0, "forventning": samlet(m, s["forhold"], g)}


## Lojaliteten følger forskjellen mellom livet nå og det gruppen er blitt vant til.
static func oppdater_stemning(m: Bymodell) -> void:
	var r: Dictionary = m.regler_lk["stemning"]
	for s in m.strok:
		for g in m.regler_lk["grupper"]:
			var naa := samlet(m, s["forhold"], g)
			var st: Dictionary = s["stemning"][g["id"]]
			var maal := clampf(50.0 + float(r["utslag"]) * (naa - st["forventning"]), 0.0, 100.0)
			st["lojalitet"] += float(r["tempo"]) * (maal - st["lojalitet"])
			st["forventning"] += float(r["forventning_tilpasses"]) * (naa - st["forventning"])


static func stemningsord(lojalitet: float) -> String:
	if lojalitet < 35.0:
		return "sinte"
	if lojalitet < 45.0:
		return "urolige"
	if lojalitet <= 58.0:
		return "rolige"
	return "fornøyde"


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
			return "%d av 100 arbeidssøkere i byen har arbeid.\nFabrikker i nærheten gir et tillegg." % mini(100, roundi(d["sysselsetting"] * 100.0))
		"forhold":
			return "Blir dårligere når det er lite arbeid å få.\nEt møtelokale gir et løft."
		"transport":
			return "Avhenger av avstanden til sentrum.\nSporvei gir et løft."
		"gront":
			return "Ledige tomter: %d. Parker du har bygget: %d.%s\nUtbygging tar grøntarealet." % [d["ledige"], d["parker"], "\nEn av byens parker ligger i nærheten." if d["bypark"] else ""]
	return ""
