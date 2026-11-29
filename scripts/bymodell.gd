class_name Bymodell
extends RefCounted
## Byen og pengene: leser datafilene, deler strøkene i tomter og holder orden på
## hva som står der, hva spilleren gjør og hva kommunen tjener.
## Folketallet regnes i Befolkning, livskvaliteten i Livskvalitet. Ingen tegning her.

const RUTE := 8.6

var data: Dictionary = {}
var oppsett: Dictionary = {}
var regler_folk: Dictionary = {}
var regler_lk: Dictionary = {}
var strok: Array = []
var periode := 0
var siste_periode := 12
var kroner := 0
var privat_arbeid := 0.0
## Det som skjedde ved forrige periodeskifte.
var rapport: Dictionary = {}


func last() -> bool:
	data = _les("res://data/kart.json")
	oppsett = _les("res://data/oppsett.json")
	regler_folk = _les("res://data/befolkning.json")
	regler_lk = _les("res://data/livskvalitet.json")
	if data.is_empty() or oppsett.is_empty() or regler_folk.is_empty() or regler_lk.is_empty():
		return false
	siste_periode = int(oppsett["antall_perioder"])
	kroner = int(oppsett["start_kroner"])
	var rng := RandomNumberGenerator.new()
	rng.seed = 1887
	var opptatt: Array[PackedVector2Array] = []
	for s in data["strok"]:
		var nytt: Dictionary = s.duplicate()
		nytt["omriss"] = punkter(s["poly"])
		nytt["tomter"] = _tomter(nytt, rng, opptatt)
		nytt["tiltak"] = {}
		var midt := Vector2.ZERO
		for t in nytt["tomter"]:
			midt += t["midt"]
		nytt["midt"] = midt / nytt["tomter"].size() if not nytt["tomter"].is_empty() else punkt(s["kjerne"])
		strok.append(nytt)
	Befolkning.start(self)
	beregn()
	Befolkning.planlegg(self)
	beregn()
	Livskvalitet.start_stemning(self)
	return true


func beregn() -> void:
	Livskvalitet.beregn_alle(self)


func _les(sti: String) -> Dictionary:
	var lest = JSON.parse_string(FileAccess.get_file_as_string(sti))
	if lest is Dictionary:
		return lest
	push_error("Kunne ikke lese " + sti)
	return {}


static func punkter(liste: Array) -> PackedVector2Array:
	var ut := PackedVector2Array()
	for p in liste:
		ut.append(Vector2(p[0], p[1]))
	return ut


static func punkt(p: Array) -> Vector2:
	return Vector2(p[0], p[1])


## Tall med mellomrom mellom tusener.
static func tusen(n: int) -> String:
	var tekst := str(absi(n))
	var ut := ""
	while tekst.length() > 3:
		ut = " " + tekst.right(3) + ut
		tekst = tekst.left(tekst.length() - 3)
	return ("-" if n < 0 else "") + tekst + ut


func _tomter(s: Dictionary, rng: RandomNumberGenerator, opptatt: Array[PackedVector2Array]) -> Array:
	var omriss: PackedVector2Array = s["omriss"]
	var vinkel := deg_to_rad(float(s["vinkel"]))
	var lokal := Rect2(omriss[0].rotated(-vinkel), Vector2.ZERO)
	for p in omriss:
		lokal = lokal.expand(p.rotated(-vinkel))
	var kjerne := punkt(s["kjerne"])
	var ut: Array = []
	var y := lokal.position.y + RUTE * 0.5
	while y < lokal.end.y:
		var x := lokal.position.x + RUTE * 0.5
		while x < lokal.end.x:
			var midt := Vector2(x, y).rotated(vinkel)
			x += RUTE
			if not _ledig(midt, vinkel, omriss, opptatt):
				continue
			var tomt := {
				"midt": midt,
				"vinkel": vinkel,
				"orden": midt.distance_to(kjerne) + rng.randf_range(0.0, 16.0),
				"fro": rng.randi(),
				# Det private byggherrer reiser her, og det som står her nå.
				"type": s["type"],
				"bygg": "lokke",
				"spiller": false,
				"under_bygging": false,
				"rives": "",
			}
			if s.has("innslag") and rng.randf() < (0.07 if s["innslag"] == "fabrikk" else 0.28):
				tomt["type"] = s["innslag"]
			ut.append(tomt)
			opptatt.append(firkant(midt, vinkel, RUTE * 0.46))
		y += RUTE
	ut.sort_custom(func(a, b): return a["orden"] < b["orden"])
	return ut


static func firkant(midt: Vector2, vinkel: float, halv: float) -> PackedVector2Array:
	var ut := PackedVector2Array()
	for h in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		ut.append(midt + (h * halv).rotated(vinkel))
	return ut


