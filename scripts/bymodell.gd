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
var regler_samfunn: Dictionary = {}
var strok: Array = []
var periode := 0
var siste_periode := 12
var kroner := 0
var privat_arbeid := 0.0
var arbeidsreiser: Dictionary = {}
## Det som skjedde ved forrige periodeskifte.
var rapport: Dictionary = {}
## Gruppenes tilstand, se Samfunn.
var stemning: Dictionary = {}
## Én oppføring per periode, til diagrammene og sluttsiden.
var historie: Array = []
var varsler: Dictionary = {}
## Tom tekst mens spillet går. Ellers "opprør", "mistillit" eller "fullført".
var slutt := ""
var streik := false
var skatteflukt := false
var sist_utbrudd := -10
var sist_brann := -1
var regler_inno: Dictionary = {}
## Innovasjonene som virker, og dem som er betalt, med perioden de blir klare.
var innovasjoner: Dictionary = {}
var under_arbeid: Dictionary = {}
## Lojalitet gruppene har fått eller mistet av valg i sakene. Blekner hver periode.
var vedtaksminne: Dictionary = {}
## Sant når byen var i fare ved siste periodeskifte, men tiden likevel var ute.
var paa_randen := false
var regler_bosetting: Dictionary = {}
var regler_valg: Dictionary = {}
## Politisk kapital, se Politikk.
var kapital := 0
## Andel av mandatene per parti i bystyret.
var bystyre: Dictionary = {}
## Ett oppslag per valg: år, stemmer, mandater og kapitalen det ga.
var valg: Array = []
## Lojalitet gruppene har mistet når vedtak er tatt med fullmakt. Blekner.
var fullmaktsminne: Dictionary = {}
var fullmakter := 0
## Bare for testboten: tall som skal erstatte det som står i datafilene, med
## filnavnet uten .json som første nøkkel. Lister med "id" flettes etter id.
static var overstyring: Dictionary = {}


func last() -> bool:
	data = _les("res://data/kart.json")
	oppsett = _les("res://data/oppsett.json")
	regler_folk = _les("res://data/befolkning.json")
	regler_lk = _les("res://data/livskvalitet.json")
	regler_samfunn = _les("res://data/samfunn.json")
	regler_inno = _les("res://data/innovasjoner.json")
	regler_bosetting = _les("res://data/bosetting.json")
	regler_valg = _les("res://data/valg.json")
	if not overstyring.is_empty():
		var filer := {"kart": data, "oppsett": oppsett, "befolkning": regler_folk,
				"livskvalitet": regler_lk, "samfunn": regler_samfunn, "innovasjoner": regler_inno,
				"bosetting": regler_bosetting, "valg": regler_valg}
		for navn in overstyring:
			if filer.has(navn):
				_flett(filer[navn], overstyring[navn])
	for regler in [data, oppsett, regler_folk, regler_lk, regler_samfunn, regler_inno, regler_bosetting, regler_valg]:
		if regler.is_empty():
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
	Bosetting.start(self)
	beregn()
	Befolkning.planlegg(self)
	beregn()
	Bosetting.kalibrer(self)
	Samfunn.start(self)
	Politikk.start(self)
	return true


func beregn() -> void:
	Bosetting.synk(self)
	arbeidsreiser = Arbeidsreiser.beregn(self)
	Livskvalitet.beregn_alle(self)


static func _flett(mal, endring) -> void:
	for nokkel in endring:
		var ny = endring[nokkel]
		if mal is Dictionary and mal.has(nokkel) and mal[nokkel] is Array and ny is Dictionary:
			for element in mal[nokkel]:
				if element is Dictionary and ny.has(element.get("id", "")):
					_flett(element, ny[element["id"]])
		elif mal is Dictionary and mal.has(nokkel) and mal[nokkel] is Dictionary and ny is Dictionary:
			_flett(mal[nokkel], ny)
		elif mal is Dictionary:
			mal[nokkel] = ny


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
		sum += Innovasjon.tiltakstillegg(self, id, forhold)
	return sum


## Noen bygg og tiltak krever først en innovasjon.
func er_laast_opp(valg: Dictionary) -> bool:
	return not valg.has("krever") or innovasjoner.has(valg["krever"])


func ryddepris() -> int:
	return int(oppsett["rydding"]["pris"])


