class_name Samfunnsvindu
extends Control
## Samfunnet: hvem som reagerer, hvorfor, og hva kommunen kan gjøre.
## Grafene og de rå tallene ligger under "Vis beregning".

signal lukk
signal gaa_til(strok: Dictionary)
signal aapne_sak(id: String)
signal aapne_innovasjon(id: String)

## Hva kommunen kan gjøre med hvert forhold: forklaring, tiltak i strøket og
## innovasjonen som hjelper eller låser opp tiltaket.
const RAAD := {
	"bolig": ["Bygg flere og bedre boliger i strøket, og rydd slummen.", "", "arbeiderboliger"],
	"vann": ["Legg vann og kloakk i strøket.", "vann", "vann_avlop"],
	"luft": ["Anlegg parker, og unngå å samle fabrikkene tett.", "", "tuberkulose"],
	"arbeid": ["Bygg fabrikker der folk bor, eller hjelp folk til arbeid.", "", "arbeidsformidling"],
	"forhold": ["Gi arbeidsfolk et sted å møtes og organisere seg.", "lokale", "motelokaler"],
	"transport": ["Legg sporvei til strøket.", "sporvei", "hestesporvei"],
	"gront": ["Anlegg parker, eller la noen tomter stå åpne.", "", ""],
}

var modell: Bymodell
## Saksregisteret fra Codex, så en klagesak i strøket kan åpnes herfra.
var register: Hendelsesregister
var valgt := "arbeidere"
var _beregning := false

var _tittel: Label
var _liste: VBoxContainer
var _side: VBoxContainer
var _rulle: ScrollContainer
var _uro := Faremaaler.new()
var _tillit := Faremaaler.new()


func sett_opp(bymodell: Bymodell) -> void:
	modell = bymodell
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	var slor := ColorRect.new()
	slor.color = Color(0.08, 0.06, 0.04, 0.82)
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
	topp.add_theme_constant_override("separation", 26)
	alt.add_child(topp)
	_tittel = Stil.tekst(topp, "", 28, Stil.PAPIR, true)
	_tittel.size_flags_horizontal = SIZE_EXPAND_FILL
	for m in [[_uro, "uro"], [_tillit, "tillit"]]:
		var maaler: Faremaaler = m[0]
		maaler.modell = modell
		maaler.slag = m[1]
		topp.add_child(maaler)
	var knapp := Button.new()
	knapp.text = "Lukk"
	knapp.tooltip_text = "Esc"
	knapp.focus_mode = FOCUS_NONE
	knapp.pressed.connect(lukk.emit)
	topp.add_child(knapp)

	var kolonner := HBoxContainer.new()
	kolonner.add_theme_constant_override("separation", 8)
	kolonner.size_flags_vertical = SIZE_EXPAND_FILL
	alt.add_child(kolonner)
	var liste := PanelContainer.new()
	liste.add_theme_stylebox_override("panel", Stil.boks(Stil.PAPIR, Color.TRANSPARENT, 0, 14))
	liste.custom_minimum_size.x = 300
	kolonner.add_child(liste)
	_liste = VBoxContainer.new()
	_liste.add_theme_constant_override("separation", 4)
	liste.add_child(_liste)
	var side := PanelContainer.new()
	side.add_theme_stylebox_override("panel", Stil.boks(Stil.PAPIR, Color.TRANSPARENT, 0, 18))
	side.size_flags_horizontal = SIZE_EXPAND_FILL
	kolonner.add_child(side)
	_rulle = ScrollContainer.new()
	_rulle.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	side.add_child(_rulle)
	_side = VBoxContainer.new()
	_side.size_flags_horizontal = SIZE_EXPAND_FILL
	_side.add_theme_constant_override("separation", 6)
	_rulle.add_child(_side)


func vis(id := "") -> void:
	if id != "" and id != valgt:
		valgt = id
		_beregning = false
	_tittel.text = "Samfunnet i Kristiania, %d" % modell.aar()
	_uro.queue_redraw()
	_tillit.queue_redraw()
	_bygg_liste()
	_bygg_side()
	_rulle.scroll_vertical = 0
	show()


