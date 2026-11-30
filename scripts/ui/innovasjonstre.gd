class_name Innovasjonstre
extends Control
## Treet: én rad per kategori, fire trinn mot høyre, og streker fra det som
## kreves til det som krever det. Streker mellom kategorier er stiplet.

signal valgt(id: String)

const KATEGORIBREDDE := 126.0
const LUKE := 26.0
const BUNN := Color("201a15")
const GULL := Color("e6bc5a")

var modell: Bymodell
var merket := ""
var _noder := {}
var _plass := {}
var _kategorier: Array
var _oppforinger: Array
var _aktive: Dictionary
var _trinn := 4
var _kategoribredde := KATEGORIBREDDE


func sett(bymodell: Bymodell, valg: String) -> void:
	modell = bymodell
	merket = valg
	_kategorier = modell.regler_inno["kategorier"]
	_oppforinger = modell.regler_inno["innovasjoner"]
	_aktive = modell.innovasjoner
	if _noder.is_empty():
		for i in _oppforinger:
			var node := Innovasjonsnode.new()
			node.sett_opp(modell, i["id"])
			node.pressed.connect(valgt.emit.bind(i["id"]))
			add_child(node)
			_noder[i["id"]] = node
		resized.connect(_legg_ut)
	_legg_ut()
	for id in _noder:
		_noder[id].oppdater(id == merket)
	queue_redraw()


func sett_vedtak(saker: Dictionary, ventende: Array[String], journal: Dictionary) -> void:
	_kategorier = [{"id": "vedtak", "navn": "", "om": ""}]
	_oppforinger = []
	_aktive = {}
	_trinn = 1
	_kategoribredde = 0.0
	for id: String in saker:
		var sak: Dictionary = saker[id]
		if not sak.has("tre"):
			continue
		var oppforing: Dictionary = sak["tre"].duplicate()
		oppforing.merge({"id": id, "kategori": "vedtak", "krever": []})
		_oppforinger.append(oppforing)
		_trinn = maxi(_trinn, int(oppforing["trinn"]))
		var behandlet := journal.has(id)
		var signert: bool = journal.get(id, {}).get("signert", false)
		var tilgjengelig := ventende.has(id)
		var status := "Vedtatt" if signert else "Behandlet" if behandlet else "Til behandling" if tilgjengelig else "Kan komme senere"
		var farge := Color("3f6136") if signert else Color("775523") if tilgjengelig else Stil.SVAK
		if signert:
			_aktive[id] = true
		var knapp := Button.new()
		knapp.text = "%s\n%s" % [oppforing["navn"], status]
		knapp.disabled = not (tilgjengelig or behandlet)
		knapp.add_theme_font_size_override("font_size", 17)
		for stil in ["normal", "hover", "pressed", "disabled"]:
			knapp.add_theme_stylebox_override(stil, Stil.boks(Color("dfe7d4") if signert else Color("f0dfb7") if tilgjengelig else Stil.PAPIR_MORK, farge, 1, 7))
		for stil in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_disabled_color"]:
			knapp.add_theme_color_override(stil, farge)
		knapp.pressed.connect(valgt.emit.bind(id))
		add_child(knapp)
		_noder[id] = knapp
	resized.connect(_legg_ut)
	_legg_ut()


func _rad(kategori: String) -> int:
	var liste := _kategorier
	for r in liste.size():
		if liste[r]["id"] == kategori:
			return r
	return 0


func _radhoyde() -> float:
	return (size.y - 8.0) / _kategorier.size()


func _legg_ut() -> void:
	if _oppforinger.is_empty() or size.x < 100:
		return
	var bredde := (size.x - _kategoribredde - LUKE * _trinn - 10.0) / _trinn
	var hoyde := minf(112.0, _radhoyde() - 26.0)
	for i in _oppforinger:
		var kolonne := int(i["trinn"]) - 1
		var x := _kategoribredde + LUKE + kolonne * (bredde + LUKE)
		var y := 4.0 + _rad(i["kategori"]) * _radhoyde() + (_radhoyde() - hoyde) / 2.0
		var rute := Rect2(x, y, bredde, hoyde)
		_plass[i["id"]] = rute
		_noder[i["id"]].position = rute.position
		_noder[i["id"]].size = rute.size
	queue_redraw()


