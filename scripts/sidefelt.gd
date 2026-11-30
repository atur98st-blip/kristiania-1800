class_name Sidefelt
extends PanelContainer
## Feltet til høyre. Uten valgt strøk viser det byen. Med valgt strøk viser det
## alt som kan bygges og gjøres der, som ruter med bilde, navn og pris.
## Opplysningene om strøket står i lappen på kartet.

signal strok_klikket(strok: Dictionary)
signal bygg_valgt(id: String)
signal rydd_valgt
signal tiltak_valgt(id: String)
signal ferdig
signal sak_valgt(id: String)
signal samfunn_valgt
## Spilleren har trykket på noe som krever en innovasjon.
signal laast_valgt(innovasjon: String)

const C_PANEL := Color("2e241c")
const C_MESSING := Color("9a7a44")
const C_PAPIR := Color("eadfc2")
const C_BLEKK := Color("2b2118")
const C_SVAK := Color("6b5a45")
const C_ROD := Color("93301c")
## Bildene på tiltaksrutene er bildene til innovasjonene som låser dem opp.
const TILTAKSBILDE := {"vann": "vann_avlop", "sporvei": "hestesporvei", "lokale": "motelokaler"}

var modell: Bymodell
var _oversikt := PanelContainer.new()
var _ark: VBoxContainer
var _bygging := VBoxContainer.new()
var _tittel: Label
var _undertittel: Label
var _ruter := {}
var _melding: Label
var _ferdig: Button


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

	var papir := StyleBoxFlat.new()
	papir.bg_color = C_PAPIR
	papir.set_content_margin_all(14)
	_oversikt.add_theme_stylebox_override("panel", papir)
	_oversikt.size_flags_vertical = SIZE_EXPAND_FILL
	kolonne.add_child(_oversikt)
	var rulle := ScrollContainer.new()
	rulle.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_oversikt.add_child(rulle)
	_ark = VBoxContainer.new()
	_ark.size_flags_horizontal = SIZE_EXPAND_FILL
	rulle.add_child(_ark)

	_bygging.size_flags_vertical = SIZE_EXPAND_FILL
	_bygging.add_theme_constant_override("separation", 6)
	kolonne.add_child(_bygging)
	_tittel = Stil.tekst(_bygging, "", 27, C_PAPIR, true)
	_undertittel = Stil.tekst(_bygging, "", 15, Color("b3a48a"))
	_gruppe("Invester i strøket")
	var bygg := _rutenett()
	for valg in modell.oppsett["bygg"]:
		_ny_rute(bygg, valg["id"], Forhandsvisning.lag(self, valg["id"]), valg["navn"], _trykk.bind(valg, bygg_valgt))
	_gruppe("Tiltak i strøket")
	var tiltak := _rutenett()
	_ny_rute(tiltak, "rydd", Forhandsvisning.lag(self, "slum"), modell.oppsett["rydding"]["navn"], rydd_valgt.emit)
	for valg in modell.oppsett["tiltak"]:
		_ny_rute(tiltak, valg["id"], Stil.innovasjonsbilde(TILTAKSBILDE.get(valg["id"], "")), valg["navn"], _trykk.bind(valg, tiltak_valgt))

	_melding = Label.new()
	_melding.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_melding.add_theme_font_size_override("font_size", 17)
	kolonne.add_child(_melding)
	_ferdig = Button.new()
	_ferdig.text = "Ferdig"
	_ferdig.focus_mode = FOCUS_NONE
	_ferdig.pressed.connect(ferdig.emit)
	kolonne.add_child(_ferdig)


func _gruppe(tekst: String) -> void:
	var t := Stil.tekst(_bygging, tekst.to_upper(), 14, Color("e6bc5a"), true)
	t.custom_minimum_size.y = 22
	t.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM


func _rutenett() -> GridContainer:
	var g := GridContainer.new()
	g.columns = 2
	g.size_flags_vertical = SIZE_EXPAND_FILL
	g.add_theme_constant_override("h_separation", 7)
	g.add_theme_constant_override("v_separation", 7)
	_bygging.add_child(g)
	return g


func _ny_rute(forelder: Control, id: String, bilde: Texture2D, navn: String, gjor: Callable) -> void:
	var r := Byggerute.new()
	forelder.add_child(r)
	r.sett_opp(bilde, navn)
	r.pressed.connect(gjor)
	_ruter[id] = r


func _trykk(valg: Dictionary, signalet: Signal) -> void:
	if modell.er_laast_opp(valg):
		signalet.emit(valg["id"])
	else:
		laast_valgt.emit(valg["krever"])


func vis(s: Dictionary, modus: String, melding: String, _sak: Dictionary = {}) -> void:
	_oversikt.visible = s.is_empty()
	_bygging.visible = not s.is_empty()
	if s.is_empty():
		for barn in _ark.get_children():
			_ark.remove_child(barn)
			barn.queue_free()
		_vis_byen()
	else:
		_tittel.text = s["navn"]
		_undertittel.text = "Bydelen er %d %% utbygd. Du har %s kr." % [roundi(modell.bydel_utbygd(s["bydel"]) * 100.0), Bymodell.tusen(modell.kroner)]
		_vis_ruter(s, modus)
	_melding.text = melding
	_melding.visible = melding != ""
	_ferdig.visible = modus != ""


# Byen

