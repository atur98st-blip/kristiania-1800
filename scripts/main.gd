extends Control
## Setter sammen skjermen: topplinje, kart, sidefelt og notisen etter hvert
## periodeskifte, og sender spillerens valg videre til bymodellen.

const C_BUNN := Color("221b16")
const C_MESSING := Color("9a7a44")
const C_PAPIR := Color("eadfc2")
const C_BLEKK := Color("2b2118")
const TOPP := 68.0
const SIDE := 400.0

var modell := Bymodell.new()
var kart := Kartvisning.new()
var side := Sidefelt.new()

var _aar: Label
var _penger: Label
var _kartvalg: OptionButton
var _neste: Button
var _royk: Button
var _notis: PanelContainer
var _notistittel: Label
var _notistekst: Label
var _maling: Label
var _melding := ""


func _ready() -> void:
	if not modell.last():
		return
	_bygg_grensesnitt()
	kart.strok_valgt.connect(_velg_strok)
	kart.tomt_valgt.connect(_tomt_klikket)
	kart.slum_i_veien.connect(_slum_i_veien)
	kart.avbrutt.connect(_slutt)
	side.strok_klikket.connect(func(s):
		_velg_strok(s)
		kart.vis_strok(s))
	side.bygg_valgt.connect(_velg_modus)
	side.rydd_valgt.connect(_velg_modus.bind("rydd"))
	side.tiltak_valgt.connect(_velg_tiltak)
	side.ferdig.connect(_slutt)
	await get_tree().process_frame
	kart.vis_hele()
	_velg_strok({})
	_kommandolinje()


func _bygg_grensesnitt() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	theme = _lag_tema()

	var bunn := ColorRect.new()
	bunn.color = C_BUNN
	bunn.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(bunn)

	kart.start(modell)
	kart.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	kart.offset_top = TOPP
	kart.offset_right = -SIDE
	add_child(kart)

	var linje := ColorRect.new()
	linje.color = C_BUNN
	linje.set_anchors_and_offsets_preset(PRESET_TOP_WIDE)
	linje.offset_bottom = TOPP
	add_child(linje)
	var topp := HBoxContainer.new()
	topp.set_anchors_and_offsets_preset(PRESET_TOP_WIDE)
	topp.offset_left = 20
	topp.offset_right = -20
	topp.offset_top = 9
	topp.offset_bottom = TOPP - 9
	topp.add_theme_constant_override("separation", 14)
	add_child(topp)
	_aar = Label.new()
	_aar.add_theme_font_size_override("font_size", 30)
	topp.add_child(_aar)
	var luft := Control.new()
	luft.custom_minimum_size.x = 40
	topp.add_child(luft)
	_penger = Label.new()
	_penger.add_theme_font_size_override("font_size", 28)
	_penger.add_theme_color_override("font_color", Color("e8c96e"))
	_penger.mouse_filter = MOUSE_FILTER_STOP
	_penger.size_flags_horizontal = SIZE_EXPAND_FILL
	topp.add_child(_penger)
	_kartvalg = OptionButton.new()
	_kartvalg.focus_mode = FOCUS_NONE
	_kartvalg.add_item("Vanlig kart")
	for g in modell.regler_lk["grupper"]:
		_kartvalg.add_item("Livskvalitet: %s" % g["navn"])
	_kartvalg.item_selected.connect(func(i):
		kart.levende.kartgruppe = "" if i == 0 else modell.regler_lk["grupper"][i - 1]["id"])
	topp.add_child(_kartvalg)
	_knapp(topp, "Byoversikt", func():
		_slutt()
		_velg_strok({})
		kart.vis_hele())
	_royk = _knapp(topp, "Røyk av", func():
		kart.levende.royk = not kart.levende.royk
		_royk.text = "Røyk av" if kart.levende.royk else "Røyk på")
	_neste = _knapp(topp, "Neste periode", _neste_periode)

	side.sett_opp(modell)
	side.set_anchors_and_offsets_preset(PRESET_RIGHT_WIDE)
	side.offset_left = -SIDE
	side.offset_top = TOPP
	add_child(side)

	_bygg_notis()
	_maling = Label.new()
	_maling.position = Vector2(14, TOPP + 8)
	_maling.add_theme_color_override("font_color", C_BLEKK)
	_maling.visible = false
	add_child(_maling)


