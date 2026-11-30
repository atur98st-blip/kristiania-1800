class_name Strokboble
extends Control
## Opplysningene om et strøk i en lapp på kartet, med en kile som peker på
## strøket. Lappen følger kartet når det flyttes og zoomes.

signal sak_valgt(id: String)
signal samfunn_valgt

const BREDDE := 330.0

var kart: Kartvisning
var modell: Bymodell
var strok: Dictionary = {}
var _lapp := PanelContainer.new()
var _innhold := VBoxContainer.new()
var _anker := Vector2.ZERO
var _lukket := ""


func sett_opp(k: Kartvisning) -> void:
	kart = k
	modell = k.modell
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	var papir := Stil.boks(Color("efe5cb"), Stil.BLEKK, 2, 14)
	papir.set_corner_radius_all(4)
	papir.shadow_color = Color(0, 0, 0, 0.38)
	papir.shadow_size = 10
	papir.shadow_offset = Vector2(3, 4)
	_lapp.add_theme_stylebox_override("panel", papir)
	_lapp.mouse_filter = MOUSE_FILTER_STOP
	_lapp.custom_minimum_size.x = BREDDE
	add_child(_lapp)
	_innhold.add_theme_constant_override("separation", 1)
	_lapp.add_child(_innhold)
	hide()


func vis(s: Dictionary, sak: Dictionary) -> void:
	if s.is_empty() or s.get("id", "") == _lukket:
		if s.is_empty():
			_lukket = ""
		strok = s
		hide()
		return
	strok = s
	for barn in _innhold.get_children():
		_innhold.remove_child(barn)
		barn.queue_free()
	_bygg(s, sak)
	show()
	_lapp.reset_size()
	_plasser()


func lukk() -> void:
	_lukket = strok.get("id", "")
	hide()


func _process(_delta: float) -> void:
	if visible:
		_plasser()
		queue_redraw()


func _plasser() -> void:
	if strok.is_empty():
		return
	_anker = kart.skjerm(Bymodell.punkt(strok["kjerne"]), 3.0)
	var mal := _lapp.get_combined_minimum_size()
	_lapp.size = mal
	var x := _anker.x + 80.0
	if kart.hoyre_marg > 0.0:
		# Kartet har holdt av plass til lappen til høyre.
		x = size.x - mal.x - 24.0
	elif x + mal.x > size.x - 14.0:
		x = _anker.x - 80.0 - mal.x
	x = clampf(x, 14.0, size.x - mal.x - 14.0)
	var y := clampf(_anker.y - mal.y * 0.3, 14.0, maxf(14.0, size.y - mal.y - 14.0))
	_lapp.position = Vector2(x, y)


func _draw() -> void:
	if strok.is_empty():
		return
	var r := _lapp.get_rect()
	if r.has_point(_anker):
		return
	var kant := r.position.x if _anker.x < r.get_center().x else r.end.x
	var topp := clampf(_anker.y - 34.0, r.position.y + 18.0, r.end.y - 70.0)
	var a := Vector2(kant, topp)
	var b := Vector2(kant, topp + 52.0)
	draw_colored_polygon(PackedVector2Array([_anker, a, b]), Color("efe5cb", 0.9))
	draw_line(_anker, a, Stil.BLEKK, 2.0, true)
	draw_line(_anker, b, Stil.BLEKK, 2.0, true)
	draw_circle(_anker, 7.0, Stil.BLEKK)
	draw_circle(_anker, 4.0, Color("e6bc5a"))


# Innholdet

