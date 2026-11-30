class_name Saksmappe
extends Control

signal utfort

const Signatur = preload("res://scripts/ui/vedtakssignatur.gd")
const Ramme = preload("res://scripts/ui/hendelsesramme.gd")
const Stempel = preload("res://scripts/ui/vedtaksstempel.gd")
const BLEKK := Color("34291e")
const PAPIR := Color("f4ebd7")
const SVAK := Color("70604b")
const KANT := Color("a58c60")

var _modell: Bymodell
var _register: Hendelsesregister
var _ark: VBoxContainer
var _rulle: ScrollContainer
var _papir := PanelContainer.new()
var _slor := ColorRect.new()
var _enkelt_papir := Stil.boks(Stil.PAPIR, Stil.MESSING, 1, 21)
var _ramme: StyleBox
var _korttopp := VBoxContainer.new()
var _kortbunn := HBoxContainer.new()
var _signaturplass := VBoxContainer.new()
var _forhandsvisning := PanelContainer.new()
var _forhandsrulle := ScrollContainer.new()
var _folgetekst := VBoxContainer.new()
var _kortknapper: Array[Button] = []
var _serif: Font
var _fet: Font
var _kursiv: Font
var _tittel: Font
var _tone := Color("773e37")
var _visning := "saker"
var _tilbake := "saker"
var _id := ""
var _alternativ := -1
var _signerer := false
var _viser_tre := true
var _fortelling := ""


func sett_opp(modell: Bymodell, register: Hendelsesregister) -> void:
	_modell = modell
	_register = register
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP

	_slor.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(_slor)

	_serif = _skrift(["Georgia", "Palatino Linotype", "Times New Roman", "serif"])
	_fet = _skrift(["Georgia", "Palatino Linotype", "Times New Roman", "serif"], 700)
	_kursiv = _skrift(["Georgia", "Palatino Linotype", "Times New Roman", "serif"], 400, true)
	_tittel = _skrift(["Baskerville Old Face", "Baskerville", "Times New Roman", "serif"])
	_ramme = Ramme.panel()
	_papir.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(_papir)
	var kolonne := VBoxContainer.new()
	kolonne.add_theme_constant_override("separation", 10)
	_papir.add_child(kolonne)
	_korttopp.add_theme_constant_override("separation", 4)
	kolonne.add_child(_korttopp)
	_rulle = ScrollContainer.new()
	_rulle.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_rulle.size_flags_vertical = SIZE_EXPAND_FILL
	kolonne.add_child(_rulle)
	_ark = VBoxContainer.new()
	_ark.size_flags_horizontal = SIZE_EXPAND_FILL
	_ark.add_theme_constant_override("separation", 9)
	_rulle.add_child(_ark)
	kolonne.add_child(_signaturplass)
	_kortbunn.add_theme_constant_override("separation", 12)
	kolonne.add_child(_kortbunn)

	_forhandsvisning.add_theme_stylebox_override("panel", Stil.boks(Color("f2e9d4"), Color.TRANSPARENT, 0, 17))
	add_child(_forhandsvisning)
	_forhandsrulle.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_forhandsvisning.add_child(_forhandsrulle)
	_folgetekst.size_flags_horizontal = SIZE_EXPAND_FILL
	_folgetekst.add_theme_constant_override("separation", 9)
	_forhandsrulle.add_child(_folgetekst)
	resized.connect(_plasser)
	hide()


func _skrift(navn: Array[String], vekt := 400, kursiv := false) -> SystemFont:
	var font := SystemFont.new()
	font.font_names = PackedStringArray(navn)
	font.font_weight = vekt
	font.font_italic = kursiv
	font.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
	return font


