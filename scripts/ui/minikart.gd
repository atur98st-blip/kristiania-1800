class_name Minikart
extends Control
## Byen i smått, farget etter hvor mange av en gruppe som bor i hvert strøk.
## Klikk på et strøk for å gå dit.

signal strok_valgt(strok: Dictionary)

## Fem trinn av samme farge, lyst for få og mørkt for mange.
const TRINN := [Color("b08052"), Color("92623a"), Color("744724"), Color("572f12"), Color("3a1c07")]

var modell: Bymodell
var gruppe := ""
var _over: Dictionary = {}


func _ready() -> void:
	custom_minimum_size.y = 172
	mouse_filter = MOUSE_FILTER_STOP
	mouse_default_cursor_shape = CURSOR_POINTING_HAND
	mouse_exited.connect(func():
		_over = {}
		queue_redraw())


func sett(bymodell: Bymodell, id: String) -> void:
	modell = bymodell
	gruppe = id
	_over = {}
	queue_redraw()


func _skala() -> float:
	return minf(size.x / 480.0, size.y / (365.0 * Bytegner.KLEM))


func _til_skjerm(p: Vector2) -> Vector2:
	var s := _skala()
	var flytt := Vector2((size.x - 480.0 * s) / 2.0, 0)
	return Vector2(p.x - 155.0, (p.y - 48.0) * Bytegner.KLEM) * s + flytt


func _ring(s: Dictionary) -> PackedVector2Array:
	var ut := PackedVector2Array()
	for p in s["omriss"]:
		ut.append(_til_skjerm(p))
	return ut


func _strok_ved(pos: Vector2) -> Dictionary:
	for s in modell.strok:
		if Geometry2D.is_point_in_polygon(pos, _ring(s)):
			return s
	return {}


func _gui_input(e: InputEvent) -> void:
	if modell == null:
		return
	if e is InputEventMouseMotion:
		var ny := _strok_ved(e.position)
		if ny.get("id", "") != _over.get("id", ""):
			_over = ny
			queue_redraw()
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		var s := _strok_ved(e.position)
		if not s.is_empty():
			strok_valgt.emit(s)


func _get_tooltip(pos: Vector2) -> String:
	if modell == null:
		return ""
	var s := _strok_ved(pos)
	if s.is_empty():
		return ""
	return "%s\n%s %s, %d prosent av strøket\nLivskvalitet for dem her: %d\n\nKlikk for å gå dit." % [s["navn"],
			Bymodell.tusen(roundi(Samfunn.folk_i(modell, s, gruppe) / 100.0) * 100),
			str(Samfunn.info(modell, gruppe)["kort"]).to_lower(),
			roundi(Samfunn.andel_i(modell, s, gruppe) * 100.0),
			roundi(Livskvalitet.samlet(modell, s["forhold"], modell.gruppe(gruppe)))]


func _draw() -> void:
	if modell == null:
		return
	var skrift := get_theme_default_font()
	var mest := 1.0
	for s in modell.strok:
		mest = maxf(mest, Samfunn.folk_i(modell, s, gruppe))
	for s in modell.strok:
		var ring := _ring(s)
		var del := Samfunn.folk_i(modell, s, gruppe) / mest
		draw_colored_polygon(ring, TRINN[clampi(int(del * 5.0), 0, 4)])
		ring.append(ring[0])
		draw_polyline(ring, Stil.PAPIR, 1.6, true)
	if not _over.is_empty():
		var ring := _ring(_over)
		ring.append(ring[0])
		draw_polyline(ring, Stil.BLEKK, 3.0, true)
	# Navn på de tre strøkene der flest bor.
	var sortert := modell.strok.duplicate()
	sortert.sort_custom(func(a, b): return Samfunn.folk_i(modell, a, gruppe) > Samfunn.folk_i(modell, b, gruppe))
	# Navnene står i margen til høyre med en strek inn, så de ikke havner oppå hverandre.
	var x := minf(size.x - 120.0, _til_skjerm(Vector2(640, 0)).x - 20.0)
	for i in 3:
		var s: Dictionary = sortert[i]
		var punkt := _til_skjerm(Bymodell.punkt(s["kjerne"]))
		var y := 22.0 + i * 24.0
		draw_line(punkt, Vector2(x - 6, y - 5), Color(Stil.BLEKK, 0.6), 1.0, true)
		draw_circle(punkt, 3.0, Stil.PAPIR)
		draw_string(skrift, Vector2(x, y), "%d. %s" % [i + 1, s["navn"]], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Stil.BLEKK)
	draw_string(skrift, Vector2(0, size.y - 22), "Få", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Stil.SVAK)
	for i in TRINN.size():
		draw_rect(Rect2(i * 17, size.y - 14, 15, 9), TRINN[i])
	draw_string(skrift, Vector2(TRINN.size() * 17 + 4, size.y - 5), "Mange", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Stil.SVAK)
