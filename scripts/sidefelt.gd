class_name Sidefelt
extends PanelContainer
## Feltet til høyre: oversikt over byen eller ett strøk, og det spilleren kan
## gjøre der. Tallene har verktøytips som viser hvordan de er regnet ut.

signal strok_klikket(strok: Dictionary)
signal bygg_valgt(id: String)
signal rydd_valgt
signal tiltak_valgt(id: String)
signal ferdig

const C_PANEL := Color("2e241c")
const C_MESSING := Color("9a7a44")
const C_PAPIR := Color("eadfc2")
const C_BLEKK := Color("2b2118")
const C_SVAK := Color("6b5a45")
const C_ROD := Color("93301c")

var modell: Bymodell
var _ark: VBoxContainer
var _rulle: ScrollContainer
var _handlinger: GridContainer
var _bygg := {}
var _tiltak := {}
var _rydd: Button
var _melding: Label
var _ferdig: Button
var _forrige := ""


func sett_opp(bymodell: Bymodell) -> void:
	modell = bymodell
	var ramme := StyleBoxFlat.new()
	ramme.bg_color = C_PANEL
	ramme.border_color = C_MESSING
	ramme.border_width_left = 3
	ramme.set_content_margin_all(12)
	add_theme_stylebox_override("panel", ramme)
	var kolonne := VBoxContainer.new()
	kolonne.add_theme_constant_override("separation", 8)
	add_child(kolonne)

	var papirflate := PanelContainer.new()
	var papir := StyleBoxFlat.new()
	papir.bg_color = C_PAPIR
	papir.content_margin_left = 14
	papir.content_margin_right = 14
	papir.content_margin_top = 8
	papir.content_margin_bottom = 8
	papirflate.add_theme_stylebox_override("panel", papir)
	papirflate.size_flags_vertical = SIZE_EXPAND_FILL
	kolonne.add_child(papirflate)
	_rulle = ScrollContainer.new()
	_rulle.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	papirflate.add_child(_rulle)
	_ark = VBoxContainer.new()
	_ark.size_flags_horizontal = SIZE_EXPAND_FILL
	_ark.add_theme_constant_override("separation", 0)
	_rulle.add_child(_ark)

	_handlinger = GridContainer.new()
	_handlinger.columns = 2
	_handlinger.add_theme_constant_override("h_separation", 6)
	_handlinger.add_theme_constant_override("v_separation", 5)
	kolonne.add_child(_handlinger)
	for valg in modell.oppsett["bygg"]:
		_bygg[valg["id"]] = _knapp(_handlinger, bygg_valgt.emit.bind(valg["id"]))
	_rydd = _knapp(_handlinger, rydd_valgt.emit)
	for valg in modell.oppsett["tiltak"]:
		_tiltak[valg["id"]] = _knapp(_handlinger, tiltak_valgt.emit.bind(valg["id"]))

	_melding = Label.new()
	_melding.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_melding.add_theme_font_size_override("font_size", 17)
	kolonne.add_child(_melding)
	_ferdig = _knapp(kolonne, ferdig.emit)
	_ferdig.text = "Ferdig"


func _knapp(forelder: Control, gjor: Callable) -> Button:
	var k := Button.new()
	k.focus_mode = FOCUS_NONE
	k.size_flags_horizontal = SIZE_EXPAND_FILL
	k.add_theme_font_size_override("font_size", 16)
	k.pressed.connect(gjor)
	forelder.add_child(k)
	return k


func vis(s: Dictionary, modus: String, melding: String) -> void:
	for barn in _ark.get_children():
		_ark.remove_child(barn)
		barn.queue_free()
	if s.is_empty():
		_vis_byen()
	else:
		_vis_strok(s)
	var id: String = s.get("id", "")
	if id != _forrige:
		_rulle.scroll_vertical = 0
		_forrige = id
	_vis_handlinger(s, modus)
	_melding.text = melding
	_melding.visible = melding != ""
	_ferdig.visible = modus != ""


# Tekst og rader

func _etikett(tekst: String, storrelse: int, farge: Color, tips: String) -> Label:
	var e := Label.new()
	e.text = tekst
	e.add_theme_font_size_override("font_size", storrelse)
	e.add_theme_color_override("font_color", farge)
	if tips != "":
		e.tooltip_text = tips
		e.mouse_filter = MOUSE_FILTER_PASS
	return e


func _tekst(tekst: String, storrelse := 17, farge := C_BLEKK, tips := "") -> void:
	var e := _etikett(tekst, storrelse, farge, tips)
	e.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ark.add_child(e)


func _rad(venstre: String, hoyre: String, tips := "", farge := C_BLEKK) -> void:
	var rad := HBoxContainer.new()
	var v := _etikett(venstre, 17, C_BLEKK, tips)
	v.size_flags_horizontal = SIZE_EXPAND_FILL
	v.clip_text = true
	rad.add_child(v)
	rad.add_child(_etikett(hoyre, 17, farge, tips))
	_ark.add_child(rad)


