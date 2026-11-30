class_name Merke
extends Control
## Småtegn som sier hvor noe står: mynt, hengelås, hake eller timeglass.

var slag := "mynt"
var farge := Color("e6bc5a")


func _ready() -> void:
	custom_minimum_size = Vector2(14, 18)
	mouse_filter = MOUSE_FILTER_IGNORE


func _draw() -> void:
	match slag:
		"mynt":
			draw_circle(Vector2(7, 10), 6.0, farge)
			draw_circle(Vector2(7, 10), 2.6, farge.darkened(0.45))
		"laas":
			draw_arc(Vector2(7, 8), 4.0, PI, TAU, 12, farge, 2.0)
			draw_rect(Rect2(1.5, 8, 11, 8), farge)
		"hake":
			draw_polyline(PackedVector2Array([Vector2(1, 10), Vector2(5, 15), Vector2(13, 5)]), farge, 3.0)
		"time":
			draw_colored_polygon(PackedVector2Array([Vector2(2, 4), Vector2(12, 4), Vector2(7, 10)]), farge)
			draw_colored_polygon(PackedVector2Array([Vector2(7, 10), Vector2(12, 16), Vector2(2, 16)]), farge)
