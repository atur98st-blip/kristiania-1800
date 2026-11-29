class_name Levende
extends Control
## Alt som ligger øverst: røyk, støv fra byggeplasser, markering av strøk og
## ledige tomter, og navn. Tegnes 30 ganger i sekundet, derfor holdes det lite.

const MAKS_PIPER := 70

var lag: Byggelag
var royk := true
var over: Dictionary = {}
var valgt: Dictionary = {}
## Tom tekst betyr at spilleren ikke holder på med noe. "rydd" eller en byggtype.
var byggtype := ""
## Gruppen kartet fargelegges etter. Tom tekst gir vanlig kart.
var kartgruppe := ""
var ledige: Array = []
var over_tomt: Dictionary = {}
var tid := 0.0
var _siden_sist := 0.0
var _piper: Array[Dictionary] = []
var _puff: GradientTexture2D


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


func velg_piper() -> void:
	_piper.clear()
	var smaa: Array[Dictionary] = []
	for p in lag.kartlag.skorsteiner:
		if not lag.kartlag.synlig(p["pos"], 4.0):
			continue
		if p["stor"]:
			_piper.append(p)
		else:
			smaa.append(p)
	var steg := maxi(1, int(smaa.size() / float(maxi(1, MAKS_PIPER - _piper.size()))))
	for i in range(0, smaa.size(), steg):
		_piper.append(smaa[i])
	queue_redraw()


func _process(delta: float) -> void:
	tid += delta
	_siden_sist += delta
	if _siden_sist >= 1.0 / 30.0:
		_siden_sist = 0.0
		queue_redraw()


func _draw() -> void:
	if lag == null or lag.modell == null:
		return
	if royk and kartgruppe == "":
		_royk()
	if kartgruppe != "":
		_livskvalitetskart()
	if byggtype != "rydd":
		_slumringer()
	_byggeplasser()
	for s in lag.modell.strok:
		var er_valgt: bool = valgt.get("id", "") == s["id"]
		var er_over: bool = over.get("id", "") == s["id"]
		if er_valgt or er_over:
			var ring := lag.flate(s["omriss"])
			ring.append(ring[0])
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


func _livskvalitetskart() -> void:
	var gruppe := lag.modell.gruppe(kartgruppe)
	for s in lag.modell.strok:
		var ring := lag.flate(s["omriss"])
		draw_colored_polygon(ring, Color(farge_for(Livskvalitet.samlet(lag.modell, s["forhold"], gruppe)), 0.7))
		ring.append(ring[0])
		draw_polyline(ring, Color("2b2118", 0.7), 1.5, true)


func _tegnforklaring() -> void:
	var skrift := get_theme_default_font()
	var gruppe := lag.modell.gruppe(kartgruppe)
	var topp := Vector2(16, size.y - 92)
	draw_rect(Rect2(topp, Vector2(452, 76)), Color("eadfc2"))
	draw_rect(Rect2(topp, Vector2(452, 76)), Color("2b2118"), false, 2.0)
	draw_string(skrift, topp + Vector2(14, 28), "Livskvalitet for %s" % str(gruppe["navn"]).to_lower(), HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color("2b2118"))
	var trinn := [["under 30", 20.0], ["30 til 39", 35.0], ["40 til 49", 45.0], ["50 til 59", 55.0], ["60 og opp", 70.0]]
	for i in trinn.size():
		var p := topp + Vector2(14 + i * 87, 42)
		draw_rect(Rect2(p, Vector2(78, 8)), farge_for(trinn[i][1]))
		draw_string(skrift, p + Vector2(0, 25), trinn[i][0], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("2b2118"))


## En rød ramme rundt slumkvartalene, så de er til å finne på hele bykartet.
func _slumringer() -> void:
	for s in lag.modell.strok:
		for t in s["tomter"]:
			if t["bygg"] != "slum":
				continue
			var ring := lag.flate(Bymodell.firkant(t["midt"], t["vinkel"], Bymodell.RUTE * 0.47))
			ring.append(ring[0])
			draw_polyline(ring, Color("b0281a", 0.9), maxf(1.5, 0.35 * lag.skala), true)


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
			var r := (0.6 + t * (3.0 if stor else 1.4)) * lag.skala * 1.3
			_flekk(lag.skjerm(pos, h), r, Color(0.30, 0.27, 0.25, (1.0 - t) * (0.75 if stor else 0.5)))


