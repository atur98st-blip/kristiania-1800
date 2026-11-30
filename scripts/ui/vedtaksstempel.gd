extends Control
## Stempel fra 1814-spillet.
var skrift: Font

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(136, 38)
	pivot_offset = size * 0.5
	rotation = -0.08
	modulate.a = 0
	scale = Vector2.ONE * 1.65
	var tween := create_tween().set_parallel()
	tween.tween_property(self, "modulate:a", 1.0, 0.12)
	tween.tween_property(self, "scale", Vector2.ONE * 0.96, 0.16).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tween.chain().tween_property(self, "scale", Vector2.ONE, 0.08)

func _draw() -> void:
	var ink := Color("853d32")
	draw_rect(Rect2(1, 1, 134, 36), ink, false, 2.1)
	draw_rect(Rect2(5, 5, 126, 28), Color(ink, 0.7), false, 0.8)
	draw_string(skrift, Vector2(5, 27), "VEDTATT", HORIZONTAL_ALIGNMENT_CENTER, 126, 22, ink)
	for point in [Vector2(18, 1), Vector2(93, 37), Vector2(1, 13), Vector2(135, 28), Vector2(57, 5)]:
		draw_line(point, point + Vector2(3, 0.6), Color("d6c9ae"), 1.1, true)
