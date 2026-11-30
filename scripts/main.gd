extends Control
## Setter sammen skjermen: topplinje, kart, sidefelt, notisen etter hvert
## periodeskifte og vinduene, og sender spillerens valg videre til bymodellen.

const TOPP := 68.0
const SIDE := 400.0
const VENSTRE := 74.0
const KARTKNAPPER := 51.0

var modell := Bymodell.new()
var kart := Kartvisning.new()
var side := Sidefelt.new()
var samfunn := Samfunnsvindu.new()
var innovasjoner := Innovasjonsvindu.new()
var slutten := Sluttvindu.new()
var hendelser := Hendelsesregister.new()
var saksmappe := Saksmappe.new()
var boble := Strokboble.new()

var _aar: Label
var _penger: Label
var _kapital: Label
## Det store årstallet som vises et øyeblikk når en periode er over.
var _aarsmerke: Label
var _aarsmerke_tween: Tween
var _uro := Faremaaler.new()
var _tillit := Faremaaler.new()
var _kartknapper: Dictionary = {}
var _menyknapper: Dictionary = {}
var _neste: Button
var _notis: PanelContainer
var _notisinnhold: VBoxContainer
var _notissaker: Button
var _maling: Label
var _melding := ""


func _ready() -> void:
	if not modell.last():
		return
	hendelser.last()
	hendelser.oppdater(modell)
	_bygg_grensesnitt()
	kart.strok_valgt.connect(_velg_strok)
	kart.tomt_valgt.connect(_tomt_klikket)
	kart.sak_valgt.connect(_aapne_sak)
	kart.avbrutt.connect(_slutt_modus)
	side.strok_klikket.connect(_gaa_til)
	side.bygg_valgt.connect(_invester)
	side.rydd_valgt.connect(_velg_rydding)
	side.tiltak_valgt.connect(_velg_tiltak)
	side.ferdig.connect(_slutt_modus)
	side.sak_valgt.connect(_aapne_sak)
	side.samfunn_valgt.connect(_vis_samfunn)
	boble.sak_valgt.connect(_aapne_sak)
	boble.samfunn_valgt.connect(_vis_samfunn)
	for vindu in [samfunn, innovasjoner, saksmappe, slutten]:
		vindu.visibility_changed.connect(_oppdater_meny)
	saksmappe.utfort.connect(func():
		_oppdater()
		kart.bykart.oppdater())
	side.laast_valgt.connect(_vis_innovasjoner)
	innovasjoner.lukk.connect(innovasjoner.hide)
	innovasjoner.tatt_i_bruk.connect(func():
		_oppdater()
		kart.bykart.oppdater())
	samfunn.lukk.connect(samfunn.hide)
	samfunn.register = hendelser
	samfunn.aapne_sak.connect(func(id):
		samfunn.hide()
		_aapne_sak(id))
	samfunn.aapne_innovasjon.connect(_vis_innovasjoner)
	samfunn.gaa_til.connect(func(s):
		samfunn.hide()
		_gaa_til(s))
	slutten.se_byen.connect(slutten.hide)
	slutten.paa_nytt.connect(func(): get_tree().reload_current_scene())
	await get_tree().process_frame
	kart.vis_hele()
	_velg_strok({})
	if OS.get_cmdline_user_args().is_empty():
		_vis_innforing()
	_kommandolinje()


