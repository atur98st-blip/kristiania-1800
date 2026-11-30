extends Control
## A fictional ink flourish, drawn stroke by stroke; no real person's signature.
signal finished
var progress := 0.0
var arrival := 0.0
var lift := 0.0
var _strokes: Array[PackedVector2Array] = []
var _length := 0.0
var _animation: Tween

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size.y = 110
	var raw := [
		[Vector2(12, 69), Vector2(24, 34), Vector2(44, 17), Vector2(32, 70), Vector2(21, 54), Vector2(52, 49)],
		[Vector2(46, 66), Vector2(54, 67)],
		[Vector2(70, 66), Vector2(100, 18), Vector2(90, 10), Vector2(79, 52), Vector2(111, 61),
		Vector2(124, 44), Vector2(116, 39), Vector2(109, 57), Vector2(131, 62), Vector2(147, 38),
		Vector2(138, 57), Vector2(155, 47), Vector2(162, 61), Vector2(175, 40), Vector2(173, 60),
		Vector2(193, 44), Vector2(200, 49), Vector2(181, 72), Vector2(173, 80), Vector2(178, 87),
		Vector2(199, 63), Vector2(219, 45), Vector2(207, 46), Vector2(209, 60), Vector2(230, 51),
		Vector2(252, 30), Vector2(241, 21), Vector2(228, 65), Vector2(257, 57), Vector2(279, 50)],
		[Vector2(60, 78), Vector2(141, 73), Vector2(228, 74), Vector2(291, 70), Vector2(302, 59), Vector2(272, 65)]
	]
	for points in raw:
		var curve := Curve2D.new()
		for i in points.size():
			var tangent: Vector2 = (points[mini(i + 1, points.size() - 1)] - points[maxi(0, i - 1)]) / 6.0
			curve.add_point(points[i], -tangent, tangent)
		var stroke := PackedVector2Array()
		for i in points.size() - 1:
			for step in 12:
				stroke.append(curve.sample(i, float(step) / 12.0))
		stroke.append(points[-1])
		for i in stroke.size() - 1:
			_length += stroke[i].distance_to(stroke[i + 1])
		_strokes.append(stroke)

func play() -> void:
	if _animation != null:
		_animation.kill()
	progress = 0
	arrival = 0
	lift = 0
	show()
	_animation = create_tween()
	_animation.tween_method(func(v: float): arrival = v; queue_redraw(), 0.0, 1.0, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_animation.tween_method(func(v: float): progress = v; queue_redraw(), 0.0, 1.0, 1.35)
	_animation.tween_interval(0.22)
	_animation.tween_method(func(v: float): lift = v; queue_redraw(), 0.0, 1.0, 0.2)
	_animation.tween_callback(func(): finished.emit())

func _draw() -> void:
	if _strokes.is_empty():
		return
	var scale_factor := minf(1.0, (size.x - 24) / 320.0)
	var origin := Vector2((size.x - 320 * scale_factor) / 2, 0)
	var remaining: float = progress * _length
	var tip: Vector2 = _strokes[0][0]
	var ink := Color("343029")
	draw_line(Vector2(12, 97), Vector2(size.x - 12, 97), Color("b7a88b"), 1, true)
	for stroke in _strokes:
		for i in stroke.size() - 1:
			var distance: float = stroke[i].distance_to(stroke[i + 1])
			if remaining <= 0:
				break
			var end := stroke[i].lerp(stroke[i + 1], minf(1, remaining / maxf(distance, 0.001)))
			draw_line(origin + stroke[i] * scale_factor, origin + end * scale_factor, ink, 1.4 + 0.4 * sin(i * 0.4), true)
			tip = end
			remaining -= distance
		if remaining <= 0:
			break
	var nib := origin + tip * scale_factor
	nib = Vector2(size.x + 20, -30).lerp(nib, arrival) + Vector2(8, -22) * lift
	_draw_pen(nib, 1.0 - lift)

func _draw_pen(tip: Vector2, alpha: float) -> void:
	var shaft := Vector2(49, -66)
	var spine := tip + shaft
	var feather := PackedVector2Array([tip + Vector2(12, -18), tip + Vector2(17, -43),
		tip + Vector2(32, -65), tip + Vector2(54, -78), tip + Vector2(52, -53),
		tip + Vector2(39, -32), tip + Vector2(21, -19)])
	draw_colored_polygon(feather, Color(0.96, 0.91, 0.77, alpha))
	draw_polyline(feather, Color(0.55, 0.46, 0.31, alpha), 1, true)
	draw_line(tip + Vector2(3, -4), spine, Color(0.62, 0.47, 0.25, alpha), 2.4, true)
	for i in 9:
		var centre := tip + shaft * (0.30 + i * 0.07)
		draw_line(centre, centre + Vector2(-7, -4), Color(0.71, 0.63, 0.45, alpha), 0.8, true)
		draw_line(centre, centre + Vector2(7, 1), Color(0.71, 0.63, 0.45, alpha), 0.8, true)
	draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(3, -12), tip + Vector2(9, -7)]), Color(0.32, 0.27, 0.18, alpha))