func _bygg_notis() -> void:
	_notis = PanelContainer.new()
	var papir := StyleBoxFlat.new()
	papir.bg_color = C_PAPIR
	papir.border_color = C_BLEKK
	papir.set_border_width_all(2)
	papir.set_content_margin_all(18)
	papir.shadow_color = Color(0, 0, 0, 0.35)
	papir.shadow_size = 8
	_notis.add_theme_stylebox_override("panel", papir)
	_notis.position = Vector2(18, TOPP + 18)
	_notis.visible = false
	add_child(_notis)
	var kolonne := VBoxContainer.new()
	kolonne.custom_minimum_size.x = 400
	kolonne.add_theme_constant_override("separation", 10)
	_notis.add_child(kolonne)
	_notistittel = Label.new()
	_notistittel.add_theme_font_size_override("font_size", 25)
	_notistittel.add_theme_color_override("font_color", C_BLEKK)
	kolonne.add_child(_notistittel)
	_notistekst = Label.new()
	_notistekst.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_notistekst.custom_minimum_size.x = 400
	_notistekst.add_theme_font_size_override("font_size", 19)
	_notistekst.add_theme_color_override("font_color", C_BLEKK)
	kolonne.add_child(_notistekst)
	var lukk := _knapp(kolonne, "Lukk", func(): _notis.visible = false)
	lukk.size_flags_horizontal = SIZE_SHRINK_END


func _vis_notis() -> void:
	var r := modell.rapport
	_notistittel.text = "Kristiania, %d" % modell.aar()
	var tekst := "%s tilflyttere har kommet til byen. Private har reist %d nye kvartaler." % [Bymodell.tusen(r["tilflyttere"]), r["privat"]]
	var slum: Dictionary = r["slum"]
	if not slum.is_empty():
		var steder: Array = []
		for navn in slum:
			steder.append("%s (%d)" % [navn, slum[navn]])
		var liste := str(steder[0]) if steder.size() == 1 else ", ".join(steder.slice(0, -1)) + " og " + str(steder[-1])
		tekst += "\n\nDet har vokst fram slum i %s." % liste
	tekst += "\n\nKommunekassa fikk %d kr." % r["inntekt"]
	if modell.periode >= modell.siste_periode:
		tekst += "\n\nPerioden din som borgermester er over."
	_notistekst.text = tekst
	_notis.visible = true
	_notis.reset_size()


func _lag_tema() -> Theme:
	var tema := Theme.new()
	tema.default_font_size = 20
	var farger := {"normal": Color("4a3a2a"), "hover": Color("604b34"), "pressed": Color("33281d"), "disabled": Color("33291f")}
	for tilstand in farger:
		var boks := StyleBoxFlat.new()
		boks.bg_color = farger[tilstand]
		boks.border_color = C_MESSING if tilstand != "disabled" else Color("57483a")
		boks.set_border_width_all(2)
		boks.set_content_margin_all(5)
		boks.content_margin_left = 10
		boks.content_margin_right = 10
		tema.set_stylebox(tilstand, "Button", boks)
		tema.set_stylebox(tilstand, "OptionButton", boks)
	for type in ["Button", "OptionButton"]:
		tema.set_stylebox("focus", type, StyleBoxEmpty.new())
		for navn in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
			tema.set_color(navn, type, C_PAPIR)
		tema.set_color("font_disabled_color", type, Color("8d7f6a"))
	tema.set_color("font_color", "Label", C_PAPIR)
	var tips := StyleBoxFlat.new()
	tips.bg_color = C_PAPIR
	tips.border_color = C_MESSING
	tips.set_border_width_all(2)
	tips.set_content_margin_all(10)
	tema.set_stylebox("panel", "TooltipPanel", tips)
	tema.set_color("font_color", "TooltipLabel", C_BLEKK)
	tema.set_font_size("font_size", "TooltipLabel", 17)
	var meny := tips.duplicate()
	tema.set_stylebox("panel", "PopupMenu", meny)
	tema.set_color("font_color", "PopupMenu", C_BLEKK)
	tema.set_color("font_hover_color", "PopupMenu", C_PAPIR)
	var valgt := StyleBoxFlat.new()
	valgt.bg_color = Color("604b34")
	tema.set_stylebox("hover", "PopupMenu", valgt)
	return tema


func _knapp(forelder: Control, tekst: String, gjor: Callable) -> Button:
	var k := Button.new()
	k.text = tekst
	k.focus_mode = FOCUS_NONE
	k.pressed.connect(gjor)
	forelder.add_child(k)
	return k


func _velg_strok(s: Dictionary) -> void:
	kart.levende.valgt = s
	_melding = ""
	_notis.visible = false
	_oppdater()


## Modus er det spilleren holder på med: en byggtype, "rydd" eller ingenting.
func _velg_modus(modus: String) -> void:
	var s: Dictionary = kart.levende.valgt
	if s.is_empty():
		return
	kart.levende.byggtype = modus
	kart.levende.over = {}
	_notis.visible = false
	_finn_maal()
	kart.vis_strok(s)
	_melding = "Velg et slumkvartal som skal ryddes." if modus == "rydd" else "Velg en av de lyse tomtene i %s." % s["navn"]
	_oppdater()


