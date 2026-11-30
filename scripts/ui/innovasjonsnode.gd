class_name Innovasjonsnode
extends Button
## Én rute i innovasjonstreet: bilde, navn og hvor den står.

var modell: Bymodell
var id := ""

var _bilde := TextureRect.new()
var _navn := Label.new()
var _stand := Label.new()
var _merke := Merke.new()


func sett_opp(bymodell: Bymodell, innovasjon: String) -> void:
	modell = bymodell
	id = innovasjon
	focus_mode = FOCUS_NONE
	mouse_default_cursor_shape = CURSOR_POINTING_HAND
	var rad := HBoxContainer.new()
	rad.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	rad.offset_left = 6
	rad.offset_right = -3
	rad.offset_top = 5
	rad.offset_bottom = -5
	rad.add_theme_constant_override("separation", 7)
	rad.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(rad)
	_bilde.texture = Stil.innovasjonsbilde(id)
	_bilde.custom_minimum_size = Vector2(62, 62)
	_bilde.size_flags_vertical = SIZE_SHRINK_CENTER
	_bilde.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bilde.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_bilde.mouse_filter = MOUSE_FILTER_IGNORE
	rad.add_child(_bilde)
	var tekster := VBoxContainer.new()
	tekster.size_flags_horizontal = SIZE_EXPAND_FILL
	tekster.alignment = BoxContainer.ALIGNMENT_CENTER
	tekster.add_theme_constant_override("separation", 3)
	tekster.mouse_filter = MOUSE_FILTER_IGNORE
	rad.add_child(tekster)
	_navn.text = Innovasjon.navn(modell, id)
	_navn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_navn.add_theme_font_override("font", Stil.fet())
	_navn.add_theme_font_size_override("font_size", 14)
	_navn.add_theme_constant_override("line_spacing", -2)
	tekster.add_child(_navn)
	var linje := HBoxContainer.new()
	linje.add_theme_constant_override("separation", 3)
	linje.mouse_filter = MOUSE_FILTER_IGNORE
	tekster.add_child(linje)
	_merke.size_flags_vertical = SIZE_SHRINK_BEGIN
	linje.add_child(_merke)
	_stand.size_flags_horizontal = SIZE_EXPAND_FILL
	_stand.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_stand.add_theme_font_size_override("font_size", 12)
	_stand.add_theme_constant_override("line_spacing", -2)
	linje.add_child(_stand)


func oppdater(er_merket: bool) -> void:
	var i := Innovasjon.finn(modell, id)
	var stand := Innovasjon.status(modell, id)
	var bunn := Color("3b3029")
	var kant := Color("b59a74")
	var skrift := Color("f0e4c8")
	var under := Color("e6bc5a")
	var tone := Color.WHITE
	match stand:
		"tatt":
			bunn = Color("55421f")
			kant = Color("e6bc5a")
			_stand.text = "Tatt i bruk"
			_merke.slag = "hake"
		"paa_vei":
			bunn = Color("2f3a30")
			kant = Color("8fae7e")
			under = Color("b5d3a2")
			_stand.text = "Klar i %d" % Innovasjon.klar_aar(modell, id)
			_merke.slag = "time"
		"mulig":
			_stand.text = "%d kr" % int(i["pris"])
			_merke.slag = "mynt"
			if modell.kroner < int(i["pris"]):
				under = Color("ec8a6e")
		"for_tidlig":
			bunn = Color("272019")
			kant = Color("6b5a45")
			skrift = Color("c9b996")
			under = Color("c9b996")
			tone = Color(0.6, 0.57, 0.52)
			_stand.text = "Tidligst %d" % Innovasjon.tidligst(modell, id)
			_merke.slag = "time"
		_:
			bunn = Color("272019")
			kant = Color("4a3d31")
			skrift = Color("968872")
			under = Color("968872")
			tone = Color(0.45, 0.42, 0.38)
			_stand.text = "Krever %s" % Innovasjon.navn(modell, Innovasjon.mangler(modell, id)[0]).to_lower()
			_merke.slag = "laas"
	_bilde.self_modulate = tone
	_navn.add_theme_color_override("font_color", skrift)
	_stand.add_theme_color_override("font_color", under)
	_merke.farge = under
	_merke.queue_redraw()
	for tilstand in ["normal", "hover", "pressed"]:
		var boks := Stil.boks(bunn.lightened(0.08) if tilstand == "hover" else bunn, kant, 2, 4)
		boks.set_corner_radius_all(5)
		if er_merket:
			boks.border_color = Color("ffe29a")
			boks.set_border_width_all(4)
			boks.shadow_color = Color(1.0, 0.82, 0.35, 0.45)
			boks.shadow_size = 7
		add_theme_stylebox_override(tilstand, boks)
