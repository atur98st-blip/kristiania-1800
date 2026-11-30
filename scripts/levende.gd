class_name Levende
extends Control
## Alt som ligger oppå kartet og følger kameraet: røyk, støv fra byggeplasser,
## markering av strøk og ledige tomter, livskvalitetskartet og navnene.
## Tegnes for hvert bilde, derfor holdes det lite.

const MAKS_PIPER := 60
## Fast skriftstørrelse. Skrift som skifter størrelse mens det zoomes, hakker.
const NAVN := 22
const SMAA_NAVN := 17
## Husleien vises med fargene til livskvalitetsskalaen.
const LEIEFARGE := {"lav": 70, "middels": 55, "høy": 35, "svært høy": 20}

var kart: Kartvisning
var royk := true
var over: Dictionary = {}
var valgt: Dictionary = {}
## Tom tekst betyr at spilleren ikke holder på med noe. "rydd" eller en byggtype.
var byggtype := ""
## Gruppen kartet fargelegges etter. Tom tekst gir vanlig kart, "leie" husleien.
var kartgruppe := ""
var ledige: Array = []
var over_tomt: Dictionary = {}
var tid := 0.0

var _piper: Array = []
var _puff: GradientTexture2D
var _velg_om := 0.0
var _utgave := -1


## En myk, rund flekk som all røyk og alt støv tegnes med.
func _ready() -> void:
	var toner := Gradient.new()
	toner.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	toner.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.7), Color(1, 1, 1, 0)])
	_puff = GradientTexture2D.new()
	_puff.gradient = toner
	_puff.fill = GradientTexture2D.FILL_RADIAL
	_puff.fill_from = Vector2(0.5, 0.5)
	_puff.fill_to = Vector2(1.0, 0.5)


## Velger et jevnt utvalg av pipene som er synlige akkurat nå.
func _velg_piper() -> void:
	_piper.clear()
	var smaa: Array = []
	for p in kart.bykart.skorsteiner:
		if not kart.synlig(p["pos"], 60.0):
			continue
		if p["stor"]:
			_piper.append(p)
		else:
			smaa.append(p)
	var steg := maxi(1, int(smaa.size() / float(maxi(1, MAKS_PIPER - _piper.size()))))
	for i in range(0, smaa.size(), steg):
		_piper.append(smaa[i])


func _process(delta: float) -> void:
	tid += delta
	_velg_om -= delta
	if kart != null and (_velg_om <= 0.0 or _utgave != kart.bykart.utgave):
		_velg_om = 0.5
		_utgave = kart.bykart.utgave
		_velg_piper()
	queue_redraw()


func _draw() -> void:
	if kart == null or kart.modell == null:
		return
	if royk and kartgruppe == "":
		_royk()
	if kartgruppe != "":
		_livskvalitetskart()
	_byggeplasser()
	for s in [over, valgt]:
		if not s.is_empty():
			var ring := kart.flate(s["omriss"])
			ring.append(ring[0])
			var er_valgt: bool = valgt.get("id", "") == s["id"]
			draw_polyline(ring, Color("fff3c8") if er_valgt else Color("fff3c8", 0.65), 3.0 if er_valgt else 2.0, true)
	if byggtype != "":
		_ledige_tomter()
	_alle_navn()
	if kartgruppe != "":
		_tegnforklaring()


static func farge_for(verdi: float) -> Color:
	if verdi < 30.0:
		return Color("a2392a")
	if verdi < 40.0:
		return Color("c96b34")
	if verdi < 50.0:
		return Color("d9a741")
	if verdi < 60.0:
		return Color("c3bf52")
	return Color("6c9446")


## Fargen et strøk får i kartlaget som er valgt.
func _lagverdi(s: Dictionary) -> float:
	if kartgruppe == "leie":
		# Høy husleie er rødt og lav er grønt, med fargene fra livskvaliteten.
		return float(LEIEFARGE[Bosetting.leieord(Bosetting.husleie(kart.modell, s))])
	return Livskvalitet.samlet(kart.modell, s["forhold"], kart.modell.gruppe(kartgruppe))