func _bygg_grensesnitt() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	theme = _lag_tema()

	var bunn := ColorRect.new()
	bunn.color = Stil.BUNN
	bunn.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(bunn)

	kart.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	kart.offset_top = TOPP
	kart.offset_right = -SIDE
	kart.offset_left = VENSTRE
	kart.offset_bottom = -KARTKNAPPER
	kart.start(modell)
	add_child(kart)
	kart.add_child(boble)
	boble.sett_opp(kart)

	var linje := ColorRect.new()
	linje.color = Stil.BUNN
	linje.set_anchors_and_offsets_preset(PRESET_TOP_WIDE)
	linje.offset_bottom = TOPP
	add_child(linje)
	var topp := HBoxContainer.new()
	topp.set_anchors_and_offsets_preset(PRESET_TOP_WIDE)
	topp.offset_left = 18
	topp.offset_right = -18
	topp.offset_top = 9
	topp.offset_bottom = TOPP - 9
	topp.add_theme_constant_override("separation", 14)
	add_child(topp)
	_aar = Stil.tekst(topp, "", 27, Stil.PAPIR, true)
	_penger = Stil.tekst(topp, "", 27, Color("e8c96e"))
	_penger.mouse_filter = MOUSE_FILTER_STOP
	_penger.custom_minimum_size.x = 110
	_kapital = Stil.tekst(topp, "", 20, Color("c9b89a"))
	_kapital.mouse_filter = MOUSE_FILTER_STOP
	_kapital.size_flags_vertical = SIZE_SHRINK_CENTER
	var luft := Control.new()
	luft.size_flags_horizontal = SIZE_EXPAND_FILL
	topp.add_child(luft)
	for m in [[_uro, "uro"], [_tillit, "tillit"]]:
		var maaler: Faremaaler = m[0]
		maaler.modell = modell
		maaler.slag = m[1]
		maaler.size_flags_vertical = SIZE_SHRINK_CENTER
		maaler.trykket.connect(_vis_samfunn)
		topp.add_child(maaler)
	_neste = _knapp(topp, "Neste periode", _neste_periode)

	side.sett_opp(modell)
	side.set_anchors_and_offsets_preset(PRESET_RIGHT_WIDE)
	side.offset_left = -SIDE
	side.offset_top = TOPP
	add_child(side)

	_bygg_meny()
	_bygg_kartknapper()
	_bygg_notis()
	_maling = Stil.tekst(self, "", 16)
	_maling.position = Vector2(VENSTRE + 14, TOPP + 8)
	_maling.visible = false
	samfunn.sett_opp(modell)
	samfunn.hide()
	add_child(samfunn)
	innovasjoner.sett_opp(modell)
	innovasjoner.hide()
	add_child(innovasjoner)
	saksmappe.sett_opp(modell, hendelser)
	add_child(saksmappe)
	slutten.sett_opp(modell)
	slutten.hide()
	add_child(slutten)
	_aarsmerke = Stil.tekst(self, "", 120, Stil.PAPIR, true)
	_aarsmerke.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_aarsmerke.offset_left = VENSTRE
	_aarsmerke.offset_right = -SIDE
	_aarsmerke.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_aarsmerke.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_aarsmerke.add_theme_color_override("font_outline_color", Stil.BUNN)
	_aarsmerke.add_theme_constant_override("outline_size", 18)
	_aarsmerke.mouse_filter = MOUSE_FILTER_IGNORE
	_aarsmerke.modulate.a = 0.0


func _bygg_meny() -> void:
	var bunn := ColorRect.new()
	bunn.color = Stil.TRE
	bunn.set_anchors_and_offsets_preset(PRESET_LEFT_WIDE)
	bunn.offset_top = TOPP
	bunn.offset_right = VENSTRE
	add_child(bunn)
	var meny := Control.new()
	meny.position = Vector2(14, TOPP + 12)
	meny.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(meny)
	var valg := [
		["by", "Byoversikt (Esc)", _til_byen],
		["saker", "Saker (H)", _aapne_mappe.bind("saker")],
		["samfunn", "Samfunn (S)", _vis_samfunn],
		["tiltak", "Innovasjoner (I)", _vis_innovasjoner.bind("")],
		["vedtak", "Vedtak", _aapne_mappe.bind("vedtak")],
		["kilder", "Kilder", _aapne_mappe.bind("kilder")],
	]
	for i in valg.size():
		var element: Array = valg[i]
		var knapp := Ikonmenyknapp.new()
		knapp.caption = element[1]
		knapp.symbol = load("res://art/meny/%s.svg" % element[0])
		knapp.position = Vector2(0, i * 55)
		knapp.pressed.connect(element[2])
		meny.add_child(knapp)
		_menyknapper[element[0]] = knapp