## Andel av alle tomter i bydelen som er brukt eller reservert til utbygging.
func bydel_utbygd(id: String) -> float:
	var tomter := 0
	var ledige := 0
	for s in strok:
		if s["bydel"] == id:
			tomter += s["tomter"].size()
			ledige += Befolkning.antall(s, "lokke")
	return float(tomter - ledige) / maxf(1.0, tomter)


func byggepris(s: Dictionary, id: String) -> int:
	var grunnpris := int(byggvalg(id).get("pris", 0))
	if grunnpris == 0 or Befolkning.plass(self, id) <= 0:
		return grunnpris
	var reglene: Dictionary = oppsett.get("boligpris", {})
	var fra := float(reglene.get("vekst_fra", 0.60))
	var press := clampf((bydel_utbygd(s["bydel"]) - fra) / maxf(0.001, 1.0 - fra), 0.0, 1.0)
	return roundi(grunnpris * pow(float(reglene.get("maks_faktor", 3.0)), press * press))


## Tomtene ligger sortert fra strøkets kjerne og utover.
func invester(s: Dictionary, id: String) -> Dictionary:
	if s.is_empty():
		return {}
	# En tomt spilleren nettopp har ryddet, bygges først.
	for t in s["tomter"]:
		if t["bygg"] == "lokke" and t["rives"] == "slum":
			return t if bygg(s, t, id) else {}
	for t in s["tomter"]:
		if t["bygg"] == "lokke":
			return t if bygg(s, t, id) else {}
	return {}


## Trekker gjeldende pris og setter tomta i arbeid. Gir false hvis det ikke går.
func bygg(s: Dictionary, tomt: Dictionary, id: String) -> bool:
	var valg := byggvalg(id)
	var pris := byggepris(s, id)
	if slutt != "" or valg.is_empty() or not er_laast_opp(valg) or kroner < pris:
		return false
	if tomt["bygg"] != "lokke" or not s["tomter"].has(tomt):
		return false
	kroner -= pris
	Politikk.betal(self, "bygg:" + id)
	tomt["bygg"] = id
	tomt["spiller"] = true
	tomt["under_bygging"] = true
	tomt["rives"] = ""
	beregn()
	return true


## River et slumkvartal. Tomta kan bygges på igjen med det samme.
func rydd(s: Dictionary, tomt: Dictionary) -> bool:
	if slutt != "" or kroner < ryddepris() or tomt["bygg"] != "slum" or not s["tomter"].has(tomt):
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
	if slutt != "" or valg.is_empty() or not er_laast_opp(valg) or s["tiltak"].has(id) or kroner < int(valg["pris"]):
		return false
	kroner -= int(valg["pris"])
	Politikk.betal(self, "tiltak:" + id)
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
	var skatt := int(skattytere / float(i["innbyggere_per_krone"]))
	var deler := [["Skatt fra %s innbyggere utenfor slummen" % tusen(skattytere), skatt]]
	if skatteflukt:
		deler.append(["Formuene som har flyttet", -int(skatt * float(regler_samfunn["hendelser"]["skatteflukt"]["skattetap"]))])
	if streik:
		deler.append(["Streik, fabrikkene dine står", 0])
	else:
		deler.append(["Fabrikker du har bygget (%d)" % fabrikker, fabrikker * int(i["per_fabrikk_du_har_bygget"])])
	if Innovasjon.sum(self, "inntekt") > 0.0:
		deler.append(["Innovasjoner som gir inntekt", int(Innovasjon.sum(self, "inntekt"))])
	return deler


func inntekt() -> int:
	var sum := 0
	for del in inntekt_deler():
		sum += del[1]
	return sum


func neste_periode() -> bool:
	if slutt != "" or periode >= siste_periode:
		return false
	var inn := inntekt()
	periode += 1
	var klare := Innovasjon.fullfor(self)
	beregn()
	for s in strok:
		s["grupper_for"] = s["grupper"].duplicate()
	rapport = Befolkning.neste(self)
	beregn()
	rapport["fortrengt"] = Bosetting.flytt(self)
	beregn()
	rapport["klare"] = klare
	rapport["meldinger"] = Samfunn.periodeskifte(self)
	var politikk := Politikk.periodeskifte(self)
	rapport["valg"] = politikk["valg"]
	rapport["kapital"] = politikk["kapital"]
	rapport["meldinger"] = politikk["meldinger"] + rapport["meldinger"]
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