func _bygg(s: Dictionary, sak: Dictionary) -> void:
	var topp := HBoxContainer.new()
	_innhold.add_child(topp)
	var navn := Stil.tekst(topp, s["navn"], 25, Stil.BLEKK, true)
	navn.size_flags_horizontal = SIZE_EXPAND_FILL
	var kryss := Button.new()
	kryss.text = "×"
	kryss.flat = true
	kryss.focus_mode = FOCUS_NONE
	kryss.tooltip_text = "Skjul opplysningene"
	kryss.add_theme_font_size_override("font_size", 24)
	for farge in ["font_color", "font_hover_color", "font_pressed_color"]:
		kryss.add_theme_color_override(farge, Stil.BLEKK if farge == "font_color" else Stil.ROD)
	kryss.pressed.connect(lukk)
	topp.add_child(kryss)
	Stil.tekst(_innhold, "Bydel %s" % modell.data["bydeler"][s["bydel"]]["navn"], 14, Stil.SVAK)

	var folk := int(s["folk"])
	var kapasitet := Befolkning.kapasitet(modell, s)
	_luft(6)
	_rad("Innbyggere", Bymodell.tusen(roundi(folk / 100.0) * 100))
	_rad("Plass til", Bymodell.tusen(kapasitet), "Så mange har husene i strøket plass til nå.", folk > kapasitet)
	if modell.periode < modell.siste_periode and modell.slutt == "":
		var fordelt := Befolkning.fordeling(modell, Befolkning.tilflytting_neste(modell))
		var mangler := Befolkning.mangler(modell, s, fordelt)
		_rad("Mangler neste periode", Bymodell.tusen(ceili(mangler / 100.0) * 100),
				"Ventet tilflytting: %s.\nPrivate bygger plass til %s.\nBor det over %d prosent av det det er plass til, vokser slummen fram." % [
				Bymodell.tusen(int(fordelt.get(s["id"], 0))), Bymodell.tusen(Befolkning.planlagt_plass(modell, s)),
				roundi(float(modell.regler_folk["slum_toleranse"]) * 100.0)], mangler > 0)
	_rad("Ledige tomter", str(Befolkning.antall(s, "lokke")))
	var slum := Befolkning.antall(s, "slum")
	_rad("Slumkvartaler", str(slum), "Slum må ryddes før det kan bygges noe nytt i kvartalet.", slum > 0)
	var leie := Bosetting.husleie(modell, s)
	_rad("Husleie", Bosetting.leieord(leie), _leietips(s, leie))

	var arbeid: Dictionary = modell.arbeidsreiser["bydeler"][s["bydel"]]
	var i_arbeid := int(arbeid["lokalt"]) + int(arbeid["pendlere"])
	var reisetips := Arbeidsreiser.forklaring(modell, s["bydel"])
	_rad("Jobber i egen bydel", _andel_tekst(int(arbeid["lokalt"]), i_arbeid), reisetips)
	_rad("Reiser til jobb i annen bydel", _andel_tekst(int(arbeid["pendlere"]), i_arbeid), reisetips)
	_overskrift("Livskvalitet her")
	for g in modell.regler_lk["grupper"]:
		var verdi := Livskvalitet.samlet(modell, s["forhold"], g)
		var andel := roundi(Samfunn.andel_i(modell, s, g["id"]) * 100.0)
		var for_ := _andel_for(s, g["id"])
		var pil := ""
		if for_ >= 0 and andel != for_:
			pil = " %+d" % (andel - for_)
		var bar := Minibar.new("%s %d %%%s" % [Samfunn.info(modell, g["id"])["kort"], andel, pil], verdi,
				Levende.farge_for(verdi), _gruppetips(s, g, verdi))
		bar.navnedel = 0.58
		_innhold.add_child(bar)
	_overskrift("Forholdene")
	for v in modell.regler_lk["variabler"]:
		var verdi: float = s["forhold"][v["id"]]
		_innhold.add_child(Minibar.new(v["navn"], verdi, Stil.ROD if verdi < 35.0 else Color("5c4a34"),
				Livskvalitet.forklaring(modell, s, v["id"])))
	_luft(6)
	if not sak.is_empty():
		_lenke("Sak: %s" % sak["tittel"], sak_valgt.emit.bind(sak["id"]))
	_lenke("Se samfunnsgruppene", samfunn_valgt.emit)


func _andel_tekst(antall: int, totalt: int) -> String:
	return "%s (%d %%)" % [Bymodell.tusen(antall), roundi(100.0 * antall / maxf(1.0, totalt))]


func _luft(hoyde: float) -> void:
	var c := Control.new()
	c.custom_minimum_size.y = hoyde
	_innhold.add_child(c)