func _oppdater_meny() -> void:
	var aktiv := "by"
	if samfunn.visible:
		aktiv = "samfunn"
	elif innovasjoner.visible:
		aktiv = "tiltak"
	elif saksmappe.visible:
		aktiv = saksmappe.kategori()
	for id in _menyknapper:
		_menyknapper[id].set_pressed_no_signal(id == aktiv)


func _bygg_kartknapper() -> void:
	var stripe := PanelContainer.new()
	stripe.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
	stripe.offset_left = VENSTRE
	stripe.offset_right = -SIDE
	stripe.offset_top = -KARTKNAPPER
	stripe.add_theme_stylebox_override("panel", Stil.boks(Stil.TRE, Stil.MESSING, 1, 5))
	add_child(stripe)
	var rulle := ScrollContainer.new()
	rulle.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rulle.follow_focus = true
	stripe.add_child(rulle)
	var knapper := HBoxContainer.new()
	knapper.add_theme_constant_override("separation", 5)
	rulle.add_child(knapper)
	var tittel := Stil.tekst(knapper, "Kartlag", 15, Stil.PAPIR)
	tittel.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var gruppe := ButtonGroup.new()
	var lag: Array[String] = ["", "leie"]
	lag.append_array(Samfunn.ider(modell))
	for id in lag:
		var navn: String = "Vanlig" if id == "" else ("Husleie" if id == "leie" else Samfunn.info(modell, id)["kort"])
		var knapp := _knapp(knapper, navn, _sett_kartlag.bind(id))
		knapp.toggle_mode = true
		knapp.button_group = gruppe
		knapp.focus_mode = FOCUS_ALL
		knapp.mouse_default_cursor_shape = CURSOR_POINTING_HAND
		knapp.add_theme_font_size_override("font_size", 15)
		knapp.add_theme_stylebox_override("normal", Stil.boks(Stil.TRE, Color(Stil.MESSING, 0.4), 1, 5))
		knapp.add_theme_stylebox_override("pressed", Stil.boks(Color("4d3929"), Stil.MESSING, 2, 5))
		knapp.add_theme_stylebox_override("focus", Stil.boks(Color.TRANSPARENT, Stil.PAPIR, 2, 4))
		knapp.tooltip_text = "Vis vanlig kart" if id == "" else ("Vis husleien i strøkene" if id == "leie" else "Vis livskvalitet for %s, og hvor stor del av strøket de er" % navn.to_lower())
		_kartknapper[id] = knapp
	_sett_kartlag("")


func _sett_kartlag(id: String) -> void:
	if not _kartknapper.has(id):
		return
	kart.levende.kartgruppe = id
	for lag in _kartknapper:
		_kartknapper[lag].set_pressed_no_signal(lag == id)
	kart.levende.queue_redraw()


func _aapne_mappe(visning: String) -> void:
	_slutt_modus()
	_notis.hide()
	samfunn.hide()
	innovasjoner.hide()
	saksmappe.aapne(visning)
	_oppdater_meny()


func _aapne_sak(id: String) -> void:
	_aapne_mappe("saker")
	saksmappe.aapne("sak", id)


func _bygg_notis() -> void:
	_notis = PanelContainer.new()
	var papir := Stil.boks(Stil.PAPIR, Stil.BLEKK, 2, 18)
	papir.shadow_color = Color(0, 0, 0, 0.35)
	papir.shadow_size = 8
	_notis.add_theme_stylebox_override("panel", papir)
	_notis.position = Vector2(VENSTRE + 18, TOPP + 18)
	_notis.visible = false
	add_child(_notis)
	var alt := VBoxContainer.new()
	alt.add_theme_constant_override("separation", 10)
	_notis.add_child(alt)
	_notisinnhold = VBoxContainer.new()
	_notisinnhold.custom_minimum_size.x = 540
	_notisinnhold.add_theme_constant_override("separation", 3)
	alt.add_child(_notisinnhold)
	var knapper := HBoxContainer.new()
	knapper.alignment = BoxContainer.ALIGNMENT_END
	knapper.add_theme_constant_override("separation", 10)
	alt.add_child(knapper)
	_notissaker = _knapp(knapper, "Saker", _aapne_mappe.bind("saker"))
	_knapp(knapper, "Se gruppene", _vis_samfunn)
	_knapp(knapper, "Lukk", func(): _notis.visible = false)