## Støv rundt hver byggeplass og en strek som viser hvor langt arbeidet er kommet.
func _byggeplasser() -> void:
	for b in lag.byggeplasser:
		var midt: Vector2 = b["tomt"]["midt"]
		var f := lag.fremdrift(b)
		if f >= 1.0:
			continue
		for i in 7:
			var t := fmod(tid * 0.7 + i * 0.143, 1.0)
			var pos := midt + Vector2.from_angle(i * 2.4) * (2.5 + t * 3.5)
			_flekk(lag.skjerm(pos, t * 2.5), (1.2 + t * 2.4) * lag.skala, Color(0.86, 0.76, 0.55, (1.0 - t) * 0.65))
		var topp := lag.skjerm(midt, 10.0)
		var bredde := 56.0
		draw_rect(Rect2(topp - Vector2(bredde / 2.0 + 2, 6), Vector2(bredde + 4, 11)), Color("2e241c"))
		draw_rect(Rect2(topp - Vector2(bredde / 2.0, 4), Vector2(bredde * f, 7)), Color("d9b65c"))


func _ledige_tomter() -> void:
	var puls := 0.5 + 0.5 * sin(tid * 4.0)
	for tomt in ledige:
		var ring := lag.flate(Bymodell.firkant(tomt["midt"], tomt["vinkel"], Bymodell.RUTE * 0.42))
		var pekt: bool = not over_tomt.is_empty() and over_tomt["fro"] == tomt["fro"]
		var fyll := Color("ff6a3d") if byggtype == "rydd" else Color("fff0b0")
		draw_colored_polygon(ring, Color(fyll, 0.62 if pekt else 0.14 + 0.14 * puls))
		ring.append(ring[0])
		draw_polyline(ring, Color("5a3b12") if pekt else Color("fff6d4"), 3.0 if pekt else 1.5, true)


func _alle_navn() -> void:
	var skrift := get_theme_default_font()
	if lag.skala >= 6.0:
		for gate in lag.modell.data["gater"]:
			_gatenavn(skrift, gate)
	if byggtype == "":
		var storrelse := clampi(int(6.2 * lag.skala), 21, 30)
		for s in lag.modell.strok:
			var midt := lag.skjerm(Bymodell.punkt(s["etikett"]), 9.0)
			_navn(skrift, midt, s["navn"], storrelse, Color("21180f"))
			if kartgruppe != "":
				var verdi := Livskvalitet.samlet(lag.modell, s["forhold"], lag.modell.gruppe(kartgruppe))
				_navn(skrift, midt + Vector2(0, storrelse + 6), str(roundi(verdi)), storrelse + 4, Color("21180f"))
		for v in lag.modell.data["vann_navn"]:
			_navn(skrift, lag.skjerm(Bymodell.punkt(v["pos"])), v["navn"], storrelse - 3, Color("24454c"))
	if lag.skala >= 4.2:
		for m in lag.modell.data["landemerker"]:
			_navn(skrift, lag.skjerm(Bymodell.punkt(m["pos"]), -8.0), m["navn"], 18, Color("3b2616"))


func _gatenavn(skrift: Font, gate: Dictionary) -> void:
	var linje := Bymodell.punkter(gate["linje"])
	var lengst := 0
	for i in linje.size() - 1:
		if lag.skjerm(linje[i]).distance_to(lag.skjerm(linje[i + 1])) > lag.skjerm(linje[lengst]).distance_to(lag.skjerm(linje[lengst + 1])):
			lengst = i
	var a := lag.skjerm(linje[lengst])
	var b := lag.skjerm(linje[lengst + 1])
	if a.x > b.x:
		var bytt := a
		a = b
		b = bytt
	var bredde := skrift.get_string_size(gate["navn"], HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	if a.distance_to(b) < bredde:
		return
	draw_set_transform((a + b) / 2.0, (b - a).angle())
	draw_string_outline(skrift, Vector2(-bredde / 2.0, 5), gate["navn"], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, 5, Color("efe3c0", 0.9))
	draw_string(skrift, Vector2(-bredde / 2.0, 5), gate["navn"], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("5a4630"))
	draw_set_transform(Vector2.ZERO)


func _navn(skrift: Font, midt: Vector2, tekst: String, storrelse: int, farge: Color) -> void:
	var bredde := skrift.get_string_size(tekst, HORIZONTAL_ALIGNMENT_LEFT, -1, storrelse).x
	var p := midt - Vector2(bredde / 2.0, 0)
	draw_string_outline(skrift, p, tekst, HORIZONTAL_ALIGNMENT_LEFT, -1, storrelse, 8, Color("f4e9ca", 0.94))
	draw_string(skrift, p, tekst, HORIZONTAL_ALIGNMENT_LEFT, -1, storrelse, farge)