func _rad(venstre: String, hoyre: String, tips := "", rod := false) -> void:
	var rad := HBoxContainer.new()
	_innhold.add_child(rad)
	var v := Stil.tekst(rad, venstre, 15, Stil.BLEKK)
	v.size_flags_horizontal = SIZE_EXPAND_FILL
	var h := Stil.tekst(rad, hoyre, 15, Stil.ROD if rod else Stil.BLEKK, rod)
	for e in [v, h]:
		if tips != "":
			e.tooltip_text = tips
			e.mouse_filter = MOUSE_FILTER_PASS


func _overskrift(tekst: String) -> void:
	_luft(5)
	var rad := HBoxContainer.new()
	_innhold.add_child(rad)
	var t := Stil.tekst(rad, tekst, 17, Stil.BLEKK, true)
	t.size_flags_horizontal = SIZE_EXPAND_FILL
	Stil.tekst(rad, "av 100", 13, Stil.SVAK)
	var strek := ColorRect.new()
	strek.color = Color(Stil.BLEKK, 0.4)
	strek.custom_minimum_size.y = 1
	_innhold.add_child(strek)


func _lenke(tekst: String, gjor: Callable) -> void:
	var k := Button.new()
	k.text = tekst
	k.flat = true
	k.focus_mode = FOCUS_NONE
	k.alignment = HORIZONTAL_ALIGNMENT_LEFT
	k.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	k.add_theme_font_size_override("font_size", 15)
	k.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	for farge in ["font_color", "font_hover_color", "font_pressed_color"]:
		k.add_theme_color_override(farge, Stil.ROD if farge != "font_hover_color" else Stil.BLEKK)
	for stil in ["normal", "hover", "pressed"]:
		k.add_theme_stylebox_override(stil, Stil.boks(Color.TRANSPARENT, Color.TRANSPARENT, 0, 2))
	k.pressed.connect(gjor)
	_innhold.add_child(k)


func _gruppetips(s: Dictionary, g: Dictionary, verdi: float) -> String:
	var tap := Livskvalitet.tap(modell, s["forhold"], g)
	var tekst := "%s i %s: %d av 100\n" % [g["navn"], s["navn"], roundi(verdi)]
	for v in modell.regler_lk["variabler"]:
		var id: String = v["id"]
		tekst += "\n%s %d, vekt %d prosent, trekker ned %d" % [v["navn"], roundi(s["forhold"][id]),
				roundi(float(g["vekter"][id]) * 100.0), roundi(tap[id])]
	tekst += "\n\nHvert tall deles på 100 og opphøyes i vekten sin.\nSå ganges alt sammen og med 100.\nDerfor drar ett lavt tall hele resultatet ned."
	tekst += "\n\nProsenten ved navnet er hvor stor del av strøket gruppen utgjør. Tallet etter er endringen de siste to årene."
	return tekst


## Gruppens andel av strøket for to år siden, i hele prosent. -1 når det ikke finnes.
func _andel_for(s: Dictionary, id: String) -> int:
	var for_: Dictionary = s.get("grupper_for", {})
	var sum := 0.0
	for v in for_.values():
		sum += float(v)
	if sum <= 0.0 or modell.periode == 0:
		return -1
	return roundi(float(for_.get(id, 0.0)) / sum * 100.0)


func _leietips(s: Dictionary, leie: float) -> String:
	var tekst := "Husleien i %s: %d av 100\n" % [s["navn"], roundi(leie * 100.0)]
	var deler := Bosetting.husleie_deler(modell, s)
	for navn in deler:
		tekst += "\n%s: %d" % [navn, roundi(float(deler[navn]) * 100.0)]
	tekst += "\n\nHvem som har råd (av 100):"
	for id in Samfunn.ider(modell):
		tekst += "\n%s: %d" % [Samfunn.info(modell, id)["kort"], roundi(float(modell.regler_bosetting["betalingsevne"][id]) * 100.0)]
	tekst += "\n\nNår husleien er høyere enn det en gruppe har råd til, flytter de ut over tid.\nParker, sporvei og god standard gjør strøket dyrere. Kommunale arbeiderboliger holder leien nede."
	return tekst