func _tom(boks: Node) -> void:
	for barn in boks.get_children():
		boks.remove_child(barn)
		barn.queue_free()


func _forrige(id: String, felt: String) -> float:
	var h: Array = modell.historie
	return h[maxi(0, h.size() - 2)]["grupper"][id][felt]


func _stemning(id: String) -> Array:
	var loj: float = modell.stemning[id]["lojalitet"]
	var ord := Samfunn.stemningsord(loj).capitalize()
	var endring := loj - _forrige(id, "lojalitet")
	if endring <= -2.0:
		ord += ", synkende"
	elif endring >= 2.0:
		ord += ", stigende"
	return [ord, Stil.ROD if loj < 45.0 else (Stil.GRONN if loj > 58.0 else Stil.BLEKK)]


# Listen

func _bygg_liste() -> void:
	_tom(_liste)
	Stil.overskrift(_liste, "Gruppene")
	for id in Samfunn.ider(modell):
		_liste.add_child(_listerad(id))


func _listerad(id: String) -> Button:
	var info := Samfunn.info(modell, id)
	var k := Button.new()
	k.focus_mode = FOCUS_NONE
	k.custom_minimum_size.y = 86
	k.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	for tilstand in ["normal", "hover", "pressed"]:
		var farge := Color(Stil.BLEKK, 0.0)
		if id == valgt:
			farge = Stil.PAPIR_MORK
		elif tilstand != "normal":
			farge = Color(Stil.BLEKK, 0.07)
		k.add_theme_stylebox_override(tilstand, Stil.boks(farge, Stil.BLEKK if id == valgt else Color(Stil.BLEKK, 0.2), 2 if id == valgt else 1, 4))
	k.pressed.connect(func(): vis(id))
	var rad := HBoxContainer.new()
	rad.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	rad.offset_left = 6
	rad.offset_top = 5
	rad.offset_bottom = -5
	rad.offset_right = -6
	rad.add_theme_constant_override("separation", 10)
	rad.mouse_filter = MOUSE_FILTER_IGNORE
	k.add_child(rad)
	var bilde := TextureRect.new()
	bilde.texture = Stil.bilde(id)
	bilde.custom_minimum_size = Vector2(104, 70)
	bilde.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bilde.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bilde.size_flags_vertical = SIZE_SHRINK_CENTER
	bilde.mouse_filter = MOUSE_FILTER_IGNORE
	rad.add_child(bilde)
	var tekster := VBoxContainer.new()
	tekster.add_theme_constant_override("separation", 0)
	tekster.size_flags_horizontal = SIZE_EXPAND_FILL
	tekster.alignment = BoxContainer.ALIGNMENT_CENTER
	tekster.mouse_filter = MOUSE_FILTER_IGNORE
	rad.add_child(tekster)
	Stil.tekst(tekster, info["kort"], 19, Stil.BLEKK, true)
	var stemning := _stemning(id)
	Stil.tekst(tekster, stemning[0], 16, stemning[1])
	return k


# Hovedsiden