func _livskvalitetskart() -> void:
	for s in kart.modell.strok:
		var ring := kart.flate(s["omriss"])
		draw_colored_polygon(ring, Color(farge_for(_lagverdi(s)), 0.7))
		ring.append(ring[0])
		draw_polyline(ring, Color("2b2118", 0.7), 1.5, true)


func _tegnforklaring() -> void:
	var skrift := get_theme_default_font()
	var topp := Vector2(16, size.y - 92)
	draw_rect(Rect2(topp, Vector2(452, 76)), Color("eadfc2"))
	draw_rect(Rect2(topp, Vector2(452, 76)), Color("2b2118"), false, 2.0)
	var trinn := [["under 30", 20.0], ["30 til 39", 35.0], ["40 til 49", 45.0], ["50 til 59", 55.0], ["60 og opp", 70.0]]
	if kartgruppe == "leie":
		draw_string(skrift, topp + Vector2(14, 28), "Husleie", HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color("2b2118"))
		trinn = []
		for ord in ["svært høy", "høy", "middels", "lav"]:
			trinn.append([ord, float(LEIEFARGE[ord])])
	else:
		var navn: String = Samfunn.info(kart.modell, kartgruppe)["kort"]
		draw_string(skrift, topp + Vector2(14, 28), "Livskvalitet for %s, og andel av strøket" % navn.to_lower(), HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color("2b2118"))
	for i in trinn.size():
		var p := topp + Vector2(14 + i * 87, 42)
		draw_rect(Rect2(p, Vector2(78, 8)), farge_for(trinn[i][1]))
		draw_string(skrift, p + Vector2(0, 25), trinn[i][0], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("2b2118"))


func _flekk(midt: Vector2, r: float, farge: Color) -> void:
	draw_texture_rect(_puff, Rect2(midt - Vector2(r, r), Vector2(r, r) * 2.0), false, farge)


func _royk() -> void:
	for n in _piper.size():
		var p: Dictionary = _piper[n]
		var stor: bool = p["stor"]
		var puffer := 6 if stor else 3
		var rekkevidde := 17.0 if stor else 6.0
		for i in puffer:
			var t := fmod(tid * (0.16 if stor else 0.22) + i / float(puffer) + n * 0.137, 1.0)
			var pos: Vector2 = p["pos"] + Vector2(t * rekkevidde, 0)
			var h: float = p["h"] + t * rekkevidde * 0.55
			var r := (0.6 + t * (3.0 if stor else 1.4)) * kart.skala * 1.3
			_flekk(kart.skjerm(pos, h), r, Color(0.30, 0.27, 0.25, (1.0 - t) * (0.75 if stor else 0.5)))


## Støv rundt hver byggeplass og en strek som viser hvor langt arbeidet er kommet.
func _byggeplasser() -> void:
	for b in kart.bykart.byggeplasser:
		var midt: Vector2 = b["tomt"]["midt"]
		var f := kart.bykart.fremdrift(b)
		for i in 7:
			var t := fmod(tid * 0.7 + i * 0.143, 1.0)
			var pos := midt + Vector2.from_angle(i * 2.4) * (2.5 + t * 3.5)
			_flekk(kart.skjerm(pos, t * 2.5), (1.2 + t * 2.4) * kart.skala, Color(0.86, 0.76, 0.55, (1.0 - t) * 0.65))
		var topp := kart.skjerm(midt, 10.0)
		var bredde := 56.0
		draw_rect(Rect2(topp - Vector2(bredde / 2.0 + 2, 6), Vector2(bredde + 4, 11)), Color("2e241c"))
		draw_rect(Rect2(topp - Vector2(bredde / 2.0, 4), Vector2(bredde * f, 7)), Color("d9b65c"))


