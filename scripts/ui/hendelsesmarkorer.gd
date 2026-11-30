class_name Hendelsesmarkorer
extends Control
## Samme markør, puls og symboler som i 1814-spillet, projisert med bykartets kamera.

signal sak_valgt(id: String)

const RADIUS := 17.0
const KANT := Color(0.08, 0.06, 0.05, 0.95)
const FARGER := {
	"uro": Color(0.70, 0.16, 0.12), "møte": Color(0.72, 0.52, 0.12),
	"melding": Color(0.18, 0.34, 0.58), "diplomati": Color(0.42, 0.24, 0.52),
	"handel": Color(0.16, 0.46, 0.40),
}
const IKONER := {
	"uro": preload("res://art/hendelseskort/kartmerker/uro.png"),
	"møte": preload("res://art/hendelseskort/kartmerker/møte.png"),
}
const FORSKYVNINGER := [Vector2.ZERO, Vector2(-39, 0), Vector2(39, 0),
	Vector2(0, -39), Vector2(-39, -39), Vector2(39, -39),
	Vector2(-78, 0), Vector2(78, 0), Vector2(0, 39)]

var _grupper: Dictionary = {}
var _tegnede: Array[Dictionary] = []
var _meny := PopupMenu.new()
var _meny_saker: Array = []


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(_meny)
	_meny.index_pressed.connect(func(i: int): sak_valgt.emit(_meny_saker[i]["id"]))


func sett_saker(saker: Array[Dictionary]) -> void:
	_grupper.clear()
	for sak in saker:
		var sted: String = sak["sted"]
		if not _grupper.has(sted):
			_grupper[sted] = []
		_grupper[sted].append(sak)


func plasser(kart: Kartvisning, tillat_klikk: bool) -> void:
	_tegnede.clear()
	visible = tillat_klikk and not _grupper.is_empty()
	if not visible:
		return
	var utsnitt := Rect2(Vector2.ZERO, size).grow(-RADIUS - 5.0)
	for saker in _grupper.values():
		var fot := kart.skjerm(saker[0]["pos"])
		var utgangspunkt := fot + Vector2(0, -RADIUS * 1.4)
		if not utsnitt.grow(RADIUS).has_point(utgangspunkt):
			continue
		var midt := utgangspunkt.clamp(utsnitt.position, utsnitt.end)
		for avstand: Vector2 in FORSKYVNINGER:
			var kandidat := utgangspunkt + avstand
			if utsnitt.has_point(kandidat) and not _opptatt(kandidat):
				midt = kandidat
				break
		_tegnede.append({"fot": fot, "midt": midt, "saker": saker})
	queue_redraw()


func _opptatt(punkt: Vector2) -> bool:
	for merke in _tegnede:
		if punkt.distance_to(merke["midt"]) < RADIUS * 2.0 + 3.0:
			return true
	return false


func ved(punkt: Vector2) -> Array:
	if visible:
		for i in range(_tegnede.size() - 1, -1, -1):
			if punkt.distance_to(_tegnede[i]["midt"]) <= RADIUS + 3.0:
				return _tegnede[i]["saker"]
	return []


func aapne(saker: Array, punkt: Vector2) -> void:
	if saker.size() == 1:
		sak_valgt.emit(saker[0]["id"])
		return
	_meny.clear()
	_meny_saker = saker
	for sak in saker:
		_meny.add_item(sak["tittel"])
	_meny.reset_size()
	_meny.position = Vector2i(get_screen_transform() * punkt)
	_meny.popup()


func _draw() -> void:
	var tid := Time.get_ticks_msec() / 1000.0
	for merke in _tegnede:
		var saker: Array = merke["saker"]
		var sak: Dictionary = saker[0]
		var fot: Vector2 = merke["fot"]
		var midt: Vector2 = merke["midt"]
		var farge: Color = FARGER.get(sak["type"], FARGER["melding"])
		var puls := fmod(tid * 0.6 + float(str(sak["id"]).hash() % 100) / 100.0, 1.0)
		var ring := Color(farge, 0.5 * (1.0 - puls))
		draw_arc(midt, RADIUS + 3.0 + puls * 12.0, 0.0, TAU, 40, ring, 2.0, true)
		draw_line(fot, midt, KANT, 3.0, true)
		draw_circle(fot, 3.5, KANT, true, -1.0, true)
		draw_circle(midt + Vector2(2, 3), RADIUS + 1.0, Color(0, 0, 0, 0.35), true, -1.0, true)
		draw_circle(midt, RADIUS, Color(0.96, 0.92, 0.82), true, -1.0, true)
		draw_arc(midt, RADIUS - 2.0, 0.0, TAU, 48, farge, 4.0, true)
		draw_arc(midt, RADIUS, 0.0, TAU, 48, KANT, 1.5, true)
		if saker.size() > 1:
			var tekst := str(saker.size())
			var font := ThemeDB.fallback_font
			var bredde := font.get_string_size(tekst, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
			draw_string(font, midt + Vector2(-bredde / 2.0, 6.0), tekst, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, farge)
		elif IKONER.has(sak["type"]):
			var piksler := Vector2.ONE * RADIUS * 1.45
			draw_texture_rect(IKONER[sak["type"]], Rect2(midt - piksler / 2.0, piksler), false)
		elif sak["type"] == "diplomati":
			draw_line(midt + Vector2(-7, 5), midt + Vector2(7, -5), farge, 2.2, true)
			draw_line(midt + Vector2(-7, -5), midt + Vector2(7, 5), farge, 2.2, true)
		else:
			var brev := Rect2(midt - Vector2(7.5, 5), Vector2(15, 10))
			draw_rect(brev, farge, false, 1.8)
			draw_polyline(PackedVector2Array([brev.position, midt + Vector2(0, 1),
				brev.position + Vector2(15, 0)]), farge, 1.8, true)
