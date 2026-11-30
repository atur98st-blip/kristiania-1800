class_name Folkefigurer
extends Control
## Hundre innbyggere. De mørke er gruppen, og de med gul seddel over hodet har
## stemmerett. Under: gruppens andel av folket mot andelen av stemmene.

var andel := 0.0
var med_stemmerett := 0.0
var stemmeandel := 0.0
var navn := ""


func _ready() -> void:
	custom_minimum_size.y = 178
	mouse_filter = MOUSE_FILTER_PASS


func sett(gruppe: String, folk: float, rett: float, stemmer: float) -> void:
	navn = gruppe
	andel = folk
	med_stemmerett = rett
	stemmeandel = stemmer
	queue_redraw()


func _antall() -> int:
	return roundi(andel * 100.0)


func _get_tooltip(_pos: Vector2) -> String:
	return "Av 100 innbyggere er %d %s.\n%d av dem har stemmerett.\n\nNår en gruppe er en større del av folket enn av stemmene,\nvokser radikalismen raskere når de er misfornøyde.\n\nAndelene er foreløpige tall." % [
			_antall(), navn.to_lower(), roundi(_antall() * med_stemmerett)]


func _draw() -> void:
	var skrift := get_theme_default_font()
	var kolonner := 25
	var rute := Vector2(size.x / kolonner, 25.0)
	var i_gruppen := _antall()
	var stemmer := roundi(i_gruppen * med_stemmerett)
	for i in 100:
		var p := Vector2((i % kolonner) * rute.x + rute.x / 2.0, (i / kolonner) * rute.y + 9.0)
		var farge := Stil.BLEKK if i < i_gruppen else Color(Stil.BLEKK, 0.17)
		draw_circle(p + Vector2(0, 3), 3.6, farge)
		draw_colored_polygon(PackedVector2Array([p + Vector2(-3, 8), p + Vector2(3, 8), p + Vector2(6.5, 20), p + Vector2(-6.5, 20)]), farge)
		if i < stemmer:
			draw_rect(Rect2(p + Vector2(3, -7), Vector2(8, 10)), Color("d9a22e"))
			draw_rect(Rect2(p + Vector2(3, -7), Vector2(8, 10)), Stil.BLEKK, false, 1.0)
	var y := 108.0
	var bredde := size.x - 212.0
	for rad in [["Andel av folket", andel, Stil.BLEKK], ["Andel av stemmene", stemmeandel, Color("b07d1c")]]:
		draw_string(skrift, Vector2(0, y + 13), rad[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Stil.BLEKK)
		draw_rect(Rect2(164, y + 1, bredde, 14), Color(Stil.BLEKK, 0.1))
		draw_rect(Rect2(164, y + 1, bredde * float(rad[1]), 14), rad[2])
		draw_string(skrift, Vector2(172 + bredde, y + 13), "%d %%" % roundi(float(rad[1]) * 100.0), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Stil.BLEKK)
		y += 21.0
	var gap := andel - stemmeandel
	var forklaring := "Flere enn stemmene tilsier: utenfor bystyret." if gap > 0.05 else (
			"Mer å si i bystyret enn folketallet tilsier." if gap < -0.05 else "Stemmene svarer omtrent til folketallet.")
	draw_string(skrift, Vector2(0, y + 17), forklaring, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Stil.ROD if gap > 0.05 else Stil.SVAK)