func _etikett(tekst: String, storrelse: int, farge: Color, tips: String) -> Label:
	var e := Label.new()
	e.text = tekst
	e.add_theme_font_size_override("font_size", storrelse)
	e.add_theme_color_override("font_color", farge)
	if tips != "":
		e.tooltip_text = tips
		e.mouse_filter = MOUSE_FILTER_PASS
	return e


func _rad(venstre: String, hoyre: String, tips := "", farge := C_BLEKK) -> void:
	var rad := HBoxContainer.new()
	var v := _etikett(venstre, 16, C_BLEKK, tips)
	v.size_flags_horizontal = SIZE_EXPAND_FILL
	v.clip_text = true
	rad.add_child(v)
	rad.add_child(_etikett(hoyre, 16, farge, tips))
	_ark.add_child(rad)


func _skille(overskrift: String) -> void:
	var luft := Control.new()
	luft.custom_minimum_size.y = 8
	_ark.add_child(luft)
	_ark.add_child(_etikett(overskrift, 20, C_BLEKK, ""))
	var strek := ColorRect.new()
	strek.color = Color(C_BLEKK, 0.45)
	strek.custom_minimum_size.y = 1
	_ark.add_child(strek)


func _vis_byen() -> void:
	var neste := Befolkning.tilflytting_neste(modell)
	var fordelt := Befolkning.fordeling(modell, neste)
	var privat := 0
	for s in modell.strok:
		privat += Befolkning.planlagt_plass(modell, s)
	_ark.add_child(_etikett("Byen", 26, C_BLEKK, ""))
	_rad("Innbyggere", Bymodell.tusen(Befolkning.folk_totalt(modell)))
	if neste > 0:
		_rad("Tilflyttere neste periode", Bymodell.tusen(neste), "Folk kommer uansett. Du bestemmer hva de møter.")
		_rad("Private bygger plass til", Bymodell.tusen(privat), "Byggetomtene på kartet står ferdige neste periode.")
	_rad("Slumkvartaler", str(Befolkning.slumkvartaler(modell)), "", C_ROD if Befolkning.slumkvartaler(modell) > 0 else C_BLEKK)
	_rad("Har arbeid", "%d av 100" % mini(100, roundi(Befolkning.sysselsetting(modell) * 100.0)), "Gjelder arbeidssøkerne i hele byen. Fabrikker gir flere arbeidsplasser.")

	_skille("Strøkene")
	var tips := "Mangler: så mange blir det ikke plass til etter neste periode.\nBor det over %d prosent av det det er plass til, vokser slummen fram.\nKlikk på et strøk for å bygge der." % roundi(float(modell.regler_folk["slum_toleranse"]) * 100.0)
	_kolonner(null, ["Folk", "Mangler", "Slum"], C_SVAK, tips)
	for s in modell.strok:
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


# Rutene

func _vis_ruter(s: Dictionary, modus: String) -> void:
	var ledige := Befolkning.antall(s, "lokke")
	for valg in modell.oppsett["bygg"]:
		var priset: Dictionary = valg.duplicate()
		priset["pris"] = modell.byggepris(s, valg["id"])
		priset["om"] += "\nSpillet velger en ledig tomt i strøket."
		if Befolkning.plass(modell, valg["id"]) > 0:
			priset["om"] += "\nBygde og reserverte tomter teller med i bydelens boligpris."
		if priset["pris"] > valg["pris"]:
			priset["om"] += "\nGrunnpris %d kr. Tillegg for utbygd bydel %d kr." % [valg["pris"], priset["pris"] - valg["pris"]]
		_sett(priset, false, "Det er ingen ledige tomter i strøket." if ledige == 0 else "", false, "bygg:" + str(valg["id"]))
	var rydding: Dictionary = modell.oppsett["rydding"].duplicate()
	rydding["id"] = "rydd"
	_sett(rydding, modus == "rydd", "Det er ingen slum i strøket." if Befolkning.antall(s, "slum") == 0 else "", false)
	for valg in modell.oppsett["tiltak"]:
		_sett(valg, false, "", s["tiltak"].has(valg["id"]), "tiltak:" + str(valg["id"]))


func _sett(valg: Dictionary, valgt: bool, grunn: String, gjort: bool, nokkel := "") -> void:
	var r: Byggerute = _ruter[valg["id"]]
	var pris := int(valg["pris"])
	var politikk := Politikk.forklaring(modell, nokkel) if nokkel != "" else ""
	if politikk != "":
		valg = valg.duplicate()
		valg["om"] = str(valg["om"]) + "\n\n" + politikk
	var merke := Politikk.merkelapp(modell, nokkel) if nokkel != "" else ""
	var pristekst := "%d kr" % pris + (", " + merke if merke != "" else "")
	if gjort:
		r.oppdater("Utført", "gjort", valg["om"] + "\n\nDette er allerede gjort i strøket.")
	elif not modell.er_laast_opp(valg):
		var krav := Innovasjon.navn(modell, valg["krever"])
		r.oppdater("Krever %s" % krav.to_lower(), "laast", "%s\n\nKrever innovasjonen %s. Klikk for å åpne den." % [valg["om"], krav])
	elif grunn != "":
		r.oppdater(pristekst, "av", valg["om"] + "\n\n" + grunn)
	elif modell.kroner < pris:
		r.oppdater(pristekst, "av", "%s\n\nDu mangler %d kr." % [valg["om"], pris - modell.kroner], true)
	else:
		r.oppdater(pristekst, "valgt" if valgt else "klar", valg["om"])
