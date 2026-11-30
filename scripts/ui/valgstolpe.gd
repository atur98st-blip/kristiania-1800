class_name Valgstolpe
extends Control
## Mandatene i bystyret som en stripe delt mellom partiene, med navn og antall
## under. Den tynne stripen over viser bystyret før valget.

var modell: Bymodell
var resultat: Dictionary = {}


func _init(m: Bymodell, valg: Dictionary) -> void:
	modell = m
	resultat = valg
	custom_minimum_size = Vector2(540, 74)
	mouse_filter = MOUSE_FILTER_PASS
	tooltip_text = _tips()


func _tips() -> String:
	var linjer: Array = []
	for id in resultat["grupper"]:
		var g: Dictionary = resultat["grupper"][id]
		var deler: Array = []
		for p in Politikk.sortert(modell, g["partier"]):
			deler.append("%s %d %%" % [Politikk.parti(modell, p)["navn"], roundi(float(g["partier"][p]) * 100.0)])
		linjer.append("%s: %s stemte. %s." % [Samfunn.info(modell, id)["kort"], Bymodell.tusen(roundi(float(g["stemte"]) / 100.0) * 100), ", ".join(deler)])
	linjer.append("")
	linjer.append("Radikale velgere går over til %s." % Politikk.parti(modell, modell.regler_valg["radikalt_parti"])["navn"])
	linjer.append("Hvor mange som stemmer, følger den politiske bevisstheten.")
	return "\n".join(linjer)


func _draw() -> void:
	var skrift := get_theme_default_font()
	var mandater := int(modell.regler_valg["mandater"])
	var bredde := size.x
	var x := 0.0
	var forrige: Dictionary = resultat.get("for", {})
	if not forrige.is_empty():
		for p in Politikk.partier(modell):
			var w := bredde * float(forrige.get(p["id"], 0.0))
			draw_rect(Rect2(x, 0, w, 5), Color(p["farge"], 0.55))
			x += w
	x = 0.0
	for p in Politikk.partier(modell):
		var antall := int(resultat["mandater"].get(p["id"], 0))
		var w := bredde * antall / float(mandater)
		draw_rect(Rect2(x, 9, w, 26), Color(p["farge"]))
		if w > 1.0:
			draw_line(Vector2(x + w, 9), Vector2(x + w, 35), Stil.PAPIR, 2.0)
		x += w
	draw_rect(Rect2(0, 9, bredde, 26), Stil.BLEKK, false, 1.5)
	var midt := bredde * 0.5
	draw_line(Vector2(midt, 5), Vector2(midt, 39), Stil.BLEKK, 1.0)
	x = 0.0
	for p in Politikk.partier(modell):
		var antall := int(resultat["mandater"].get(p["id"], 0))
		var tekst := "%s %d" % [p["navn"], antall]
		draw_string(skrift, Vector2(x, 60), tekst, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Stil.BLEKK)
		x += maxf(skrift.get_string_size(tekst, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 22.0, 0.0)