func _plasser() -> void:
	var kort := _visning == "sak"
	var bredde := minf(size.x - 32.0, 610.0 if kort else 870.0)
	var ytre := kort and _forhandsvisning.visible and size.x >= 992.0
	var forelder: Node = _ark if not ytre and kort and _forhandsvisning.visible else self
	if _forhandsvisning.get_parent() != forelder:
		_forhandsvisning.reparent(forelder, false)
	_forhandsrulle.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO if ytre else ScrollContainer.SCROLL_MODE_DISABLED
	var sidebredde := 340.0
	var avstand := 16.0
	var samlet := bredde + (sidebredde + avstand if ytre else 0.0)
	var hoyde := minf(size.y - 28.0, 568.0)
	if kort:
		var innhold := _ark.get_combined_minimum_size().y + _korttopp.get_combined_minimum_size().y \
				+ _kortbunn.get_combined_minimum_size().y + 78.0
		if _signaturplass.visible:
			innhold += _signaturplass.get_combined_minimum_size().y + 10.0
		hoyde = clampf(innhold, minf(330.0, size.y - 28.0), size.y - 28.0)
	_papir.size = Vector2(bredde, hoyde)
	_papir.position = Vector2((size.x - samlet) / 2.0, (size.y - _papir.size.y) / 2.0)
	if ytre:
		var sidehoyde := clampf(_folgetekst.get_combined_minimum_size().y + 38.0, 135.0, size.y - 28.0)
		_forhandsvisning.size = Vector2(sidebredde, sidehoyde)
		_forhandsvisning.position = Vector2(_papir.position.x + bredde + avstand,
			clampf(_papir.position.y + 44.0, 14.0, size.y - sidehoyde - 14.0))


func aapne(visning: String, id := "") -> void:
	if visning == "sak":
		_tilbake = _visning if _visning != "sak" else _tilbake
	_visning = visning
	if visning == "saker":
		_fortelling = ""
	_id = id
	_alternativ = -1
	_vis()
	show()
	_rulle.set_deferred("scroll_vertical", 0)


func kategori() -> String:
	var meny := _tilbake if _visning == "sak" else _visning
	return "saker" if meny == "fortellinger" else meny


func _vis() -> void:
	_forhandsvisning.hide()
	if _forhandsvisning.get_parent() != self:
		_forhandsvisning.reparent(self, false)
	for del in [_ark, _korttopp, _kortbunn, _signaturplass, _folgetekst]:
		for barn in del.get_children():
			del.remove_child(barn)
			barn.queue_free()
	_kortknapper.clear()
	var kort := _visning == "sak"
	_korttopp.visible = kort
	_kortbunn.visible = kort
	_signaturplass.hide()
	_papir.add_theme_stylebox_override("panel", _ramme if kort else _enkelt_papir)
	_slor.color = Color(0.065, 0.05, 0.035, 0.65) if kort else Color(0.1, 0.08, 0.06, 0.45)
	match _visning:
		"sak":
			_vis_sak()
		"kilder":
			_vis_kilder()
		"vedtak":
			_vis_vedtak()
		"fortellinger":
			_vis_fortellinger()
		_:
			_vis_saker()
	_plasser()
	_plasser.call_deferred()


func _overskrift(tekst: String) -> void:
	var rad := HBoxContainer.new()
	_ark.add_child(rad)
	var tittel := Stil.tekst(rad, tekst, 27, Stil.BLEKK, true, true)
	tittel.size_flags_horizontal = SIZE_EXPAND_FILL
	_knapp(rad, "Lukk", hide)
	var strek := HSeparator.new()
	_ark.add_child(strek)


func _knapp(forelder: Control, tekst: String, handling: Callable, valgt := false) -> Button:
	var knapp := Button.new()
	knapp.text = tekst
	knapp.alignment = HORIZONTAL_ALIGNMENT_LEFT
	knapp.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	knapp.pressed.connect(handling)
	knapp.add_theme_font_size_override("font_size", 17)
	for stil in ["normal", "hover", "pressed", "hover_pressed"]:
		var farge := Stil.PAPIR_MORK if valgt or stil != "normal" else Stil.PAPIR
		var boks := Stil.boks(farge, Stil.ROD if valgt else Color(Stil.SVAK, 0.5), 1, 7)
		knapp.add_theme_stylebox_override(stil, boks)
	for stil in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		knapp.add_theme_color_override(stil, Stil.BLEKK)
	knapp.add_theme_color_override("font_disabled_color", Stil.SVAK)
	forelder.add_child(knapp)
	return knapp


