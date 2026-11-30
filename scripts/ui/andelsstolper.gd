class_name Andelsstolper
extends Control
## Gruppens andel av innbyggerne mot andelen av stemmene, i to stolper.

var folk := 0.0
var stemmer := 0.0


func _init(andel_folk := 0.0, andel_stemmer := 0.0) -> void:
	folk = andel_folk
	stemmer = andel_stemmer
	custom_minimum_size.y = 50
	mouse_filter = MOUSE_FILTER_IGNORE


func _draw() -> void:
	var skrift := get_theme_default_font()
	var fra := 150.0
	var bredde := size.x - fra - 52.0
	var rader := [["Av innbyggerne", folk, Stil.BLEKK], ["Av stemmene", stemmer, Color("b07d1c")]]
	for i in rader.size():
		var y := 4.0 + i * 24.0
		draw_string(skrift, Vector2(0, y + 14), rader[i][0], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Stil.BLEKK)
		draw_rect(Rect2(fra, y + 2, bredde, 15), Color(Stil.BLEKK, 0.1))
		draw_rect(Rect2(fra, y + 2, bredde * float(rader[i][1]), 15), rader[i][2])
		draw_string(skrift, Vector2(fra + bredde + 8, y + 15), "%d %%" % roundi(float(rader[i][1]) * 100.0), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Stil.BLEKK)
