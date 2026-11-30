class_name Utvikling
extends Control
## Linjediagram over periodene. To linjer med samme skala fra 0 til 100,
## navn ved enden av hver linje og tall når musa holdes over.

## [{"navn": tekst, "farge": farge, "verdier": [tall]}]
var linjer: Array = []
var aar: Array = []
var forste := 1887
var siste := 1911
var _over := -1


func _ready() -> void:
	custom_minimum_size.y = 112
	mouse_filter = MOUSE_FILTER_STOP
	mouse_exited.connect(func():
		_over = -1
		queue_redraw())


func sett(nye_linjer: Array, nye_aar: Array, fra: int, til: int) -> void:
	linjer = nye_linjer
	aar = nye_aar
	forste = fra
	siste = til
	_over = -1
	queue_redraw()


func _felt() -> Rect2:
	return Rect2(34, 24, size.x - 34 - 108, size.y - 24 - 22)


func _x(a: float) -> float:
	var felt := _felt()
	return felt.position.x + felt.size.x * (a - forste) / maxf(1.0, siste - forste)


func _y(v: float) -> float:
	var felt := _felt()
	return felt.end.y - felt.size.y * clampf(v, 0.0, 100.0) / 100.0


func _gui_input(e: InputEvent) -> void:
	if not e is InputEventMouseMotion or aar.is_empty():
		return
	var naer := 0
	for i in aar.size():
		if absf(_x(aar[i]) - e.position.x) < absf(_x(aar[naer]) - e.position.x):
			naer = i
	if naer != _over:
		_over = naer
		queue_redraw()


func _get_tooltip(_pos: Vector2) -> String:
	if _over < 0 or _over >= aar.size():
		return ""
	var tekst := str(aar[_over])
	for l in linjer:
		tekst += "\n%s %d" % [l["navn"], roundi(l["verdier"][_over])]
	return tekst


func _draw() -> void:
	var skrift := get_theme_default_font()
	var felt := _felt()
	for v in [0, 50, 100]:
		draw_line(Vector2(felt.position.x, _y(v)), Vector2(felt.end.x, _y(v)), Color(Stil.BLEKK, 0.16 if v > 0 else 0.4), 1.0)
		draw_string(skrift, Vector2(0, _y(v) + 5), str(v), HORIZONTAL_ALIGNMENT_RIGHT, 28, 13, Stil.SVAK)
	for a in range(forste, siste + 1, 4):
		draw_string(skrift, Vector2(_x(a) - 18, size.y - 5), str(a), HORIZONTAL_ALIGNMENT_CENTER, 36, 13, Stil.SVAK)
	# Tegnforklaring øverst.
	var lx := felt.position.x
	for l in linjer:
		draw_line(Vector2(lx, 9), Vector2(lx + 18, 9), l["farge"], 3.0)
		draw_string(skrift, Vector2(lx + 24, 14), l["navn"], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Stil.BLEKK)
		lx += 36 + skrift.get_string_size(l["navn"], HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
	if aar.is_empty():
		return
	if _over >= 0:
		draw_line(Vector2(_x(aar[_over]), felt.position.y), Vector2(_x(aar[_over]), felt.end.y), Color(Stil.BLEKK, 0.45), 1.0)
	var brukt: Array[float] = []
	for l in linjer:
		var punkter := PackedVector2Array()
		for i in aar.size():
			punkter.append(Vector2(_x(aar[i]), _y(l["verdier"][i])))
		if punkter.size() > 1:
			draw_polyline(punkter, l["farge"], 2.0, true)
		var ende := punkter[punkter.size() - 1]
		draw_circle(ende, 5.5, Stil.PAPIR)
		draw_circle(ende, 4.0, l["farge"])
		var ty := ende.y + 5
		for annen in brukt:
			if absf(ty - annen) < 15.0:
				ty = annen + (15.0 if ty >= annen else -15.0)
		brukt.append(ty)
		draw_string(skrift, Vector2(ende.x + 10, ty), "%d" % roundi(l["verdier"][aar.size() - 1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Stil.BLEKK)
		if _over >= 0:
			draw_circle(punkter[_over], 4.0, l["farge"])