func _saksknapp(id: String, forelder: Control = null) -> void:
	var sak: Dictionary = _register.saker[id]
	var prefiks := Hendelsesregister.dato(sak) + "   " if sak["historisk"] else ""
	var knapp := _knapp(_ark if forelder == null else forelder, prefiks + str(sak["tittel"]), aapne.bind("sak", id))
	knapp.size_flags_horizontal = SIZE_EXPAND_FILL
	knapp.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	knapp.tooltip_text = "Historisk hendelse" if sak["historisk"] else "I ditt spill"
	# Til behandling er svakt grønn, behandlet er svakt grå.
	var bunn := Color.TRANSPARENT
	if _register.ventende.has(id):
		bunn = Color("dbe7c9")
	elif _register.journal.has(id):
		bunn = Color("dcd8d0")
	if bunn != Color.TRANSPARENT:
		for stil in ["normal", "hover", "pressed", "hover_pressed"]:
			var farge := bunn if stil == "normal" else bunn.darkened(0.07)
			knapp.add_theme_stylebox_override(stil, Stil.boks(farge, Color(Stil.SVAK, 0.5), 1, 7))


func _vis_saker() -> void:
	_overskrift("Saker")
	_knapp(_ark, "Fortellinger og valg", aapne.bind("fortellinger"))
	Stil.tekst(_ark, "Til behandling", 20, Stil.BLEKK, true)
	if _register.ventende.is_empty():
		Stil.tekst(_ark, "Ingen nye saker.", 17, Stil.SVAK)
	for id in _register.ventende:
		_saksknapp(id)
	if not _register.journal.is_empty():
		Stil.tekst(_ark, "Behandlet", 20, Stil.BLEKK, true)
		var ids := _register.journal.keys()
		ids.reverse()
		for id in ids:
			_saksknapp(id)


func _vis_fortellinger() -> void:
	_overskrift("Fortellinger" if _fortelling.is_empty() else _fortelling)
	var fortellinger: Dictionary = {}
	for id in _register.saker:
		var navn: String = _register.saker[id].get("fortelling", "")
		if navn.is_empty():
			continue
		if not fortellinger.has(navn):
			fortellinger[navn] = []
		fortellinger[navn].append(id)
	if _fortelling.is_empty():
		_knapp(_ark, "Tilbake til saker", aapne.bind("saker"))
		for navn in fortellinger:
			var antall := 0
			for id in fortellinger[navn]:
				if _register.ventende.has(id):
					antall += 1
			var tekst: String = navn if antall == 0 else "%s (%d til behandling)" % [navn, antall]
			_knapp(_ark, tekst, _aapne_fortelling.bind(navn)).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		return
	_knapp(_ark, "Alle fortellinger", _aapne_fortelling.bind(""))
	var barn: Dictionary = {"": []}
	var ids: Array = fortellinger.get(_fortelling, [])
	for id in ids:
		var vilkar: Dictionary = _register.saker[id].get("vilkar", {})
		var forelder: String = vilkar.get("etter", vilkar.get("etter_vedtak", ""))
		if not ids.has(forelder):
			forelder = ""
		if not barn.has(forelder):
			barn[forelder] = []
		barn[forelder].append(id)
	for id in barn[""]:
		_fortellingsrad(id, barn, 0, false)


func _aapne_fortelling(navn: String) -> void:
	_fortelling = navn
	aapne("fortellinger")