func _tom_notis() -> void:
	for barn in _notisinnhold.get_children():
		_notisinnhold.remove_child(barn)
		barn.queue_free()


## Brevet eleven får før første periode.
func _vis_innforing() -> void:
	_tom_notis()
	Stil.tekst(_notisinnhold, "Kristiania, 1887", 25, Stil.BLEKK, true)
	_brodtekst("Bystyret har gitt deg ansvaret for en by som vokser raskere enn den rekker å bygge. %s nye innbyggere kommer de neste to årene." % Bymodell.tusen(Befolkning.tilflytting_neste(modell)))
	_brodtekst("Klikk på et strøk på kartet for å bygge boliger, fabrikker eller parker der. Innovasjoner, saker og samfunnsgruppene finner du i menyen til venstre.")
	_brodtekst("Når du er ferdig, trykker du Neste periode øverst til høyre. Da går det to år, og kommunekassa får ny inntekt.")
	_brodtekst("Følg med på uro og tillit øverst. Blir uroen for høy eller tilliten for lav, må du gå. Holder du ut til 1911, har du klart det.")
	_notissaker.visible = not hendelser.ventende.is_empty()
	_notissaker.text = "Saker til behandling (%d)" % hendelser.ventende.size()
	_notis.visible = true
	await get_tree().process_frame
	_notis.reset_size()


func _vis_notis() -> void:
	var r := modell.rapport
	_tom_notis()
	Stil.tekst(_notisinnhold, "Kristiania, %d" % modell.aar(), 25, Stil.BLEKK, true)
	if modell.historie.size() >= 2:
		var for_: Dictionary = modell.historie[-2]
		var naa: Dictionary = modell.historie[-1]
		var grense := float(modell.regler_samfunn["tap"]["tillit_grense"])
		var meldt := Samfunn.meldt_uro(modell)
		var linje := Stil.tekst(_notisinnhold, "Tilliten i bystyret gikk fra %d til %d. Uroen er meldt til mellom %d og %d." % [
				roundi(for_["tillit"]), roundi(naa["tillit"]), roundi(meldt.x), roundi(meldt.y)], 17,
				Stil.ROD if naa["tillit"] < grense + 5.0 or naa["tillit"] < for_["tillit"] - 3.0 else Stil.BLEKK, true, true)
		linje.custom_minimum_size.x = 540
		var i_fare: bool = naa["tillit"] < grense + 5.0 or meldt.y >= float(modell.regler_samfunn["tap"]["uro_grense"]) - 10.0
		if modell.kroner > 1500 and i_fare:
			_brodtekst("Kommunekassa har %s kr som ikke er brukt. Penger i kassa gjør ingen fornøyd." % Bymodell.tusen(modell.kroner))
	var tekst := "%s tilflyttere har kommet. Private har reist %d nye kvartaler." % [Bymodell.tusen(r["tilflyttere"]), r["privat"]]
	var slum: Dictionary = r["slum"]
	if not slum.is_empty():
		var steder: Array = []
		for navn in slum:
			steder.append("%s (%d)" % [navn, slum[navn]])
		var liste := str(steder[0]) if steder.size() == 1 else ", ".join(steder.slice(0, -1)) + " og " + str(steder[-1])
		tekst += " Det har vokst fram slum i %s." % liste
	tekst += " Kommunekassa fikk %d kr." % r["inntekt"]
	if not r["klare"].is_empty():
		tekst += " Klart til bruk: %s." % ", ".join(r["klare"])
	_brodtekst(tekst)
	var fortrengt: Array = r.get("fortrengt", [])
	if not fortrengt.is_empty():
		var f: Dictionary = fortrengt[0]
		var setning := "Husleien i %s er %s, og rundt %s arbeidere og dagarbeidere har flyttet ut de siste to årene." % [f["strok"], f["leie"], Bymodell.tusen(f["antall"])] \
				if f["leie"] == "høy" or f["leie"] == "svært høy" else \
				"Rundt %s arbeidere og dagarbeidere har flyttet ut av %s til strøk der de har det bedre." % [Bymodell.tusen(f["antall"]), f["strok"]]
		if fortrengt.size() > 1:
			setning += " Det samme skjer i %s." % " og ".join(fortrengt.slice(1, 3).map(func(x): return x["strok"]))
		_brodtekst(setning)
	var valg: Dictionary = r.get("valg", {})
	if not valg.is_empty():
		_vis_valg(valg)
	# Varslene først, så det som har skjedd.
	var meldinger: Array = r["meldinger"].duplicate()
	meldinger.sort_custom(func(a, b): return a.get("varsel", false) and not b.get("varsel", false))
	for m in meldinger:
		Stil.tekst(_notisinnhold, m["tittel"], 19, Stil.ROD if m.get("varsel", false) else Stil.BLEKK, true)
		_brodtekst(m["tekst"])
	_notissaker.visible = not hendelser.ventende.is_empty()
	_notissaker.text = "Saker til behandling (%d)" % hendelser.ventende.size()
	_notis.visible = true
	# Teksten må få bredden sin før høyden kan regnes ut.
	await get_tree().process_frame
	_notis.reset_size()


