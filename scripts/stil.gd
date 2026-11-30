class_name Stil
extends RefCounted
## Farger og småting som brukes av alle vinduene.

const BUNN := Color("221b16")
const TRE := Color("2e241c")
const MESSING := Color("9a7a44")
const PAPIR := Color("eadfc2")
const PAPIR_MORK := Color("ddcfab")
const BLEKK := Color("2b2118")
const SVAK := Color("6b5a45")
const ROD := Color("93301c")
const GRONN := Color("3f6136")
## Linjene i diagrammene. Kontrollert for fargesvakhet mot papirfargen.
const LOJALITET := Color("2a62a8")
const RADIKALISME := Color("b83a24")

static var _fet: FontVariation


static func fet() -> Font:
	if _fet == null:
		_fet = FontVariation.new()
		_fet.base_font = ThemeDB.fallback_font
		_fet.variation_embolden = 0.55
	return _fet


static func tekst(forelder: Node, innhold: String, storrelse := 17, farge := BLEKK, tykk := false, brytes := false) -> Label:
	var e := Label.new()
	e.text = innhold
	e.add_theme_font_size_override("font_size", storrelse)
	e.add_theme_color_override("font_color", farge)
	if tykk:
		e.add_theme_font_override("font", fet())
	if brytes:
		e.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	forelder.add_child(e)
	return e


static func overskrift(forelder: Node, innhold: String, hoyre := "") -> void:
	var rad := HBoxContainer.new()
	forelder.add_child(rad)
	var v := tekst(rad, innhold, 20, BLEKK, true)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if hoyre != "":
		tekst(rad, hoyre, 15, SVAK)
	var strek := ColorRect.new()
	strek.color = Color(BLEKK, 0.45)
	strek.custom_minimum_size.y = 1
	strek.mouse_filter = Control.MOUSE_FILTER_IGNORE
	forelder.add_child(strek)


static func boks(farge: Color, kant := Color.TRANSPARENT, bredde := 0, marg := 12.0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = farge
	s.border_color = kant
	s.set_border_width_all(bredde)
	s.set_content_margin_all(marg)
	return s


static var _kilder: Dictionary = {}


static func innovasjonsbilde(id: String) -> Texture2D:
	var sti := "res://art/innovasjoner/%s.jpg" % id
	return load(sti) if ResourceLoader.exists(sti) else null


## Opphav og lisens for et innovasjonsbilde.
static func kilde(id: String) -> Dictionary:
	if _kilder.is_empty() and FileAccess.file_exists("res://data/innovasjonsbilder.json"):
		var lest = JSON.parse_string(FileAccess.get_file_as_string("res://data/innovasjonsbilder.json"))
		if lest is Dictionary:
			_kilder = lest
	return _kilder.get(id, {})


static func bilde(id: String) -> Texture2D:
	# En PNG med samme navn går foran tegningen, så bildene kan byttes ut.
	for ending in ["png", "jpg", "svg"]:
		var sti := "res://art/grupper/%s.%s" % [id, ending]
		if ResourceLoader.exists(sti):
			return load(sti)
	return null