func _fortellingsrad(id: String, barn: Dictionary, dybde: int, valgt_bort: bool) -> void:
	var sak: Dictionary = _register.saker[id]
	var vilkar: Dictionary = sak.get("vilkar", {})
	var forelder: String = vilkar.get("etter", vilkar.get("etter_vedtak", ""))
	var innslag: Dictionary = _register.journal.get(forelder, {})
	if not innslag.is_empty():
		if vilkar.has("valg") and vilkar["valg"] != innslag["valg"].get("id", ""):
			valgt_bort = true
		if vilkar.has("etter_vedtak") and not innslag["signert"]:
			valgt_bort = true
	var rad := HBoxContainer.new()
	_ark.add_child(rad)
	if dybde > 0:
		var linje := Stil.tekst(rad, "└", 18, Stil.SVAK)
		linje.custom_minimum_size.x = minf(78.0, dybde * 15.0)
		linje.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	if _register.ventende.has(id) or _register.journal.has(id):
		_saksknapp(id, rad)
		Stil.tekst(rad, "Behandlet" if _register.journal.has(id) else "Åpen", 15, Stil.SVAK)
	else:
		var status := "Valgt bort" if valgt_bort else ("Senere" if sak["historisk"] else "Mulig oppfølging")
		var prefiks := Hendelsesregister.dato(sak) + "   " if sak["historisk"] else ""
		var tekst := Stil.tekst(rad, "%s%s, %s" % [prefiks, sak["tittel"], status.to_lower()], 16, Stil.SVAK, false, true)
		tekst.size_flags_horizontal = SIZE_EXPAND_FILL
	for neste in barn.get(id, []):
		_fortellingsrad(neste, barn, dybde + 1, valgt_bort)


func _vis_kilder() -> void:
	_overskrift("Kilder")
	for id in _register.saker:
		var sak: Dictionary = _register.saker[id]
		if not (_register.ventende.has(id) or _register.journal.has(id)):
			continue
		Stil.tekst(_ark, sak["tittel"], 20, Stil.BLEKK, true, true)
		_kilde(sak)
	if _ark.get_child_count() == 2:
		Stil.tekst(_ark, "Kilder vises etter hvert som de historiske sakene kommer.", 17, Stil.SVAK)


func _kilde(sak: Dictionary) -> void:
	var kilde: Dictionary = sak.get("kilde", {})
	var url: String = kilde.get("url", "")
	if url.begins_with("https://"):
		_knapp(_ark, "Åpne kilde: " + str(kilde.get("navn", "")), func(): OS.shell_open(url))
	if sak["historisk"] and not sak.get("verifisert", false):
		Stil.tekst(_ark, "Historisk tekst til faglig gjennomgang.", 15, Stil.SVAK)
	var bilde: Dictionary = _register.bilder.get(sak.get("bilde", ""), {})
	if not bilde.is_empty():
		var kreditering := "%s, %s" % [bilde["opphav"], bilde["lisens"]]
		Stil.tekst(_ark, kreditering, 15, Stil.SVAK, false, true)
		var lenker := HBoxContainer.new()
		_ark.add_child(lenker)
		_knapp(lenker, "Åpne bildearkiv", func(): OS.shell_open(bilde["side"]))
		if bilde.has("lisens_url"):
			_knapp(lenker, "Lisens", func(): OS.shell_open(bilde["lisens_url"]))


func _korttekst(del: Control, tekst: String, storrelse: int, font: Font, farge := BLEKK) -> Label:
	var etikett := Stil.tekst(del, tekst, storrelse, farge, false, true)
	etikett.add_theme_font_override("font", font)
	return etikett


func _skille(del: Control) -> void:
	var linje := ColorRect.new()
	linje.color = Color(KANT, 0.46)
	linje.custom_minimum_size.y = 1.0
	linje.mouse_filter = MOUSE_FILTER_IGNORE
	del.add_child(linje)


