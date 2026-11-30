class_name Byggerute
extends Button
## Én rute i byggepanelet: bilde, navn og pris under hverandre.

var _bilde := TextureRect.new()
var _navn := Label.new()
var _pris := Label.new()


func sett_opp(bilde: Texture2D, navn: String) -> void:
	focus_mode = FOCUS_NONE
	mouse_default_cursor_shape = CURSOR_POINTING_HAND
	size_flags_horizontal = SIZE_EXPAND_FILL
	size_flags_vertical = SIZE_EXPAND_FILL
	custom_minimum_size = Vector2(0, 112)
	var kolonne := VBoxContainer.new()
	kolonne.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	kolonne.offset_left = 6
	kolonne.offset_right = -6
	kolonne.offset_top = 6
	kolonne.offset_bottom = -5
	kolonne.add_theme_constant_override("separation", 1)
	kolonne.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(kolonne)
	_bilde.texture = bilde
	_bilde.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bilde.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_bilde.size_flags_vertical = SIZE_EXPAND_FILL
	_bilde.custom_minimum_size.y = 56
	_bilde.mouse_filter = MOUSE_FILTER_IGNORE
	kolonne.add_child(_bilde)
	_navn.text = navn
	_navn.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_navn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_navn.add_theme_font_override("font", Stil.fet())
	_navn.add_theme_font_size_override("font_size", 15)
	kolonne.add_child(_navn)
	_pris.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pris.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_pris.add_theme_font_size_override("font_size", 14)
	kolonne.add_child(_pris)


## tilstand er "klar", "valgt", "laast", "gjort" eller "av".
func oppdater(pris: String, tilstand: String, tips: String, for_dyr := false) -> void:
	_pris.text = pris
	tooltip_text = tips
	disabled = tilstand == "av" or tilstand == "gjort"
	var bunn := Color("3b3029")
	var kant := Color("b59a74")
	var skrift := Color("f0e4c8")
	var under := Color("e6bc5a")
	var tone := Color.WHITE
	match tilstand:
		"valgt":
			bunn = Color("55421f")
			kant = Color("ffe29a")
		"gjort":
			bunn = Color("2f3a30")
			kant = Color("8fae7e")
			under = Color("b5d3a2")
		"laast", "av":
			bunn = Color("272019")
			kant = Color("4a3d31")
			skrift = Color("968872")
			under = Color("968872")
			tone = Color(0.5, 0.47, 0.42)
	if for_dyr and tilstand == "klar":
		under = Color("ec8a6e")
	_bilde.self_modulate = tone
	_navn.add_theme_color_override("font_color", skrift)
	_pris.add_theme_color_override("font_color", under)
	for stil in ["normal", "hover", "pressed", "disabled", "focus"]:
		var boks := Stil.boks(bunn.lightened(0.08) if stil == "hover" else bunn, kant, 3 if tilstand == "valgt" else 2, 4)
		boks.set_corner_radius_all(4)
		if stil == "focus":
			boks.draw_center = false
		add_theme_stylebox_override(stil, boks)
