class_name Faktavindu
extends Control
## Vinduet som åpnes når en innovasjon tas i bruk: overskrift, bilde og tekst.

var _tittel: Label
var _bilde := TextureRect.new()
var _tekst := RichTextLabel.new()
var _rulle := ScrollContainer.new()
static var _fakta: Dictionary = {}


static func fakta(id: String) -> Dictionary:
	if _fakta.is_empty():
		var lest = JSON.parse_string(FileAccess.get_file_as_string("res://data/innovasjonsfakta.json"))
		if lest is Dictionary:
			_fakta = lest
	return _fakta.get(id, {})


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	var slor := ColorRect.new()
	slor.color = Color(0.06, 0.04, 0.03, 0.72)
	slor.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	slor.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed:
			hide())
	add_child(slor)
	var ark := PanelContainer.new()
	ark.set_anchors_and_offsets_preset(PRESET_CENTER)
	ark.offset_left = -400
	ark.offset_right = 400
	ark.offset_top = -405
	ark.offset_bottom = 405
	var papir := Stil.boks(Stil.PAPIR, Stil.MESSING, 3, 26)
	papir.shadow_color = Color(0, 0, 0, 0.5)
	papir.shadow_size = 14
	ark.add_theme_stylebox_override("panel", papir)
	add_child(ark)
	var alt := VBoxContainer.new()
	alt.add_theme_constant_override("separation", 12)
	ark.add_child(alt)
	var topp := HBoxContainer.new()
	alt.add_child(topp)
	_tittel = Stil.tekst(topp, "", 32, Stil.BLEKK, true)
	_tittel.size_flags_horizontal = SIZE_EXPAND_FILL
	var lukk := Button.new()
	lukk.text = "×"
	lukk.flat = true
	lukk.focus_mode = FOCUS_NONE
	lukk.tooltip_text = "Lukk (Esc)"
	lukk.add_theme_font_size_override("font_size", 30)
	for farge in ["font_color", "font_hover_color", "font_pressed_color"]:
		lukk.add_theme_color_override(farge, Stil.BLEKK if farge == "font_color" else Stil.ROD)
	lukk.pressed.connect(hide)
	topp.add_child(lukk)
	_bilde.custom_minimum_size.y = 300
	_bilde.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bilde.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	alt.add_child(_bilde)
	_rulle.size_flags_vertical = SIZE_EXPAND_FILL
	_rulle.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	alt.add_child(_rulle)
	_tekst.bbcode_enabled = true
	_tekst.fit_content = true
	_tekst.scroll_active = false
	_tekst.size_flags_horizontal = SIZE_EXPAND_FILL
	_tekst.add_theme_color_override("default_color", Stil.BLEKK)
	_tekst.add_theme_font_size_override("normal_font_size", 18)
	_tekst.add_theme_constant_override("paragraph_separation", 12)
	_rulle.add_child(_tekst)
	hide()


func vis(modell: Bymodell, id: String) -> void:
	var f := fakta(id)
	_tittel.text = Innovasjon.navn(modell, id)
	_bilde.texture = Stil.innovasjonsbilde(id)
	var tekst := "\n".join(f.get("tekst", [Innovasjon.finn(modell, id)["om"]]))
	var kilder: Array = f.get("kilder", [])
	if not kilder.is_empty():
		tekst += "\n[font_size=14][color=#6b5a45]Kilder: %s.[/color][/font_size]" % ", ".join(kilder.map(func(k): return k["navn"]))
	_tekst.text = tekst
	_rulle.scroll_vertical = 0
	show()


func _unhandled_key_input(e: InputEvent) -> void:
	if visible and e.is_pressed() and e.is_action("ui_cancel"):
		hide()
		get_viewport().set_input_as_handled()