func _kortknapp(del: Control, tekst: String, handling: Callable, valgt := false, hoved := false) -> Button:
	var knapp := Button.new()
	knapp.text = tekst
	knapp.alignment = HORIZONTAL_ALIGNMENT_LEFT
	if del == _ark:
		knapp.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	knapp.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	knapp.custom_minimum_size.y = 43.0
	knapp.add_theme_font_override("font", _fet if hoved else _serif)
	knapp.add_theme_font_size_override("font_size", 17)
	for tilstand in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		var farge := _tone if valgt or hoved else Color("e6d8ba")
		if tilstand in ["hover", "hover_pressed"]:
			farge = farge.lightened(0.08)
		elif tilstand == "disabled":
			farge = Color("d6c9ae")
		var boks := Stil.boks(farge, KANT, 1, 10)
		if tilstand == "focus":
			boks.draw_center = false
			boks.border_color = BLEKK
			boks.set_border_width_all(2)
		knapp.add_theme_stylebox_override(tilstand, boks)
	knapp.add_theme_color_override("font_color", PAPIR if valgt or hoved else BLEKK)
	for farge in ["font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		knapp.add_theme_color_override(farge, PAPIR if valgt or hoved else BLEKK)
	knapp.add_theme_color_override("font_disabled_color", SVAK)
	knapp.pressed.connect(handling)
	del.add_child(knapp)
	_kortknapper.append(knapp)
	return knapp


func _vis_sak() -> void:
	var innslag: Dictionary = _register.journal.get(_id, {})
	var sak: Dictionary = _register.saker[_id] if innslag.is_empty() else innslag["sak"]
	_tone = Color("374d3d") if sak.get("tema", "") == "okonomi" else Color("773e37")
	_korttekst(_korttopp, sak["tittel"], 32, _tittel)
	var merknad := "Historisk hendelse, " + Hendelsesregister.dato(sak) if sak["historisk"] \
			else "I ditt spill, %d" % int(innslag.get("aar", _modell.aar()))
	_korttekst(_korttopp, merknad, 17, _kursiv, SVAK)
	_bilde(sak)
	_korttekst(_ark, sak["tekst"], 19, _serif)
	_skille(_ark)
	if innslag.is_empty():
		_vis_valg(sak)
	else:
		_vis_resultat(innslag)


func _bilde(sak: Dictionary) -> void:
	var sti: String = sak.get("bilde", "")
	if sti.is_empty() or not ResourceLoader.exists(sti, "Texture2D"):
		return
	var tekstur := load(sti) as Texture2D
	if tekstur == null:
		return
	var bilde := TextureRect.new()
	bilde.texture = tekstur
	bilde.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bilde.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	bilde.custom_minimum_size.y = 220.0
	bilde.mouse_filter = MOUSE_FILTER_IGNORE
	_ark.add_child(bilde)
	var foto: Dictionary = _register.bilder.get(sti, {})
	var bildetekst: String = sak.get("bildetekst", foto.get("bildetekst", ""))
	if not bildetekst.is_empty():
		_korttekst(_ark, bildetekst, 14, _kursiv, SVAK)


func _vis_valg(sak: Dictionary) -> void:
	for i in sak["valg"].size():
		var alternativ: Dictionary = sak["valg"][i]
		_kortknapp(_ark, alternativ["tekst"], _velg.bind(i), i == _alternativ)
	_kortknapp(_kortbunn, "Bestem senere", _gaa_tilbake)
	var luft := Control.new()
	luft.size_flags_horizontal = SIZE_EXPAND_FILL
	_kortbunn.add_child(luft)
	if _alternativ < 0:
		return

	var alternativ: Dictionary = sak["valg"][_alternativ]
	_korttekst(_folgetekst, alternativ["tekst"], 22, _fet)
	_skille(_folgetekst)
	var pris := _register.pris(_modell, alternativ)
	if pris > 0:
		_korttekst(_folgetekst, "Kostnad", 16, _fet, SVAK)
		_korttekst(_folgetekst, "%s kr fra kommunekassa" % Bymodell.tusen(pris), 18, _serif, Stil.ROD)
	_korttekst(_folgetekst, "Følger", 16, _fet, SVAK)
	_korttekst(_folgetekst, str(alternativ.get("folge", alternativ["resultat"])), 17, _serif)
	var grupper := Hendelsesregister.folger_for_grupper(_modell, alternativ)
	if not grupper.is_empty():
		_korttekst(_folgetekst, grupper, 17, _fet)
	var hindring := _register.hindring(_modell, _id, alternativ)
	if hindring != "":
		_korttekst(_folgetekst, hindring, 17, _fet, Stil.ROD)
	_forhandsvisning.show()
	var etikett := "Signer vedtak" if alternativ.get("signeres", false) else "Bekreft valg"
	var bekreft := _kortknapp(_kortbunn, etikett, _bekreft, false, true)
	bekreft.disabled = hindring != ""


func _vis_resultat(innslag: Dictionary) -> void:
	var alternativ: Dictionary = innslag["valg"]
	var valg := HBoxContainer.new()
	_ark.add_child(valg)
	var tekst := _korttekst(valg, alternativ["tekst"], 20, _fet)
	tekst.size_flags_horizontal = SIZE_EXPAND_FILL
	if innslag["signert"]:
		var stempelplass := Control.new()
		stempelplass.custom_minimum_size = Vector2(146.0, 44.0)
		valg.add_child(stempelplass)
		var stempel := Stempel.new()
		stempel.skrift = _fet
		stempel.position = Vector2(5, 3)
		stempelplass.add_child(stempel)
	var status := "Vedtatt" if innslag["signert"] else "Behandlet"
	_korttekst(_ark, "%s i %d" % [status, innslag["aar"]], 16, _kursiv, SVAK)
	_korttekst(_ark, alternativ["resultat"], 18, _serif)
	var oppfolginger: Array[String] = []
	for id in _register.ventende:
		var vilkar: Dictionary = _register.saker[id].get("vilkar", {})
		if vilkar.get("etter", vilkar.get("etter_vedtak", "")) == _id:
			oppfolginger.append(id)
	if not oppfolginger.is_empty():
		_korttekst(_ark, "Følg saken videre", 17, _fet, SVAK)
		for id in oppfolginger:
			_kortknapp(_ark, _register.saker[id]["tittel"], aapne.bind("sak", id))
	_kortknapp(_kortbunn, "Tilbake", _gaa_tilbake)


func _vis_vedtak() -> void:
	_overskrift("Vedtak")
	var faner := HBoxContainer.new()
	_ark.add_child(faner)
	_knapp(faner, "Tre", _bytt_tre.bind(true), _viser_tre)
	_knapp(faner, "Journal", _bytt_tre.bind(false), not _viser_tre)
	if _viser_tre:
		var tre := Innovasjonstre.new()
		tre.custom_minimum_size.y = 280
		_ark.add_child(tre)
		tre.sett_vedtak(_register.saker, _register.ventende, _register.journal)
		tre.valgt.connect(func(id: String): aapne("sak", id))
	else:
		var ids := _register.journal.keys()
		ids.reverse()
		var antall := 0
		for id in ids:
			if _register.journal[id]["signert"]:
				_saksknapp(id)
				antall += 1
		if antall == 0:
			Stil.tekst(_ark, "Ingen signerte vedtak i denne runden.", 17, Stil.SVAK)


func _bytt_tre(verdi: bool) -> void:
	_viser_tre = verdi
	_vis()


func _velg(nr: int) -> void:
	_alternativ = nr
	# Kort med bare ett valg arkiveres med ett klikk.
	var sak: Dictionary = _register.saker.get(_id, {})
	if sak.get("valg", []).size() == 1 and not sak["valg"][0].get("signeres", false) \
			and _register.hindring(_modell, _id, sak["valg"][0]) == "":
		_bekreft()
		return
	_vis()
	if _forhandsvisning.get_parent() == _ark:
		_rulle.ensure_control_visible.call_deferred(_forhandsvisning)


func _gaa_tilbake() -> void:
	aapne(_tilbake)


func _bekreft() -> void:
	if _signerer or not _register.velg(_modell, _id, _alternativ):
		return
	var innslag: Dictionary = _register.journal[_id]
	if innslag["signert"]:
		_signerer = true
		for knapp in _kortknapper:
			knapp.disabled = true
		_kortknapper.back().text = "Signerer"
		var signatur := Signatur.new()
		_signaturplass.add_child(signatur)
		_signaturplass.show()
		_plasser.call_deferred()
		await get_tree().process_frame
		signatur.play()
		await signatur.finished
		_signerer = false
	_register.oppdater(_modell)
	utfort.emit()
	# Har saken bare én oppfølging, går vi rett til den.
	var oppfolginger: Array = []
	for id in _register.ventende:
		var vilkar: Dictionary = _register.saker[id].get("vilkar", {})
		if vilkar.get("etter", vilkar.get("etter_vedtak", "")) == _id:
			oppfolginger.append(id)
	if oppfolginger.size() == 1:
		aapne("sak", oppfolginger[0])
		return
	_vis()


func _input(e: InputEvent) -> void:
	if visible and e.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if not _signerer:
			hide()