func _bygg_side() -> void:
	_tom(_side)
	var info := Samfunn.info(modell, valgt)
	var behov := Samfunn.behov(modell, valgt)

	var topp := HBoxContainer.new()
	topp.add_theme_constant_override("separation", 24)
	_side.add_child(topp)
	var venstre := VBoxContainer.new()
	venstre.custom_minimum_size.x = 380
	venstre.add_theme_constant_override("separation", 6)
	topp.add_child(venstre)
	var bilde := TextureRect.new()
	bilde.texture = Stil.bilde(valgt)
	bilde.custom_minimum_size = Vector2(380, 230)
	bilde.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bilde.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	venstre.add_child(bilde)
	Stil.tekst(venstre, info["navn"], 26, Stil.BLEKK, true, true)
	var stemning := _stemning(valgt)
	Stil.tekst(venstre, stemning[0], 20, stemning[1], true)
	Stil.tekst(venstre, info["om"], 16, Stil.BLEKK, false, true)
	var luft := Control.new()
	luft.custom_minimum_size.y = 6
	venstre.add_child(luft)
	Stil.overskrift(venstre, "Antall og stemmer")
	var folk := Samfunn.folkeandel(modell, valgt)
	var stemmer := Samfunn.stemmeandel(modell, valgt)
	venstre.add_child(Andelsstolper.new(folk, stemmer))
	var gap := folk - stemmer
	Stil.tekst(venstre, "Mange, men lite å si i bystyret. Misnøye blir lettere til radikalisme." if gap > 0.05 else (
			"Mer å si i bystyret enn antallet tilsier. Lojaliteten deres teller mye for tilliten." if gap < -0.05 else
			"Stemmene svarer omtrent til antallet."), 15, Stil.SVAK, false, true)

	var hoyre := VBoxContainer.new()
	hoyre.size_flags_horizontal = SIZE_EXPAND_FILL
	hoyre.add_theme_constant_override("separation", 8)
	topp.add_child(hoyre)
	_problemet(hoyre, behov)
	_fare(hoyre)

	var bryter := Button.new()
	bryter.text = "Skjul beregning" if _beregning else "Vis beregning"
	bryter.focus_mode = FOCUS_NONE
	bryter.size_flags_horizontal = SIZE_SHRINK_BEGIN
	bryter.add_theme_font_size_override("font_size", 16)
	bryter.tooltip_text = "Lojalitet, radikalisme og bevissthet som tall, utviklingen over tid og hvor mye hvert forhold teller."
	bryter.pressed.connect(func():
		_beregning = not _beregning
		var rulling := _rulle.scroll_vertical
		_bygg_side()
		if _beregning:
			await get_tree().process_frame
			_rulle.scroll_vertical = rulling + 300)
	var luft2 := Control.new()
	luft2.custom_minimum_size.y = 8
	_side.add_child(luft2)
	_side.add_child(bryter)
	if _beregning:
		_bygg_beregning(behov)


## Det største problemet, hvor det er verst, og hva kommunen kan gjøre.
func _problemet(forelder: Control, behov: Array) -> void:
	var verst: Dictionary = behov[0]
	var s: Dictionary = verst["verst"]
	Stil.tekst(forelder, "DET STØRSTE PROBLEMET", 14, Stil.SVAK, true)
	Stil.tekst(forelder, "%s er det største problemet, særlig %s %s." % [verst["navn"], _paa(s["navn"]), s["navn"]], 27, Stil.BLEKK, true, true)
	Stil.tekst(forelder, "Nest etter kommer %s og %s." % [str(behov[1]["navn"]).to_lower(), str(behov[2]["navn"]).to_lower()], 16, Stil.SVAK, false, true)
	var grunn := _misnoye()
	if grunn != "":
		Stil.tekst(forelder, "Misnøyen kommer mest av at %s." % grunn, 18, Stil.ROD, true, true)

	var raad: Array = RAAD[verst["id"]]
	var luft := Control.new()
	luft.custom_minimum_size.y = 4
	forelder.add_child(luft)
	Stil.tekst(forelder, "HVA KOMMUNEN KAN GJØRE", 14, Stil.SVAK, true)
	var tiltak: String = raad[1]
	var tekst: String = raad[0]
	if tiltak != "" and s["tiltak"].has(tiltak):
		tekst = "%s har allerede fått %s. Se etter andre grep." % [s["navn"], str(modell.tiltaksvalg(tiltak)["navn"]).to_lower()]
	Stil.tekst(forelder, tekst, 18, Stil.BLEKK, false, true)
	var knapper := HFlowContainer.new()
	knapper.add_theme_constant_override("h_separation", 8)
	knapper.add_theme_constant_override("v_separation", 6)
	forelder.add_child(knapper)
	_knapp(knapper, "Åpne %s" % s["navn"], func(): gaa_til.emit(s), true)
	if register != null:
		var sak_id := register.i_strok(s["id"])
		if sak_id != "":
			_knapp(knapper, "Åpne klagesaken", func(): aapne_sak.emit(sak_id))
	var inno: String = raad[2]
	if inno != "" and not modell.innovasjoner.has(inno):
		_knapp(knapper, "Innovasjon: %s" % Innovasjon.navn(modell, inno), func(): aapne_innovasjon.emit(inno))


