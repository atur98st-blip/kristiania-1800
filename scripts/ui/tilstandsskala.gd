class_name Tilstandsskala
extends Control
## Én tilstand fra 0 til 100 med grensen som betyr noe, forrige periodes verdi
## og endringen. Verktøytipset viser hva som drar den.

var navn := ""
var verdi := 0.0
var forrige := 0.0
var grense := -1.0
var grensetekst := ""
## Sant når det er ille at verdien kommer over grensen, usant når det er ille under.
var ille_over := false
var tips := ""


func _ready() -> void:
	custom_minimum_size.y = 31
	mouse_filter = MOUSE_FILTER_PASS


func sett(tittel: String, naa: float, for_: float, graense: float, merke: String, over: bool, forklaring: String) -> void:
	navn = tittel
	verdi = naa
	forrige = for_
	grense = graense
	grensetekst = merke
	ille_over = over
	tips = forklaring
	tooltip_text = forklaring
	queue_redraw()


func _draw() -> void:
	var skrift := get_theme_default_font()
	var fra := 150.0
	var bredde := size.x - fra - 96.0
	var ille := grense >= 0.0 and (verdi >= grense if ille_over else verdi < grense)
	draw_string(skrift, Vector2(0, 23), navn, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Stil.BLEKK)
	var spor := Rect2(fra, 12, bredde, 13)
	draw_rect(spor, Color(Stil.BLEKK, 0.11))
	draw_rect(Rect2(fra, 12, bredde * verdi / 100.0, 13), Stil.ROD if ille else Color("5c4a34"))
	# Forrige periode, som en lys strek.
	var fx := fra + bredde * forrige / 100.0
	draw_line(Vector2(fx, 9), Vector2(fx, 28), Color(Stil.BLEKK, 0.55), 1.5)
	if grense >= 0.0:
		var gx := fra + bredde * grense / 100.0
		draw_line(Vector2(gx, 6), Vector2(gx, 31), Stil.ROD, 2.0)
		draw_string(skrift, Vector2(gx + 3, 9), grensetekst, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Stil.ROD)
	draw_string(skrift, Vector2(fra + bredde + 10, 24), str(roundi(verdi)), HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Stil.ROD if ille else Stil.BLEKK)
	var endring := roundi(verdi) - roundi(forrige)
	if endring != 0:
		draw_string(skrift, Vector2(fra + bredde + 46, 23), "%+d" % endring, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Stil.SVAK)
