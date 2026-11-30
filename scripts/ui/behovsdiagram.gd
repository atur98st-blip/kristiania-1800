class_name Behovsdiagram
extends Control
## De sju forholdene for én gruppe, sortert etter hva som koster dem mest.
## Stolpen er verdien der de bor, prikkene hvor mye det teller for dem, og
## tallet til høyre hvor mange poeng det trekker livskvaliteten ned.

const RAD := 22.0

var behov: Array = []
var _over := -1


func _ready() -> void:
	custom_minimum_size.y = 22 + RAD * 7
	mouse_filter = MOUSE_FILTER_STOP
	mouse_exited.connect(func():
		_over = -1
		queue_redraw())


func sett(rader: Array) -> void:
	behov = rader
	queue_redraw()


func _rad_ved(pos: Vector2) -> int:
	var i := int((pos.y - 22.0) / RAD)
	return i if pos.y >= 22.0 and i < behov.size() else -1


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion:
		var i := _rad_ved(e.position)
		if i != _over:
			_over = i
			queue_redraw()


func _get_tooltip(pos: Vector2) -> String:
	var i := _rad_ved(pos)
	if i < 0:
		return ""
	var r: Dictionary = behov[i]
	return "%s\n\nI snitt %d av 100 der de bor.\nTeller %d prosent for dem.\nTrekker livskvaliteten ned med %d poeng.\n\nKoster dem mest i %s." % [
			r["navn"], roundi(r["verdi"]), roundi(r["vekt"] * 100.0), roundi(r["tap"]), r["verst"].get("navn", "")]


func _draw() -> void:
	var skrift := get_theme_default_font()
	var stolpe := 158.0
	var bredde := size.x - stolpe - 192.0
	for k in [[stolpe, "Der de bor"], [stolpe + bredde + 50, "Teller"], [size.x - 62, "Koster"]]:
		draw_string(skrift, Vector2(k[0], 14), k[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Stil.SVAK)
	var storst := 0.01
	for r in behov:
		storst = maxf(storst, r["vekt"])
	for i in behov.size():
		var r: Dictionary = behov[i]
		var y := 22.0 + i * RAD
		if i == _over:
			draw_rect(Rect2(-4, y, size.x + 8, RAD), Color(Stil.BLEKK, 0.08))
		draw_string(skrift, Vector2(0, y + 17), r["navn"], HORIZONTAL_ALIGNMENT_LEFT, stolpe - 6, 16, Stil.BLEKK)
		draw_rect(Rect2(stolpe, y + 6, bredde, 11), Color(Stil.BLEKK, 0.11))
		draw_rect(Rect2(stolpe, y + 6, bredde * r["verdi"] / 100.0, 11), Color("5c4a34"))
		draw_string(skrift, Vector2(stolpe + bredde + 8, y + 17), str(roundi(r["verdi"])), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Stil.BLEKK)
		var prikker := maxi(1, roundi(5.0 * r["vekt"] / storst))
		for p in 5:
			draw_circle(Vector2(stolpe + bredde + 53 + p * 12, y + 12), 4.2, Stil.BLEKK if p < prikker else Color(Stil.BLEKK, 0.15))
		draw_string(skrift, Vector2(size.x - 62, y + 17), "-%d" % roundi(r["tap"]), HORIZONTAL_ALIGNMENT_RIGHT, 40, 17, Stil.ROD if i < 2 else Stil.BLEKK)