## Det leddet som trekker lojaliteten mest ned, skrevet som en setning.
func _misnoye() -> String:
	var ord := {
		"Bedre eller verre": "livet er blitt verre enn de er vant til",
		"Livskvaliteten mot": "livskvaliteten er lavere enn det de godtar",
		"Arbeidsledighet": "mange er uten arbeid",
		"Folk i gruppen": "mange av dem bor i slum",
		"Slum og smittefare": "slummen i byen gir smittefare",
		"Innovasjoner": "de misliker noe kommunen har innført",
	}
	var deler: Dictionary = Samfunn.lojalitetsmaal(modell, valgt)["deler"]
	var verst := ""
	var minst := -3.0
	for navn in deler:
		if navn != "Utgangspunkt" and float(deler[navn]) < minst:
			minst = deler[navn]
			verst = navn
	# Hendelser trekker lojaliteten direkte og står ikke i målet.
	if valgt == "kjopmenn" and modell.streik and modell.stemning[valgt]["lojalitet"] < 45.0:
		return "arbeiderne streiker og fabrikkene står"
	for m in modell.rapport.get("meldinger", []):
		if m["id"] in ["sykdom", "brann"] and modell.stemning[valgt]["lojalitet"] < 45.0 and verst == "":
			return str(m["tittel"]).to_lower().replace("sykdom i", "sykdom har rammet").replace("brann i", "brann har rammet")
	for start in ord:
		if verst.begins_with(start):
			return ord[start]
	return ""


static func _paa(strok: String) -> String:
	return "i" if strok in ["Kvadraturen", "Vika", "Majorstuen", "Fagerborg", "Homansbyen", "Frogner"] else "på"


func _fare(forelder: Control) -> void:
	var luft := Control.new()
	luft.custom_minimum_size.y = 6
	forelder.add_child(luft)
	Stil.tekst(forelder, "DETTE KAN DE FINNE PÅ", 14, Stil.SVAK, true)
	var noe := false
	for t in Samfunn.trusler(modell, valgt):
		if not (t["aktiv"] or t["naer"]):
			continue
		noe = true
		var e := Stil.tekst(forelder, "%s, %s" % [t["navn"], "skjer nå" if t["aktiv"] else "nær"], 18, Stil.ROD, true)
		e.tooltip_text = t["vilkar"]
		e.mouse_filter = MOUSE_FILTER_PASS
	if not noe:
		Stil.tekst(forelder, "Ingen fare akkurat nå.", 18, Stil.GRONN)


func _knapp(forelder: Control, tekst: String, gjor: Callable, viktig := false) -> void:
	var k := Button.new()
	k.text = tekst
	k.focus_mode = FOCUS_NONE
	k.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	k.add_theme_font_size_override("font_size", 16)
	if viktig:
		k.add_theme_font_override("font", Stil.fet())
	k.pressed.connect(gjor)
	forelder.add_child(k)


# Beregningen