## Veien en strek går fra et krav til det som krever det, utenom de andre rutene.
func _vei(fra: String, til: String, nummer: int) -> PackedVector2Array:
	var a: Rect2 = _plass[fra]
	var b: Rect2 = _plass[til]
	var start := Vector2(a.end.x, a.get_center().y)
	var slutt := Vector2(b.position.x, b.get_center().y)
	var forskyv := (nummer % 3) * 4.0 - 4.0
	if absf(a.position.x - b.position.x) < 1.0:
		var x := a.position.x - LUKE * 0.45 + forskyv
		return PackedVector2Array([Vector2(a.position.x, a.get_center().y), Vector2(x, a.get_center().y), Vector2(x, slutt.y), slutt])
	var samme_rad := absf(a.position.y - b.position.y) < 1.0
	if samme_rad and b.position.x - a.end.x < LUKE * 1.5:
		return PackedVector2Array([start, slutt])
	var x1 := a.end.x + LUKE * 0.4 + forskyv
	var x2 := b.position.x - LUKE * 0.4 + forskyv
	var luft := (_radhoyde() - a.size.y) / 2.0
	var y := b.position.y - luft if a.position.y < b.position.y else b.end.y + luft
	if samme_rad:
		y = a.end.y + luft * 0.7
	return PackedVector2Array([start, Vector2(x1, start.y), Vector2(x1, y), Vector2(x2, y), Vector2(x2, slutt.y), slutt])


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), BUNN)
	if _plass.is_empty():
		return
	if _kategoribredde > 0.0:
		var skrift := get_theme_default_font()
		for r: int in _kategorier.size():
			var k: Dictionary = _kategorier[r]
			var y := 4.0 + r * _radhoyde()
			if r > 0:
				draw_line(Vector2(10, y), Vector2(size.x - 10, y), Color(1, 1, 1, 0.05), 1.0)
			var midt := y + _radhoyde() / 2.0
			var bredde := _kategoribredde - 12.0
			var tittel := str(k["navn"]).to_upper()
			var hoyde := Stil.fet().get_multiline_string_size(tittel, HORIZONTAL_ALIGNMENT_LEFT, bredde, 13).y
			draw_multiline_string(Stil.fet(), Vector2(12, midt - 8 - hoyde + 14), tittel, HORIZONTAL_ALIGNMENT_LEFT, bredde, 13, 2, GULL)
			draw_multiline_string(skrift, Vector2(12, midt + 12), k["om"], HORIZONTAL_ALIGNMENT_LEFT, bredde, 13, 3, Color("b3a48a"))

	var streker: Array = []
	var nummer := 0
	for i in _oppforinger:
		for krav in i["krever"]:
			var fremhevet: bool = merket == i["id"] or merket == krav
			if not _plass.has(krav):
				continue
			var tatt := _aktive.has(krav) and _aktive.has(i["id"])
			var kryss: bool = modell != null and Innovasjon.finn(modell, krav)["kategori"] != i["kategori"]
			var farge := Color("6b5a45")
			if tatt:
				farge = Color("b8934a")
			elif _aktive.has(krav):
				farge = Color("a89478")
			elif kryss:
				farge = Color("55483a")
			if fremhevet:
				farge = Color("ffd978")
			streker.append({"vei": _vei(krav, i["id"], nummer), "farge": farge, "kryss": kryss, "fremhevet": fremhevet})
			nummer += 1
	streker.sort_custom(func(a, b): return not a["fremhevet"] and b["fremhevet"])
	for s in streker:
		var vei: PackedVector2Array = s["vei"]
		var bredde := 3.0 if s["fremhevet"] else 2.0
		for j in vei.size() - 1:
			if s["kryss"]:
				draw_dashed_line(vei[j], vei[j + 1], s["farge"], bredde, 7.0)
			else:
				draw_line(vei[j], vei[j + 1], s["farge"], bredde)
		var ende := vei[vei.size() - 1]
		draw_colored_polygon(PackedVector2Array([ende, ende + Vector2(-8, -5), ende + Vector2(-8, 5)]), s["farge"])