func _vis_valg(valg: Dictionary) -> void:
	Stil.tekst(_notisinnhold, "Valg til bystyret, %d" % valg["aar"], 19, Stil.BLEKK, true)
	_notisinnhold.add_child(Valgstolpe.new(modell, valg))
	var tekst := "%d av 100 innbyggere hadde stemmerett." % roundi(float(valg["med_stemmerett"]) * 100.0)
	var forrige: Dictionary = valg.get("for", {})
	var mest := ""
	var endring := 0
	for p in valg["mandater"]:
		var for_ := roundi(float(forrige.get(p, 0.0)) * int(modell.regler_valg["mandater"]))
		var diff := int(valg["mandater"][p]) - for_
		if absi(diff) > absi(endring):
			mest = p
			endring = diff
	if mest != "" and absi(endring) >= 2:
		tekst += " %s %s %d mandater." % [Politikk.parti(modell, mest)["navn"], "vant" if endring > 0 else "tapte", absi(endring)]
	var flertall: String = Politikk.sortert(modell, valg["andeler"])[0]
	if float(valg["andeler"][flertall]) > 0.5:
		tekst += " %s har flertall alene." % Politikk.parti(modell, flertall)["navn"]
	else:
		tekst += " Ingen har flertall alene."
	tekst += " Tilliten etter valget gir deg %d politisk kapital." % int(valg["kapital"])
	_brodtekst(tekst)


func _brodtekst(tekst: String) -> void:
	var e := Stil.tekst(_notisinnhold, tekst, 16, Stil.BLEKK, false, true)
	e.custom_minimum_size.x = 540


func _lag_tema() -> Theme:
	var tema := Theme.new()
	tema.default_font_size = 20
	var farger := {"normal": Color("4a3a2a"), "hover": Color("604b34"), "pressed": Color("33281d"), "disabled": Color("33291f")}
	for tilstand in farger:
		var boks := Stil.boks(farger[tilstand], Stil.MESSING if tilstand != "disabled" else Color("57483a"), 2, 5)
		boks.content_margin_left = 10
		boks.content_margin_right = 10
		tema.set_stylebox(tilstand, "Button", boks)
		tema.set_stylebox(tilstand, "OptionButton", boks)
	for type in ["Button", "OptionButton"]:
		tema.set_stylebox("focus", type, StyleBoxEmpty.new())
		for navn in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
			tema.set_color(navn, type, Stil.PAPIR)
		tema.set_color("font_disabled_color", type, Color("8d7f6a"))
	tema.set_color("font_color", "Label", Stil.PAPIR)
	var tips := Stil.boks(Stil.PAPIR, Stil.MESSING, 2, 10)
	tema.set_stylebox("panel", "TooltipPanel", tips)
	tema.set_color("font_color", "TooltipLabel", Stil.BLEKK)
	tema.set_font_size("font_size", "TooltipLabel", 17)
	tema.set_stylebox("panel", "PopupMenu", tips.duplicate())
	tema.set_color("font_color", "PopupMenu", Stil.BLEKK)
	tema.set_color("font_hover_color", "PopupMenu", Stil.PAPIR)
	tema.set_stylebox("hover", "PopupMenu", Stil.boks(Color("604b34")))
	return tema