func _skille(overskrift: String, hoyre := "") -> void:
	var luft := Control.new()
	luft.custom_minimum_size.y = 6
	_ark.add_child(luft)
	var rad := HBoxContainer.new()
	var v := _etikett(overskrift, 20, C_BLEKK, "")
	v.size_flags_horizontal = SIZE_EXPAND_FILL
	rad.add_child(v)
	if hoyre != "":
		rad.add_child(_etikett(hoyre, 15, C_SVAK, ""))
	_ark.add_child(rad)
	var strek := ColorRect.new()
	strek.color = Color(C_BLEKK, 0.45)
	strek.custom_minimum_size.y = 1
	_ark.add_child(strek)


# Hele byen

func _vis_byen() -> void:
	var neste := Befolkning.tilflytting_neste(modell)
	var fordelt := Befolkning.fordeling(modell, neste)
	var privat := 0
	for s in modell.strok:
		if Befolkning.er_tilflytterstrok(modell, s):
			privat += Befolkning.planlagt_plass(modell, s)
	_tekst("Byen", 26)
	_rad("Innbyggere", Bymodell.tusen(Befolkning.folk_totalt(modell)))
	if neste > 0:
		_rad("Tilflyttere neste periode", Bymodell.tusen(neste), "Folk kommer uansett. Du bestemmer hva de møter.")
		_rad("Private bygger plass til", Bymodell.tusen(privat), "Byggetomtene på kartet står ferdige neste periode.")
	_rad("Slumkvartaler", str(Befolkning.slumkvartaler(modell)), "", C_ROD if Befolkning.slumkvartaler(modell) > 0 else C_BLEKK)
	_rad("Har arbeid", "%d av 100" % mini(100, roundi(Befolkning.sysselsetting(modell) * 100.0)), "Gjelder arbeidssøkerne i hele byen. Fabrikker gir flere arbeidsplasser.")

	_skille("Tilflytterstrøkene")
	var tips := "Mangler: så mange blir det ikke plass til etter neste periode.\nBor det over %d prosent av det det er plass til, vokser slummen fram." % roundi(float(modell.regler_folk["slum_toleranse"]) * 100.0)
	_kolonner(null, ["Folk", "Mangler", "Slum"], C_SVAK, tips)
	for s in modell.strok:
		if not Befolkning.er_tilflytterstrok(modell, s):
			continue
		var k := Button.new()
		k.text = s["navn"]
		k.flat = true
		k.focus_mode = FOCUS_NONE
		k.alignment = HORIZONTAL_ALIGNMENT_LEFT
		k.add_theme_font_size_override("font_size", 17)
		for navn in ["font_color", "font_pressed_color"]:
			k.add_theme_color_override(navn, C_BLEKK)
		k.add_theme_color_override("font_hover_color", C_ROD)
		for tilstand in ["normal", "hover", "pressed"]:
			k.add_theme_stylebox_override(tilstand, StyleBoxEmpty.new())
		k.pressed.connect(strok_klikket.emit.bind(s))
		var mangler := Befolkning.mangler(modell, s, fordelt)
		var slum := Befolkning.antall(s, "slum")
		_kolonner(k, [Bymodell.tusen(roundi(int(s["folk"]) / 100.0) * 100),
				Bymodell.tusen(ceili(mangler / 100.0) * 100) if mangler > 0 else "0", str(slum)],
				C_BLEKK, tips, [false, mangler > 0, slum > 0])


func _kolonner(forst: Control, verdier: Array, farge: Color, tips: String, rode: Array = []) -> void:
	var rad := HBoxContainer.new()
	if forst == null:
		forst = _etikett("", 15, farge, "")
	forst.size_flags_horizontal = SIZE_EXPAND_FILL
	rad.add_child(forst)
	var bredder := [72, 80, 46]
	for i in verdier.size():
		var rod: bool = i < rode.size() and rode[i]
		var e := _etikett(verdier[i], 15 if farge == C_SVAK else 17, C_ROD if rod else farge, tips)
		e.custom_minimum_size.x = bredder[i]
		e.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		rad.add_child(e)
	_ark.add_child(rad)


# Ett strøk

