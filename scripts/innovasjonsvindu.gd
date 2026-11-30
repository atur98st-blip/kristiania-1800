class_name Innovasjonsvindu
extends Control
## Innovasjonstreet til venstre, og til høyre det valgte: bilde med kilde, hva
## det gjør, hvem som merker det og hva som kreves.

signal lukk
signal tatt_i_bruk

var modell: Bymodell
var valgt := "byggeforskrifter"

var _tittel: Label
var _penger: Label
var _tre := Innovasjonstre.new()
var _ark: VBoxContainer
var _rulle: ScrollContainer
var _knappeplass: VBoxContainer
var _merkes := {}
var _fakta := Faktavindu.new()


func sett_opp(bymodell: Bymodell) -> void:
	modell = bymodell
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	var slor := ColorRect.new()
	slor.color = Color(0.08, 0.06, 0.04, 0.85)
	slor.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(slor)
	var ramme := PanelContainer.new()
	ramme.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	ramme.offset_left = 14
	ramme.offset_top = 10
	ramme.offset_right = -14
	ramme.offset_bottom = -10
	ramme.add_theme_stylebox_override("panel", Stil.boks(Stil.TRE, Stil.MESSING, 3, 10))
	add_child(ramme)
	var alt := VBoxContainer.new()
	alt.add_theme_constant_override("separation", 8)
	ramme.add_child(alt)

	var topp := HBoxContainer.new()
	topp.add_theme_constant_override("separation", 22)
	alt.add_child(topp)
	_tittel = Stil.tekst(topp, "", 28, Stil.PAPIR, true)
	var forklaring := Stil.tekst(topp, "Det meste virker fra neste periode. Stiplede streker går mellom kategoriene.", 16, Color("b3a48a"))
	forklaring.size_flags_horizontal = SIZE_EXPAND_FILL
	forklaring.size_flags_vertical = SIZE_SHRINK_CENTER
	_penger = Stil.tekst(topp, "", 27, Color("e8c96e"))
	var knapp := Button.new()
	knapp.text = "Lukk"
	knapp.tooltip_text = "Esc"
	knapp.focus_mode = FOCUS_NONE
	knapp.pressed.connect(lukk.emit)
	topp.add_child(knapp)

	var kropp := HBoxContainer.new()
	kropp.add_theme_constant_override("separation", 8)
	kropp.size_flags_vertical = SIZE_EXPAND_FILL
	alt.add_child(kropp)
	_tre.size_flags_horizontal = SIZE_EXPAND_FILL
	_tre.valgt.connect(vis)
	kropp.add_child(_tre)
	var papir := PanelContainer.new()
	papir.add_theme_stylebox_override("panel", Stil.boks(Stil.PAPIR, Color.TRANSPARENT, 0, 14))
	papir.custom_minimum_size.x = 400
	kropp.add_child(papir)
	var kolonne := VBoxContainer.new()
	kolonne.add_theme_constant_override("separation", 8)
	papir.add_child(kolonne)
	_rulle = ScrollContainer.new()
	_rulle.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_rulle.size_flags_vertical = SIZE_EXPAND_FILL
	kolonne.add_child(_rulle)
	_ark = VBoxContainer.new()
	_ark.size_flags_horizontal = SIZE_EXPAND_FILL
	_ark.add_theme_constant_override("separation", 2)
	_rulle.add_child(_ark)
	_knappeplass = VBoxContainer.new()
	kolonne.add_child(_knappeplass)
	add_child(_fakta)


func vis(id := "") -> void:
	if id != "":
		valgt = id
	show()
	_tittel.text = "Innovasjoner, %d" % modell.aar()
	_penger.text = "%d kr" % modell.kroner
	_tre.sett(modell, valgt)
	_bygg_arket()


func _tom(boks: Node) -> void:
	for barn in boks.get_children():
		boks.remove_child(barn)
		barn.queue_free()


func _bygg_arket() -> void:
	_tom(_ark)
	_tom(_knappeplass)
	_rulle.scroll_vertical = 0
	var i := Innovasjon.finn(modell, valgt)
	var bilde := TextureRect.new()
	bilde.texture = Stil.innovasjonsbilde(valgt)
	bilde.custom_minimum_size = Vector2(360, 236)
	bilde.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bilde.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_ark.add_child(bilde)
	var kilde := Stil.kilde(valgt)
	if not kilde.is_empty():
		var linje := Stil.tekst(_ark, "%s. %s, %s." % [kilde["bildetekst"], kilde["opphav"], kilde["lisens"]], 12, Stil.SVAK, false, true)
		linje.tooltip_text = "%s\n%s" % [kilde["tittel"], kilde["side"]]
		linje.mouse_filter = MOUSE_FILTER_PASS
	Stil.tekst(_ark, i["navn"], 25, Stil.BLEKK, true, true)
	Stil.tekst(_ark, i["om"], 16, Stil.BLEKK, false, true)

	Stil.overskrift(_ark, "Virkning")
	for linje in Innovasjon.virkninger(modell, valgt):
		Stil.tekst(_ark, linje, 15, Stil.BLEKK, false, true)

	if not modell.innovasjoner.has(valgt):
		_vis_hvem_merker()

	if not i["krever"].is_empty():
		Stil.overskrift(_ark, "Krever")
		for krav in i["krever"]:
			var oppfylt: bool = modell.innovasjoner.has(krav)
			var k := Button.new()
			k.flat = true
			k.focus_mode = FOCUS_NONE
			k.alignment = HORIZONTAL_ALIGNMENT_LEFT
			var kategori := ""
			for kat in modell.regler_inno["kategorier"]:
				if kat["id"] == Innovasjon.finn(modell, krav)["kategori"]:
					kategori = kat["navn"]
			k.text = "%s (%s), %s" % [Innovasjon.navn(modell, krav), kategori,
					"oppfylt" if oppfylt else ("på vei" if modell.under_arbeid.has(krav) else "mangler")]
			k.add_theme_font_size_override("font_size", 15)
			for navn in ["font_color", "font_hover_color", "font_pressed_color"]:
				k.add_theme_color_override(navn, Stil.GRONN if oppfylt else Stil.ROD)
			for tilstand in ["normal", "hover", "pressed"]:
				k.add_theme_stylebox_override(tilstand, StyleBoxEmpty.new())
			k.pressed.connect(vis.bind(krav))
			_ark.add_child(k)
	_vis_knapp(i)