func _ledige_tomter() -> void:
	var puls := 0.5 + 0.5 * sin(tid * 4.0)
	for tomt in ledige:
		var ring := kart.flate(Bymodell.firkant(tomt["midt"], tomt["vinkel"], Bymodell.RUTE * 0.42))
		var pekt: bool = not over_tomt.is_empty() and over_tomt["fro"] == tomt["fro"]
		var fyll := Color("ff6a3d") if byggtype == "rydd" else Color("fff0b0")
		draw_colored_polygon(ring, Color(fyll, 0.62 if pekt else 0.14 + 0.14 * puls))
		ring.append(ring[0])
		draw_polyline(ring, Color("5a3b12") if pekt else Color("fff6d4"), 3.0 if pekt else 1.5, true)


func _alle_navn() -> void:
	var skrift := get_theme_default_font()
	# Gate- og landemerkenavn tones inn, så de ikke spretter fram.
	var gater := smoothstep(5.4, 6.6, kart.skala)
	if gater > 0.0:
		for gate in kart.modell.data["gater"]:
			_gatenavn(skrift, gate, gater)
	if byggtype == "":
		for s in kart.modell.strok:
			var midt := kart.skjerm(Bymodell.punkt(s["etikett"]), 9.0)
			_navn(skrift, midt, s["navn"], NAVN, Color("21180f"))
			if kartgruppe == "leie":
				_navn(skrift, midt + Vector2(0, NAVN + 8), Bosetting.leieord(Bosetting.husleie(kart.modell, s)), NAVN, Color("21180f"))
			elif kartgruppe != "":
				var verdi := Livskvalitet.samlet(kart.modell, s["forhold"], kart.modell.gruppe(kartgruppe))
				_navn(skrift, midt + Vector2(0, NAVN + 8), "%d, %d %%" % [roundi(verdi), roundi(Samfunn.andel_i(kart.modell, s, kartgruppe) * 100.0)], NAVN + 2, Color("21180f"))
		for v in kart.modell.data["vann_navn"]:
			_navn(skrift, kart.skjerm(Bymodell.punkt(v["pos"])), v["navn"], SMAA_NAVN + 1, Color("24454c"))
	var merker := smoothstep(3.8, 4.8, kart.skala)
	if merker > 0.0:
		for m in kart.modell.data["landemerker"]:
			_navn(skrift, kart.skjerm(Bymodell.punkt(m["pos"]), -8.0), m["navn"], SMAA_NAVN, Color("3b2616"), merker)


func _gatenavn(skrift: Font, gate: Dictionary, synlighet: float) -> void:
	var linje: Array = gate["linje"]
	var lengst := 0
	var lengde := 0.0
	for i in linje.size() - 1:
		var l := Bymodell.punkt(linje[i]).distance_to(Bymodell.punkt(linje[i + 1]))
		if l > lengde:
			lengde = l
			lengst = i
	var a := kart.skjerm(Bymodell.punkt(linje[lengst]))
	var b := kart.skjerm(Bymodell.punkt(linje[lengst + 1]))
	if a.x > b.x:
		var bytt := a
		a = b
		b = bytt
	var bredde := skrift.get_string_size(gate["navn"], HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	if a.distance_to(b) < bredde:
		return
	draw_set_transform((a + b) / 2.0, (b - a).angle())
	draw_string_outline(skrift, Vector2(-bredde / 2.0, 5), gate["navn"], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, 5, Color("efe3c0", 0.9 * synlighet))
	draw_string(skrift, Vector2(-bredde / 2.0, 5), gate["navn"], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("5a4630", synlighet))
	draw_set_transform(Vector2.ZERO)


func _navn(skrift: Font, midt: Vector2, tekst: String, storrelse: int, farge: Color, synlighet := 1.0) -> void:
	if not Rect2(Vector2(-200, -40), size + Vector2(400, 80)).has_point(midt):
		return
	var bredde := skrift.get_string_size(tekst, HORIZONTAL_ALIGNMENT_LEFT, -1, storrelse).x
	var p := midt - Vector2(bredde / 2.0, 0)
	draw_string_outline(skrift, p, tekst, HORIZONTAL_ALIGNMENT_LEFT, -1, storrelse, 8, Color("f4e9ca", 0.94 * synlighet))
	draw_string(skrift, p, tekst, HORIZONTAL_ALIGNMENT_LEFT, -1, storrelse, Color(farge, synlighet))