func _finn_maal() -> void:
	var s: Dictionary = kart.levende.valgt
	kart.levende.ledige = modell.slumtomter(s) if kart.levende.byggtype == "rydd" else modell.ledige_tomter(s)
	kart.levende.over_tomt = {}


func _velg_tiltak(id: String) -> void:
	_slutt()
	if modell.innfor_tiltak(kart.levende.valgt, id):
		_oppdater()
		kart.tegn_paa_nytt()


func _slutt() -> void:
	kart.levende.byggtype = ""
	kart.levende.ledige = []
	kart.levende.over_tomt = {}
	_melding = ""
	_oppdater()


func _tomt_klikket(tomt: Dictionary) -> void:
	var s: Dictionary = kart.levende.valgt
	var modus: String = kart.levende.byggtype
	var rydder := modus == "rydd"
	if not (modell.rydd(s, tomt) if rydder else modell.bygg(s, tomt, modus)):
		return
	kart.byggelag.start(tomt)
	_finn_maal()
	var pris := modell.ryddepris() if rydder else int(modell.byggvalg(modus)["pris"])
	if kart.levende.ledige.is_empty() or modell.kroner < pris:
		_slutt()
		if rydder:
			_melding = "Tomta er ryddet. Du kan bygge på den nå."
	_oppdater()
	kart.tegn_paa_nytt()


func _slum_i_veien(_tomt: Dictionary) -> void:
	_melding = "Her står det slum. Kvartalet må ryddes først, det koster %d kr." % modell.ryddepris()
	_oppdater()


func _neste_periode() -> void:
	_slutt()
	kart.byggelag.fullfor_alle()
	if modell.neste_periode():
		_oppdater()
		_vis_notis()
		kart.tegn_paa_nytt()


func _oppdater() -> void:
	_aar.text = "Kristiania, %d" % modell.aar()
	_penger.text = "%d kr" % modell.kroner
	var tips := "Penger i kommunekassa.\n\nVed neste periode får du:"
	for del in modell.inntekt_deler():
		tips += "\n%s: %d kr" % [del[0], del[1]]
	tips += "\nTil sammen: %d kr" % modell.inntekt()
	_penger.tooltip_text = tips
	_neste.disabled = modell.periode >= modell.siste_periode
	_neste.tooltip_text = "Går to år frem. Du får %d kr." % modell.inntekt()
	side.vis(kart.levende.valgt, kart.levende.byggtype, _melding)


func _unhandled_key_input(e: InputEvent) -> void:
	if not e.is_pressed():
		return
	if e.is_action("ui_cancel"):
		if _notis.visible:
			_notis.visible = false
		elif kart.levende.byggtype != "":
			_slutt()
		else:
			_velg_strok({})
			kart.vis_hele()
	elif e is InputEventKey and e.keycode == KEY_F3:
		_maling.visible = not _maling.visible


func _process(_delta: float) -> void:
	if _maling != null and _maling.visible:
		_maling.text = "Bilder i sekundet: %d\nTegning av byen sist: %d ms" % [Engine.get_frames_per_second(), roundi(kart.tegnetid)]


## Brukes til å ta skjermbilder under utvikling:
## godot -- --bilde=sti.png --periode=4 --strok=toyen --bygg=leiegard --vent=3
## --bygg=rydd rydder slum, --kart=arbeidere viser livskvalitet, --notis=1 viser notisen.
func _kommandolinje() -> void:
	var valg := {}
	for a in OS.get_cmdline_user_args():
		var deler := a.trim_prefix("--").split("=")
		if deler.size() == 2:
			valg[deler[0]] = deler[1]
	if not valg.has("bilde"):
		return
	for i in int(valg.get("periode", "0")):
		modell.neste_periode()
	await get_tree().create_timer(0.4).timeout
	var s := modell.strok_med_id(valg.get("strok", ""))
	if not s.is_empty():
		_velg_strok(s)
		kart.vis_strok(s)
	else:
		kart.tegn_paa_nytt()
		_oppdater()
	if valg.has("kart"):
		kart.levende.kartgruppe = valg["kart"]
	if valg.has("notis") and not modell.rapport.is_empty():
		_vis_notis()
	if valg.has("tiltak") and not s.is_empty():
		for id in str(valg["tiltak"]).split(","):
			_velg_tiltak(id)
	await get_tree().create_timer(0.8).timeout
	if valg.has("bygg") and not s.is_empty():
		_velg_modus(valg["bygg"])
		await get_tree().create_timer(0.8).timeout
		for i in int(valg.get("antall", "2")):
			if not kart.levende.ledige.is_empty():
				_tomt_klikket(kart.levende.ledige[0])
	await get_tree().create_timer(float(valg.get("vent", "2"))).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(valg["bilde"])
	print("Tegnetid %.0f ms, fps %d, kroner %d" % [kart.tegnetid, Engine.get_frames_per_second(), modell.kroner])
	get_tree().quit()