func _ledig(midt: Vector2, vinkel: float, omriss: PackedVector2Array, opptatt: Array[PackedVector2Array]) -> bool:
	var fjord := punkter(data["fjord"])
	for hjorne in firkant(midt, vinkel, RUTE * 0.36):
		if not Geometry2D.is_point_in_polygon(hjorne, omriss):
			return false
		if Geometry2D.is_point_in_polygon(hjorne, fjord):
			return false
	if avstand(midt, data["elv"]) < RUTE * 0.62 + 1.2:
		return false
	for bane in data["jernbane"]:
		if avstand(midt, bane) < RUTE * 0.55 + 0.8:
			return false
	for gate in data["gater"]:
		if avstand(midt, gate["linje"]) < RUTE * 0.42 + float(gate["bredde"]) / 2.0:
			return false
	for plass in data["parker"] + data["torg"]:
		var d: Vector2 = midt - punkt(plass["pos"])
		var r := punkt(plass["radius"]) + Vector2(3.5, 3.5)
		if (d / r).length() < 1.0:
			return false
	for merke in data["landemerker"]:
		if midt.distance_to(punkt(merke["pos"])) < float(merke["radius"]) + 2.0:
			return false
	for annen in opptatt:
		if Geometry2D.is_point_in_polygon(midt, annen):
			return false
	return true


static func avstand(p: Vector2, linje: Array) -> float:
	var minst := INF
	for i in linje.size() - 1:
		var q := Geometry2D.get_closest_point_to_segment(p, punkt(linje[i]), punkt(linje[i + 1]))
		minst = minf(minst, p.distance_to(q))
	return minst


func innhold(s: Dictionary, i: int) -> String:
	return s["tomter"][i]["bygg"]


func tomter_med(s: Dictionary, type: String) -> Array:
	return s["tomter"].filter(func(t): return t["bygg"] == type)


func ledige_tomter(s: Dictionary) -> Array:
	return tomter_med(s, "lokke")


func slumtomter(s: Dictionary) -> Array:
	return tomter_med(s, "slum")


func byggvalg(id: String) -> Dictionary:
	for b in oppsett["bygg"]:
		if b["id"] == id:
			return b
	return {}


func tiltaksvalg(id: String) -> Dictionary:
	for t in oppsett["tiltak"]:
		if t["id"] == id:
			return t
	return {}


## Hvor mye tiltakene i strøket legger til på ett forhold.
func tiltakseffekt(s: Dictionary, forhold: String) -> float:
	var sum := 0.0
	for id in s["tiltak"]:
		sum += float(tiltaksvalg(id)["effekt"].get(forhold, 0.0))
	return sum


func ryddepris() -> int:
	return int(oppsett["rydding"]["pris"])


## Trekker prisen og setter tomta i arbeid. Gir false hvis det ikke går.
func bygg(s: Dictionary, tomt: Dictionary, id: String) -> bool:
	var valg := byggvalg(id)
	if valg.is_empty() or kroner < int(valg["pris"]):
		return false
	if tomt["bygg"] != "lokke" or not s["tomter"].has(tomt):
		return false
	kroner -= int(valg["pris"])
	tomt["bygg"] = id
	tomt["spiller"] = true
	tomt["under_bygging"] = true
	tomt["rives"] = ""
	beregn()
	return true


## River et slumkvartal. Tomta kan bygges på igjen med det samme.
func rydd(s: Dictionary, tomt: Dictionary) -> bool:
	if kroner < ryddepris() or tomt["bygg"] != "slum" or not s["tomter"].has(tomt):
		return false
	kroner -= ryddepris()
	tomt["bygg"] = "lokke"
	tomt["spiller"] = false
	tomt["under_bygging"] = true
	tomt["rives"] = "slum"
	beregn()
	return true


func innfor_tiltak(s: Dictionary, id: String) -> bool:
	var valg := tiltaksvalg(id)
	if valg.is_empty() or s["tiltak"].has(id) or kroner < int(valg["pris"]):
		return false
	kroner -= int(valg["pris"])
	s["tiltak"][id] = true
	beregn()
	return true


func antall_spillerbygg(id: String) -> int:
	var n := 0
	for s in strok:
		for t in s["tomter"]:
			if t["spiller"] and t["bygg"] == id:
				n += 1
	return n


## Inntekten ved neste periodeskifte, delt opp så den kan vises i verktøytipset.
func inntekt_deler() -> Array:
	var i: Dictionary = oppsett["inntekt"]
	var skattytere := 0
	for s in strok:
		skattytere += int(s["folk"]) - Befolkning.folk_i_slum(self, s)
	var fabrikker := antall_spillerbygg("fabrikk")
	return [
		["Skatt fra %s innbyggere utenfor slummen" % tusen(skattytere), int(skattytere / float(i["innbyggere_per_krone"]))],
		["Fabrikker du har bygget (%d)" % fabrikker, fabrikker * int(i["per_fabrikk_du_har_bygget"])],
	]


func inntekt() -> int:
	var sum := 0
	for del in inntekt_deler():
		sum += del[1]
	return sum


func neste_periode() -> bool:
	if periode >= siste_periode:
		return false
	var inn := inntekt()
	periode += 1
	rapport = Befolkning.neste(self)
	beregn()
	Livskvalitet.oppdater_stemning(self)
	kroner += inn
	rapport["inntekt"] = inn
	return true


func aar() -> int:
	return int(oppsett["start_aar"]) + periode * int(oppsett["aar_per_periode"])


func gruppe(id: String) -> Dictionary:
	for g in regler_lk["grupper"]:
		if g["id"] == id:
			return g
	return {}


func strok_ved(p: Vector2) -> Dictionary:
	for s in strok:
		if Geometry2D.is_point_in_polygon(p, s["omriss"]):
			return s
	return {}


func strok_med_id(id: String) -> Dictionary:
	for s in strok:
		if s["id"] == id:
			return s
	return {}
