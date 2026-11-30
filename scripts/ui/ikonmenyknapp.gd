class_name Ikonmenyknapp
extends Button
## Fast ikonfelt; bare tekstfeltet og treffområdet utvides mot høyre.

const SIDE := 46.0
const INK := Color(0.24, 0.19, 0.13)
var caption: String = ""
var symbol: Texture2D
var _label: Label
var _merke := Label.new()
var _picture: TextureRect
var _motion: Tween
var _expanded: bool = false
var _pointer_inside: bool = false
var _open_width: float = SIDE


func _ready() -> void:
	custom_minimum_size = Vector2(SIDE, SIDE)
	mouse_default_cursor_shape = CURSOR_POINTING_HAND
	size = custom_minimum_size
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	toggle_mode = true
	for state in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
		var box := StyleBoxFlat.new()
		box.bg_color = Color(0.94, 0.915, 0.855)
		box.border_color = Color(0.46, 0.39, 0.29, 0.7)
		box.set_border_width_all(1)
		box.set_corner_radius_all(1)
		box.set_content_margin_all(0)
		if state in ["hover", "hover_pressed"]:
			box.bg_color = Color(0.98, 0.96, 0.90)
		if state in ["pressed", "hover_pressed"]:
			box.border_width_left = 3
			box.border_color = Color(0.39, 0.23, 0.19)
		if state == "focus":
			box.draw_center = false
			box.set_border_width_all(2)
			box.border_color = Color(0.39, 0.23, 0.19)
		add_theme_stylebox_override(state, box)
	_picture = TextureRect.new()
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.texture = symbol
	_picture.position = Vector2(9, 9)
	_picture.size = Vector2(28, 28)
	_picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_picture)
	_merke.position = Vector2(27, -3)
	_merke.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_merke.add_theme_color_override("font_color", Stil.ROD)
	_merke.add_theme_color_override("font_outline_color", Color(0.98, 0.96, 0.90))
	_merke.add_theme_constant_override("outline_size", 5)
	_merke.add_theme_font_size_override("font_size", 17)
	_merke.add_theme_font_override("font", Stil.fet())
	_merke.hide()
	add_child(_merke)
	_label = Label.new()
	_label.text = caption
	_label.position = Vector2(SIDE + 2, 0)
	_label.size = Vector2(260, SIDE)
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.add_theme_font_size_override("font_size", 19)
	_label.add_theme_color_override("font_color", INK)
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.modulate.a = 0.0
	add_child(_label)
	_open_width = SIDE + 12 + _label.get_theme_font("font").get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x + 22
	mouse_entered.connect(func():
		_pointer_inside = true
		_update_expansion())
	mouse_exited.connect(func():
		_pointer_inside = false
		_update_expansion())
	focus_entered.connect(_update_expansion)
	focus_exited.connect(_update_expansion)
	# Et museklikk skal ikke holde teksten åpen etter at pekeren går bort.
	pressed.connect(func():
		if _pointer_inside:
			release_focus())


func _update_expansion() -> void:
	var expand := _pointer_inside or has_focus()
	if expand == _expanded:
		return
	_expanded = expand
	if _motion != null:
		_motion.kill()
	_motion = create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_motion.tween_property(self, "size:x", _open_width if expand else SIDE, 0.24 if expand else 0.18)
	_motion.tween_property(_label, "position:x", SIDE + 12.0 if expand else SIDE + 2.0, 0.24)
	_motion.tween_property(_label, "modulate:a", 1.0 if expand else 0.0, 0.16)
	_motion.tween_property(_picture, "size", Vector2(26, 26) if expand else Vector2(28, 28), 0.24)
	_motion.tween_property(_picture, "position", Vector2(10, 10) if expand else Vector2(9, 9), 0.24)

func sett_merke(antall: int) -> void:
	_merke.text = str(antall)
	_merke.visible = antall > 0