## Endringen i livskvalitet for hver gruppe, regnet ut fra byen slik den er nå.
func _vis_hvem_merker() -> void:
	var nokkel := "%s %d %d %d" % [valgt, modell.periode, modell.kroner, modell.innovasjoner.size()]
	if not _merkes.has(nokkel):
		_merkes[nokkel] = Innovasjon.merkes(modell, valgt)
	var endring: Dictionary = _merkes[nokkel]
	var lojalitet: Dictionary = Innovasjon.finn(modell, valgt)["virkning"].get("lojalitet", {})
	var noe := false
	for g in endring:
		if absf(endring[g]) >= 0.5 or lojalitet.has(g):
			noe = true
	if not noe:
		return
	Stil.overskrift(_ark, "Hvem merker det", "livskvalitet, lojalitet")
	for g in endring:
		var rad := HBoxContainer.new()
		_ark.add_child(rad)
		var navn := Stil.tekst(rad, Samfunn.info(modell, g)["kort"], 15, Stil.BLEKK)
		navn.size_flags_horizontal = SIZE_EXPAND_FILL
		var lk := roundi(endring[g])
		var loj := int(lojalitet.get(g, 0))
		for par in [[lk, 80], [loj, 74]]:
			var e := Stil.tekst(rad, "%+d" % par[0] if par[0] != 0 else "0", 15,
					Stil.GRONN if par[0] > 0 else (Stil.ROD if par[0] < 0 else Stil.SVAK), par[0] != 0)
			e.custom_minimum_size.x = par[1]
			e.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT


func _vis_knapp(i: Dictionary) -> void:
	var stand := Innovasjon.status(modell, valgt)
	if stand == "tatt" or stand == "paa_vei":
		var tekst := "Dette er tatt i bruk." if stand == "tatt" else "Betalt. Virker fra %d." % Innovasjon.klar_aar(modell, valgt)
		Stil.tekst(_knappeplass, tekst, 17, Stil.GRONN, true)
		var les := Button.new()
		les.text = "Les om %s" % str(i["navn"]).to_lower()
		les.focus_mode = FOCUS_NONE
		les.pressed.connect(func(): _fakta.vis(modell, valgt))
		_knappeplass.add_child(les)
		return
	var pris := int(i["pris"])
	var nokkel := "innovasjon:" + valgt
	var kost := Politikk.kostnad(modell, nokkel)
	var k := Button.new()
	k.text = "Ta i bruk, %d kr" % pris
	if kost > 0:
		k.text = "Ta i bruk med fullmakt, %d kr" % pris if modell.kapital < kost else "Ta i bruk, %d kr og %d kapital" % [pris, kost]
	k.focus_mode = FOCUS_NONE
	k.custom_minimum_size.y = 46
	k.add_theme_font_override("font", Stil.fet())
	var grunn := ""
	if stand == "sperret":
		grunn = "Du må først ha %s." % " og ".join(Innovasjon.mangler(modell, valgt).map(func(x): return Innovasjon.navn(modell, x).to_lower()))
	elif stand == "for_tidlig":
		grunn = "Teknikken finnes ikke ennå. Kan tidligst tas i bruk i %d." % Innovasjon.tidligst(modell, valgt)
	elif modell.kroner < pris:
		grunn = "Du mangler %d kr." % (pris - modell.kroner)
	elif modell.slutt != "":
		grunn = "Tiden din er over."
	k.disabled = grunn != ""
	_knappeplass.add_child(k)
	var om := grunn if grunn != "" else ("Virker med det samme." if int(i["perioder"]) == 0 else "Virker fra neste periode.")
	Stil.tekst(_knappeplass, om, 14, Stil.ROD if grunn != "" else Stil.SVAK, false, true)
	var politikk := Politikk.forklaring(modell, nokkel)
	if politikk != "":
		Stil.tekst(_knappeplass, politikk, 14, Stil.ROD if modell.kapital < kost else Stil.BLEKK, false, true)
	k.pressed.connect(func():
		if Innovasjon.ta_i_bruk(modell, valgt):
			vis()
			tatt_i_bruk.emit()
			_fakta.vis(modell, valgt))


func _unhandled_key_input(e: InputEvent) -> void:
	if visible and not _fakta.visible and e.is_pressed() and e.is_action("ui_cancel"):
		lukk.emit()
		get_viewport().set_input_as_handled()