func _knapp(forelder: Control, tekst: String, gjor: Callable) -> Button:
	var k := Button.new()
	k.text = tekst
	k.focus_mode = FOCUS_NONE
	k.pressed.connect(gjor)
	forelder.add_child(k)
	return k


func _vis_samfunn() -> void:
	_slutt_modus()
	_notis.visible = false
	innovasjoner.hide()
	saksmappe.hide()
	samfunn.vis()


func _vis_innovasjoner(id: String) -> void:
	_slutt_modus()
	_notis.visible = false
	samfunn.hide()
	saksmappe.hide()
	innovasjoner.vis(id)


func _til_byen() -> void:
	samfunn.hide()
	innovasjoner.hide()
	saksmappe.hide()
	_slutt_modus()
	_velg_strok({})
	kart.vis_hele()


func _gaa_til(s: Dictionary) -> void:
	_slutt_modus()
	_velg_strok(s)
	_vis_strok_med_lapp(s)


## Strøket legges til venstre, så lappen med opplysningene får plass til høyre.
func _vis_strok_med_lapp(s: Dictionary) -> void:
	kart.hoyre_marg = Strokboble.BREDDE + 110.0 if boble.visible else 0.0
	kart.vis_strok(s)


func _velg_strok(s: Dictionary) -> void:
	if s.is_empty():
		kart.hoyre_marg = 0.0
	kart.levende.valgt = s
	_melding = ""
	_notis.visible = false
	_oppdater()


func _invester(id: String) -> void:
	var s: Dictionary = kart.levende.valgt
	if s.is_empty() or modell.slutt != "":
		return
	var pris := modell.byggepris(s, id)
	var tomt := modell.invester(s, id)
	if tomt.is_empty():
		return
	_slutt_modus()
	_notis.hide()
	kart.bykart.start_bygging(tomt)
	_melding = "%s bygges i %s for %s kr." % [modell.byggvalg(id)["navn"], s["navn"], Bymodell.tusen(pris)]
	_oppdater()


func _velg_rydding() -> void:
	var s: Dictionary = kart.levende.valgt
	if s.is_empty() or modell.slutt != "":
		return
	kart.levende.byggtype = "rydd"
	kart.levende.over = {}
	_notis.hide()
	_finn_ryddetomter()
	_vis_strok_med_lapp(s)
	_melding = "Velg et slumkvartal som skal ryddes."
	_oppdater()


func _finn_ryddetomter() -> void:
	kart.levende.ledige = modell.slumtomter(kart.levende.valgt)
	kart.levende.over_tomt = {}


func _velg_tiltak(id: String) -> void:
	_slutt_modus()
	if modell.slutt == "" and modell.innfor_tiltak(kart.levende.valgt, id):
		_oppdater()
		kart.bykart.oppdater()


func _slutt_modus() -> void:
	kart.levende.byggtype = ""
	kart.levende.ledige = []
	kart.levende.over_tomt = {}
	_melding = ""
	_oppdater()


func _tomt_klikket(tomt: Dictionary) -> void:
	if modell.slutt != "" or kart.levende.byggtype != "rydd" or not modell.rydd(kart.levende.valgt, tomt):
		return
	kart.bykart.start_bygging(tomt)
	_finn_ryddetomter()
	if kart.levende.ledige.is_empty() or modell.kroner < modell.ryddepris():
		_slutt_modus()
	_melding = "Tomta er ryddet. Du kan investere i nybygg i strøket."
	_oppdater()


var _sist_neste := -10000


func _neste_periode() -> void:
	if modell.slutt != "":
		slutten.vis()
		return
	# Et dobbeltklikk skal ikke hoppe over en periode og notisen med den.
	if Time.get_ticks_msec() - _sist_neste < 900:
		return
	_sist_neste = Time.get_ticks_msec()
	_slutt_modus()
	kart.bykart.fullfor_alle()
	if not modell.neste_periode():
		return
	hendelser.oppdater(modell)
	_oppdater()
	kart.bykart.oppdater()
	await _vis_aarsmerke()
	if modell.slutt != "":
		_notis.visible = false
		slutten.vis()
	else:
		_vis_notis()