func _bygg_beregning(behov: Array) -> void:
	var st: Dictionary = modell.stemning[valgt]
	var tap: Dictionary = modell.regler_samfunn["tap"]
	var kolonner := HBoxContainer.new()
	kolonner.add_theme_constant_override("separation", 28)
	_side.add_child(kolonner)
	var venstre := VBoxContainer.new()
	venstre.size_flags_horizontal = SIZE_EXPAND_FILL
	venstre.add_theme_constant_override("separation", 3)
	kolonner.add_child(venstre)
	var hoyre := VBoxContainer.new()
	hoyre.size_flags_horizontal = SIZE_EXPAND_FILL
	hoyre.add_theme_constant_override("separation", 3)
	kolonner.add_child(hoyre)

	var maal := Samfunn.lojalitetsmaal(modell, valgt)
	var motstand := Samfunn.motstand(st)
	Stil.overskrift(venstre, "Tilstand", "tynn strek er forrige periode")
	var tips := "Hvor mye gruppen støtter deg. Beveger seg halve veien mot målet hver periode.\n\nMålet nå er %d:" % roundi(maal["maal"])
	for navn in maal["deler"]:
		tips += "\n%s: %+d" % [navn, roundi(maal["deler"][navn])]
	_skala(venstre, "Lojalitet", st["lojalitet"], _forrige(valgt, "lojalitet"), 45.0, "urolig", false, tips)
	_skala(venstre, "Politisk bevissthet", st["bevissthet"], _forrige(valgt, "bevissthet"), -1.0, "", true,
			"Hvor godt gruppen ser sine felles interesser.\nVokser sakte, raskere med slum og møtelokaler.")
	var streik := float(modell.regler_samfunn["hendelser"]["streik"]["radikalisme"]) if valgt == "arbeidere" else -1.0
	_skala(venstre, "Radikalisme", st["radikalisme"], _forrige(valgt, "radikalisme"), streik, "streik", true,
			"Kampvilje. Vokser når lojaliteten er under 50, raskere med høy bevissthet og få stemmer.\nBlir først motstand når lojaliteten er under 50. Motstanden nå er %d av 100." % roundi(motstand))
	_skala(venstre, "Livskvalitet", Samfunn.livskvalitet(modell, valgt), _forrige(valgt, "livskvalitet"), float(Samfunn.info(modell, valgt)["terskel"]), "godtar", false,
			"Snittet der gruppen bor. De er vant til %d." % roundi(st["forventning"]))
	Stil.tekst(venstre, "Lojaliteten trekkes mot %d. Hold over lojaliteten for å se hva som drar." % roundi(maal["maal"]), 14, Stil.SVAK, false, true)

	Stil.overskrift(venstre, "Utviklingen", "opprør ved uro %d, mistillit under %d" % [tap["uro_grense"], tap["tillit_grense"]])
	var lojalitet: Array = []
	var radikalisme: Array = []
	var aar: Array = []
	for h in modell.historie:
		aar.append(h["aar"])
		lojalitet.append(h["grupper"][valgt]["lojalitet"])
		radikalisme.append(h["grupper"][valgt]["radikalisme"])
	var graf := Utvikling.new()
	venstre.add_child(graf)
	graf.sett([{"navn": "Lojalitet", "farge": Stil.LOJALITET, "verdier": lojalitet},
			{"navn": "Radikalisme", "farge": Stil.RADIKALISME, "verdier": radikalisme}], aar,
			int(modell.oppsett["start_aar"]), int(modell.oppsett["start_aar"]) + modell.siste_periode * int(modell.oppsett["aar_per_periode"]))

	Stil.overskrift(hoyre, "Hva livskvaliteten består av")
	var diagram := Behovsdiagram.new()
	hoyre.add_child(diagram)
	diagram.sett(behov)
	Stil.overskrift(hoyre, "Hvor de bor")
	var kart := Minikart.new()
	hoyre.add_child(kart)
	kart.sett(modell, valgt)
	kart.strok_valgt.connect(gaa_til.emit)


func _skala(forelder: Control, navn: String, verdi: float, forrige: float, grense: float, merke: String, over: bool, tips: String) -> void:
	var s := Tilstandsskala.new()
	forelder.add_child(s)
	s.sett(navn, verdi, forrige, grense, merke, over, tips)


func _unhandled_key_input(e: InputEvent) -> void:
	if visible and e.is_pressed() and e.is_action("ui_cancel"):
		lukk.emit()
		get_viewport().set_input_as_handled()
