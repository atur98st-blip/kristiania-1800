class_name Minibar
extends Control
## En liten rad: navn, stolpe fra 0 til 100 og tallet.

var navn := ""
var verdi := 0.0
var farge := Color("5c4a34")
## Hvor stor del av bredden navnet får.
var navnedel := 0.47


func _init(tittel := "", tall := 0.0, fyll := Color("5c4a34"), tips := "") -> void:
	navn = tittel
	verdi = tall
	farge = fyll
	tooltip_text = tips
	custom_minimum_size.y = 21
	mouse_filter = MOUSE_FILTER_PASS if tips != "" else MOUSE_FILTER_IGNORE


func _draw() -> void:
	var skrift := get_theme_default_font()
	var fra := size.x * navnedel
	var bredde := size.x - fra - 34.0
	draw_string(skrift, Vector2(0, 15), navn, HORIZONTAL_ALIGNMENT_LEFT, fra - 6, 14, Stil.BLEKK)
	draw_rect(Rect2(fra, 6, bredde, 9), Color(Stil.BLEKK, 0.11))
	draw_rect(Rect2(fra, 6, bredde * clampf(verdi, 0.0, 100.0) / 100.0, 9), farge)
	draw_string(skrift, Vector2(fra + bredde + 6, 15), str(roundi(verdi)), HORIZONTAL_ALIGNMENT_RIGHT, 28, 14, Stil.BLEKK)