## Årstallet glir fram over kartet og forsvinner igjen. Klikk og taster går
## gjennom, og notisen kommer mens det tones ut.
func _vis_aarsmerke() -> void:
	if _aarsmerke_tween != null:
		_aarsmerke_tween.kill()
	_aarsmerke.text = str(modell.aar())
	_aarsmerke.modulate.a = 0.0
	_aarsmerke.scale = Vector2.ONE
	_aarsmerke_tween = create_tween()
	_aarsmerke_tween.tween_property(_aarsmerke, "modulate:a", 1.0, 0.18)
	_aarsmerke_tween.tween_interval(0.5)
	_aarsmerke_tween.tween_property(_aarsmerke, "modulate:a", 0.0, 0.45)
	await get_tree().create_timer(0.75).timeout


func _oppdater() -> void:
	_aar.text = "Kristiania, %d" % modell.aar()
	_penger.text = "%d kr" % modell.kroner
	var tips := "Penger i kommunekassa.\n\nVed neste periode får du:"
	for del in modell.inntekt_deler():
		tips += "\n%s: %d kr" % [del[0], del[1]]
	tips += "\nTil sammen: %d kr" % modell.inntekt()
	_penger.tooltip_text = tips
	_kapital.text = "%d kapital" % modell.kapital
	_kapital.tooltip_text = Politikk.tips(modell)
	_neste.text = "Se slutten" if modell.slutt != "" else "Neste periode"
	_neste.tooltip_text = "Viser sluttsiden igjen." if modell.slutt != "" else "Går to år frem. Du får %d kr." % modell.inntekt()
	_uro.queue_redraw()
	_tillit.queue_redraw()
	var id: String = kart.levende.valgt.get("id", "")
	var sak: Dictionary = hendelser.saker.get(hendelser.i_strok(id), {})
	side.vis(kart.levende.valgt, kart.levende.byggtype, _melding, sak)
	boble.vis(kart.levende.valgt, sak)
	kart.sett_hendelser(hendelser.kartmarkorer(modell))
	var antall := hendelser.ventende.size()
	_menyknapper["saker"].sett_merke(antall)
	_oppdater_meny()


func _unhandled_key_input(e: InputEvent) -> void:
	if not e.is_pressed() or slutten.visible or saksmappe.visible:
		return
	if e.is_action("ui_cancel"):
		if _notis.visible:
			_notis.visible = false
		elif kart.levende.byggtype != "":
			_slutt_modus()
		else:
			_velg_strok({})
			kart.vis_hele()
	elif e is InputEventKey:
		match e.keycode:
			KEY_S:
				if samfunn.visible:
					samfunn.hide()
				else:
					_vis_samfunn()
			KEY_I:
				if innovasjoner.visible:
					innovasjoner.hide()
				else:
					_vis_innovasjoner("")
			KEY_H:
				_aapne_mappe("saker")
			KEY_R:
				kart.levende.royk = not kart.levende.royk
			KEY_F3:
				_maling.visible = not _maling.visible


func _process(_delta: float) -> void:
	if _maling != null and _maling.visible:
		_maling.text = "Bilder i sekundet: %d\nOmbygging av kartet sist: %d ms" % [Engine.get_frames_per_second(), roundi(kart.bykart.byggtid)]


