class_name Faremaaler
extends Control
## Topplinjens to målere: den meldte uroen som et intervall, og bystyrets tillit.
## Streken viser grensen der det blir farlig. Et klikk åpner samfunnsoversikten.

signal trykket

var modell: Bymodell
## "uro" eller "tillit".
var slag := "uro"


func _ready() -> void:
	custom_minimum_size = Vector2(216, 48)
	mouse_filter = MOUSE_FILTER_STOP
	mouse_default_cursor_shape = CURSOR_POINTING_HAND


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		trykket.emit()


func _get_tooltip(_pos: Vector2) -> String:
	if modell == null:
		return ""
	var grenser: Dictionary = modell.regler_samfunn["tap"]
	if slag == "uro":
		return "Uro slik den meldes til deg. Du får bare et anslag.\n\nStreken står på %d. Ligger uroen over den to perioder på rad,\ner det opprør og tiden din er over.\n\nUro kommer av grupper som både er radikale og lite lojale.\nKlikk for å se hvem." % grenser["uro_grense"]
	return "Bystyrets tillit er lojaliteten til dem som har stemmerett.\n\nStreken står på %d. Ligger tilliten under den to perioder på rad,\nblir du avsatt.\n\nKlikk for å se gruppene." % grenser["tillit_grense"]


func _draw() -> void:
	if modell == null or modell.stemning.is_empty():
		return
	var skrift := get_theme_default_font()
	var bredde := size.x
	var spor := Rect2(0, 31, bredde, 11)
	var uro := slag == "uro"
	var grense := float(modell.regler_samfunn["tap"]["uro_grense" if uro else "tillit_grense"])
	var varslet := modell.varsler.has("opprør" if uro else "mistillit")
	var tekst: String
	var fare: bool
	if uro:
		var meldt := Samfunn.meldt_uro(modell)
		tekst = "Uro %d til %d" % [roundi(meldt.x), roundi(meldt.y)]
		fare = varslet or meldt.y >= grense
	else:
		var verdi := Samfunn.tillit(modell)
		tekst = "Tillit %d" % roundi(verdi)
		fare = varslet or verdi < grense + 5.0
	if varslet:
		tekst += ", varsel!"
	draw_string(skrift, Vector2(0, 21), tekst, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color("ff9a7a") if fare else Stil.PAPIR)
	draw_rect(spor, Color("16110d"))
	if uro:
		var meldt := Samfunn.meldt_uro(modell)
		var fra := spor.position.x + meldt.x / 100.0 * bredde
		var til := spor.position.x + meldt.y / 100.0 * bredde
		draw_rect(Rect2(fra, spor.position.y + 1, maxf(4.0, til - fra), spor.size.y - 2), Color("e0603f") if fare else Color("c9a45a"))
	else:
		var verdi := Samfunn.tillit(modell)
		draw_rect(Rect2(0, spor.position.y + 1, verdi / 100.0 * bredde, spor.size.y - 2), Color("e0603f") if fare else Color("c9a45a"))
	var x := grense / 100.0 * bredde
	draw_line(Vector2(x, spor.position.y - 4), Vector2(x, spor.end.y + 3), Color("ff9a7a"), 2.0)