func _vis_strok(s: Dictionary) -> void:
	var tilflytter := Befolkning.er_tilflytterstrok(modell, s)
	var bydel: String = modell.data["bydeler"][s["bydel"]]["navn"]
	_tekst(s["navn"], 26)
	_tekst("Bydel %s%s" % [bydel, ", hit kommer tilflyttere" if tilflytter else ""], 15, C_SVAK)
	var folk := int(s["folk"])
	var kapasitet := Befolkning.kapasitet(modell, s)
	_rad("Folk", Bymodell.tusen(roundi(folk / 100.0) * 100))
	_rad("Plass til", Bymodell.tusen(kapasitet), "Så mange har husene i strøket plass til nå.", C_ROD if folk > kapasitet else C_BLEKK)
	if tilflytter and modell.periode < modell.siste_periode:
		var fordelt := Befolkning.fordeling(modell, Befolkning.tilflytting_neste(modell))
		var mangler := Befolkning.mangler(modell, s, fordelt)
		_rad("Mangler neste periode", Bymodell.tusen(ceili(mangler / 100.0) * 100),
				"Ventet tilflytting: %s.\nPrivate bygger plass til %s.\nBor det over %d prosent av det det er plass til, vokser slummen fram." % [
				Bymodell.tusen(int(fordelt.get(s["id"], 0))), Bymodell.tusen(Befolkning.planlagt_plass(modell, s)),
				roundi(float(modell.regler_folk["slum_toleranse"]) * 100.0)], C_ROD if mangler > 0 else C_BLEKK)
	var slum := Befolkning.antall(s, "slum")
	_rad("Ledige tomter", str(Befolkning.antall(s, "lokke")))
	_rad("Slumkvartaler", str(slum), "Slum må ryddes før det kan bygges noe nytt i kvartalet.", C_ROD if slum > 0 else C_BLEKK)

	_skille("Livskvalitet", "av 100")
	for g in modell.regler_lk["grupper"]:
		var verdi := Livskvalitet.samlet(modell, s["forhold"], g)
		var st: Dictionary = s["stemning"][g["id"]]
		var urolig: bool = st["lojalitet"] < 45.0
		var tall := "%d" % roundi(verdi)
		if urolig:
			tall = "%s, %s" % [Livskvalitet.stemningsord(st["lojalitet"]), tall]
		_rad(g["navn"], tall, _gruppetips(s, g, verdi, st), C_ROD if urolig else C_BLEKK)
	_skille("Forholdene", "av 100")
	for v in modell.regler_lk["variabler"]:
		_rad(v["navn"], "%d" % roundi(s["forhold"][v["id"]]), Livskvalitet.forklaring(modell, s, v["id"]))


func _gruppetips(s: Dictionary, g: Dictionary, verdi: float, st: Dictionary) -> String:
	var tap := Livskvalitet.tap(modell, s["forhold"], g)
	var tekst := "%s i %s: %d av 100\n" % [g["navn"], s["navn"], roundi(verdi)]
	for v in modell.regler_lk["variabler"]:
		var id: String = v["id"]
		tekst += "\n%s %d, vekt %d prosent, trekker ned %d" % [v["navn"], roundi(s["forhold"][id]),
				roundi(float(g["vekter"][id]) * 100.0), roundi(tap[id])]
	tekst += "\n\nHvert tall deles på 100 og opphøyes i vekten sin.\nSå ganges alt sammen og med 100.\nDerfor drar ett lavt tall hele resultatet ned."
	tekst += "\n\nDe er vant til %d. Stemningen er: %s." % [roundi(st["forventning"]), Livskvalitet.stemningsord(st["lojalitet"])]
	return tekst


# Handlingene

func _vis_handlinger(s: Dictionary, modus: String) -> void:
	_handlinger.visible = not s.is_empty()
	if s.is_empty():
		return
	var ledige := Befolkning.antall(s, "lokke")
	for id in _bygg:
		var valg := modell.byggvalg(id)
		var grunn := ""
		if ledige == 0:
			grunn = "Det er ingen ledige tomter i strøket."
		_sett_knapp(_bygg[id], valg["navn"], int(valg["pris"]), valg["om"], grunn, modus == id)
	var rydding: Dictionary = modell.oppsett["rydding"]
	_sett_knapp(_rydd, rydding["navn"], modell.ryddepris(), rydding["om"],
			"Det er ingen slum i strøket." if Befolkning.antall(s, "slum") == 0 else "", modus == "rydd")
	for id in _tiltak:
		var valg := modell.tiltaksvalg(id)
		var gjort: bool = s["tiltak"].has(id)
		_sett_knapp(_tiltak[id], valg["navn"], int(valg["pris"]), valg["om"],
				"Dette er allerede gjort i strøket." if gjort else "", false)
		if gjort:
			_tiltak[id].text = "%s, utført" % valg["navn"]


func _sett_knapp(k: Button, navn: String, pris: int, om: String, grunn: String, valgt: bool) -> void:
	k.text = "%s %d kr" % [navn, pris]
	if grunn == "" and modell.kroner < pris:
		grunn = "Du mangler %d kr." % (pris - modell.kroner)
	k.disabled = grunn != ""
	k.tooltip_text = om if grunn == "" else om + "\n\n" + grunn
	k.modulate = Color(1.45, 1.3, 0.95) if valgt else Color.WHITE