## Brukes til å ta skjermbilder og måle under utvikling:
## godot -- --bilde=sti.png --periode=4 --strok=toyen --bygg=leiegard --vent=3
## --bygg=rydd rydder slum, --kart=arbeidere viser livskvalitet, --notis=1 viser
## notisen, --samfunn=arbeidere åpner oversikten, --maaling=1 måler flyten,
## --aarsmerke=1 viser årstallet (bruk --vent=0.4 for å fange det).
func _kommandolinje() -> void:
	var valg := {}
	for a in OS.get_cmdline_user_args():
		var deler := a.trim_prefix("--").split("=")
		if deler.size() == 2:
			valg[deler[0]] = deler[1]
	if valg.has("maaling"):
		await _maal_flyt()
		return
	if not valg.has("bilde"):
		return
	for i in int(valg.get("periode", "0")):
		modell.neste_periode()
		hendelser.oppdater(modell)
	kart.bykart.oppdater()
	await get_tree().create_timer(0.4).timeout
	var s := modell.strok_med_id(valg.get("strok", ""))
	if not s.is_empty():
		_gaa_til(s)
	else:
		_oppdater()
	if valg.has("kart"):
		_sett_kartlag(valg["kart"])
	if valg.has("notis") and not modell.rapport.is_empty():
		_vis_notis()
	if valg.has("tiltak") and not s.is_empty():
		for id in str(valg["tiltak"]).split(","):
			_velg_tiltak(id)
	if valg.has("samfunn"):
		samfunn.vis(valg["samfunn"])
		if valg.has("beregning"):
			samfunn._beregning = true
			samfunn.vis()
	if valg.has("ta"):
		modell.kroner += 5000
		for id in str(valg["ta"]).split(","):
			Innovasjon.ta_i_bruk(modell, id)
			for k in modell.under_arbeid:
				modell.under_arbeid[k] = modell.periode
			Innovasjon.fullfor(modell)
		modell.beregn()
		_oppdater()
		kart.bykart.oppdater()
	if valg.has("saker"):
		_aapne_mappe(valg["saker"])
	if valg.has("sak") and hendelser.ventende.has(valg["sak"]):
		_aapne_sak(valg["sak"])
	if valg.has("inno"):
		_vis_innovasjoner(valg["inno"])
	if valg.has("fakta"):
		_vis_innovasjoner(valg["fakta"])
		innovasjoner._fakta.vis(modell, valg["fakta"])
	if modell.slutt != "":
		slutten.vis()
	await get_tree().create_timer(0.8).timeout
	if valg.has("bygg") and not s.is_empty():
		var id: String = valg["bygg"]
		if id == "rydd":
			_velg_rydding()
		for i in int(valg.get("antall", "2")):
			if id != "rydd":
				_invester(id)
			elif not kart.levende.ledige.is_empty():
				_tomt_klikket(kart.levende.ledige[0])
	if valg.has("aarsmerke"):
		_vis_aarsmerke()
	await get_tree().create_timer(float(valg.get("vent", "2"))).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(valg["bilde"])
	print("Ombygging %.0f ms, fps %d, kroner %d, slutt %s" % [kart.bykart.byggtid, Engine.get_frames_per_second(), modell.kroner, modell.slutt])
	get_tree().quit()


## Zoomer og drar kartet i noen sekunder uten bildesynkronisering og skriver ut
## hvor lang tid bildene tar.
func _maal_flyt() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	print("Første bygging %.0f ms" % kart.bykart.byggtid)
	await get_tree().create_timer(1.5).timeout
	var tider: Array[float] = []
	var start := Time.get_ticks_usec()
	var forrige := start
	while Time.get_ticks_usec() - start < 8_000_000:
		await get_tree().process_frame
		var naa := Time.get_ticks_usec()
		tider.append((naa - forrige) / 1000.0)
		forrige = naa
		var t := (naa - start) / 1_000_000.0
		if int(t * 3.0) % 5 == 0:
			kart.zoom(1.03 if int(t) % 4 < 2 else 0.97, kart.size * Vector2(0.4, 0.5))
		else:
			kart._dra(Vector2(sin(t * 2.1), cos(t * 1.7)) * 6.0)
	tider.sort()
	var sum := 0.0
	for v in tider:
		sum += v
	print("Zoom og flytting: %d bilder, snitt %.1f ms, 99 av 100 under %.1f ms, tregeste %.1f ms" % [
			tider.size(), sum / tider.size(), tider[int(tider.size() * 0.99)], tider[-1]])
	for i in 6:
		_neste_periode()
		await get_tree().process_frame
		print("Periodeskifte til %d: ombygging %.0f ms" % [modell.aar(), kart.bykart.byggtid])
		await get_tree().create_timer(0.2).timeout
	get_tree().quit()
