class_name Sluttvindu
extends Control
## Siden spilleren får når tiden er over, enten fordi det gikk galt eller fordi
## 1911 er nådd. Tekstene er foreløpige: epilogen skal skrives av lærer
## (spilldesignet avsnitt 18).

signal se_byen
signal paa_nytt

const TEKSTER := {
	"opprør": ["Opprør i Kristiania",
		"Gatene er fulle. De som har minst å si i bystyret, har sluttet å vente på det. Myndighetene tar over styringen av byen, og du må gå."],
	"mistillit": ["Bystyret har vist deg døra",
		"De som har stemmerett, har mistet tilliten til deg. Bystyret samarbeider ikke lenger, og du må gå av."],
	"fullført": ["1911, tiden din er over",
		"Du har styrt Kristiania gjennom vekst og krakk, og holdt deg i stolen til siste dag. Spørsmålet er hvem byen ble god for."],
}

var modell: Bymodell


func sett_opp(bymodell: Bymodell) -> void:
	modell = bymodell
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP


func vis() -> void:
	for barn in get_children():
		remove_child(barn)
		barn.queue_free()
	var slor := ColorRect.new()
	slor.color = Color(0.07, 0.05, 0.03, 0.85)
	slor.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(slor)
	var midt := CenterContainer.new()
	midt.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(midt)
	var ark := PanelContainer.new()
	ark.add_theme_stylebox_override("panel", Stil.boks(Stil.PAPIR, Stil.BLEKK, 3, 30))
	ark.custom_minimum_size = Vector2(1120, 0)
	midt.add_child(ark)
	var alt := VBoxContainer.new()
	alt.add_theme_constant_override("separation", 6)
	ark.add_child(alt)

	var tekst: Array = TEKSTER[modell.slutt].duplicate()
	var skjebne := _skjebne()
	if not skjebne.is_empty():
		tekst[0] = skjebne[0] if modell.slutt == "fullført" else tekst[0]
		tekst[1] = tekst[1] + " " + skjebne[1]
	if modell.paa_randen:
		tekst[0] = "1911, i siste liten"
		tekst[1] = "Du holdt deg i stolen til siste dag, men byen var på randen. Den som overtar etter deg, arver et bystyre uten tålmodighet og gater fulle av misnøye."
	Stil.tekst(alt, "Kristiania, %d" % modell.aar(), 17, Stil.SVAK)
	Stil.tekst(alt, tekst[0], 36, Stil.BLEKK if modell.slutt == "fullført" else Stil.ROD, true)
	Stil.tekst(alt, tekst[1], 19, Stil.BLEKK, false, true)

	var aviser := HBoxContainer.new()
	aviser.add_theme_constant_override("separation", 26)
	alt.add_child(aviser)
	for avis in _aviser():
		var spalte := VBoxContainer.new()
		spalte.size_flags_horizontal = SIZE_EXPAND_FILL
		spalte.add_theme_constant_override("separation", 2)
		aviser.add_child(spalte)
		Stil.tekst(spalte, avis[0], 21, Stil.BLEKK, true)
		var strek := ColorRect.new()
		strek.color = Stil.BLEKK
		strek.custom_minimum_size.y = 2
		spalte.add_child(strek)
		Stil.tekst(spalte, avis[1], 16, Stil.BLEKK, false, true)

	Stil.overskrift(alt, "Slik endte det for gruppene")
	var rad := HBoxContainer.new()
	rad.add_theme_constant_override("separation", 14)
	alt.add_child(rad)
	for id in Samfunn.ider(modell):
		var kolonne := VBoxContainer.new()
		kolonne.add_theme_constant_override("separation", 0)
		kolonne.size_flags_horizontal = SIZE_EXPAND_FILL
		rad.add_child(kolonne)
		var bilde := TextureRect.new()
		bilde.texture = Stil.bilde(id)
		bilde.custom_minimum_size = Vector2(200, 92)
		bilde.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bilde.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		kolonne.add_child(bilde)
		var st: Dictionary = modell.stemning[id]
		Stil.tekst(kolonne, Samfunn.info(modell, id)["kort"], 18, Stil.BLEKK, true)
		Stil.tekst(kolonne, "%s ved slutten" % Samfunn.stemningsord(st["lojalitet"]).capitalize(), 16,
				Stil.ROD if st["lojalitet"] < 45.0 else Stil.BLEKK)
		var start: float = modell.historie[0]["grupper"][id]["livskvalitet"]
		Stil.tekst(kolonne, "Livskvalitet %d, før %d" % [roundi(Samfunn.livskvalitet(modell, id)), roundi(start)], 15, Stil.SVAK)

	Stil.overskrift(alt, "Uro og tillit gjennom tiden")
	var aar: Array = []
	var uro: Array = []
	var tillit: Array = []
	for h in modell.historie:
		aar.append(h["aar"])
		uro.append(h["uro"])
		tillit.append(h["tillit"])
	var graf := Utvikling.new()
	alt.add_child(graf)
	graf.sett([{"navn": "Tillit", "farge": Stil.LOJALITET, "verdier": tillit},
			{"navn": "Uro", "farge": Stil.RADIKALISME, "verdier": uro}], aar,
			int(modell.oppsett["start_aar"]), int(modell.oppsett["start_aar"]) + modell.siste_periode * int(modell.oppsett["aar_per_periode"]))
	graf.custom_minimum_size.y = 110

	var siste: Dictionary = modell.valg[-1]
	var partier: Array = []
	for p in Politikk.sortert(modell, siste["andeler"]):
		partier.append("%s %d" % [Politikk.parti(modell, p)["navn"], int(siste["mandater"][p])])
	var bystyret := "Bystyret etter valget i %d: %s. %d av 100 innbyggere hadde stemmerett." % [siste["aar"], ", ".join(partier), roundi(float(siste["med_stemmerett"]) * 100.0)]
	if modell.fullmakter > 0:
		bystyret += " Du gikk forbi bystyret med fullmakt %d ganger." % modell.fullmakter
	Stil.tekst(alt, bystyret, 15, Stil.BLEKK, false, true)

	var viktige: Array = []
	for h in modell.historie:
		if not h["hendelser"].is_empty():
			viktige.append("%d: %s" % [h["aar"], ", ".join(h["hendelser"])])
	if not viktige.is_empty():
		var linjer := Stil.tekst(alt, "\n".join(viktige.slice(maxi(0, viktige.size() - 2))), 15, Stil.BLEKK, false, true)
		linjer.tooltip_text = "\n".join(viktige)
		linjer.mouse_filter = MOUSE_FILTER_PASS

	var bunn := HBoxContainer.new()
	bunn.add_theme_constant_override("separation", 12)
	alt.add_child(bunn)
	var merk := Stil.tekst(bunn, "Spillet ga deg mer makt enn ordføreren i Kristiania hadde. Bystyret og formannskapet avgjorde det meste, og Aker var en egen kommune til 1948.", 14, Stil.SVAK, false, true)
	merk.size_flags_horizontal = SIZE_EXPAND_FILL
	for valg in [["Se byen", se_byen], ["Spill på nytt", paa_nytt]]:
		var k := Button.new()
		k.text = valg[0]
		k.focus_mode = FOCUS_NONE
		var signalet: Signal = valg[1]
		k.pressed.connect(func(): signalet.emit())
		bunn.add_child(k)
	show()


func _bygg_totalt() -> int:
	var n := 0
	for s in modell.strok:
		for t in s["tomter"]:
			if t["spiller"]:
				n += 1
	return n


## En egen tittel og en setning for spillere som har spilt på en særegen måte.
func _skjebne() -> Array:
	var fabrikker := modell.antall_spillerbygg("fabrikk")
	var parker := modell.antall_spillerbygg("park")
	var bygg := _bygg_totalt()
	var trygg := true
	for h in modell.historie:
		if h["uro"] >= 10.0 or h["tillit"] < 50.0:
			trygg = false
	if bygg == 0 and modell.innovasjoner.is_empty():
		return ["Borgermesteren som ventet", "Du lot byen gå sin gang. Byen gikk."]
	if modell.fullmakter >= 6:
		return ["Fullmaktsborgermesteren", "Du gikk forbi bystyret %d ganger. Byen fikk det du ville, men bystyret glemmer ikke." % modell.fullmakter]
	if modell.kroner > 3000:
		return ["Gnieren i rådhuset", "Kommunekassa har %s kr som aldri ble brukt." % Bymodell.tusen(modell.kroner)]
	if bygg == 0:
		return ["Borgermesteren uten murskje", "Du bygde ikke ett eneste hus. Byen fikk nye anlegg, men det var andre som reiste boligene."]
	if fabrikker >= 10 and fabrikker * 2 >= bygg:
		return ["Fabrikkbyen", "Du reiste %d fabrikker. Byen fikk arbeid og røyk i like store mengder." % fabrikker]
	if parker >= 8 and parker * 2 >= bygg:
		return ["Parkbyen", "Du anla %d parker. Det er pent der folk har råd til å gå tur." % parker]
	if trygg and modell.slutt == "fullført":
		return ["Den trygge hånd", "Uroen holdt seg lav og bystyret sto bak deg hele veien."]
	return []


## Tre aviser leser samme periode på hver sin måte.
## Avisnavnene og linjen deres er VERIFISER (spilldesignet avsnitt 18).
func _aviser() -> Array:
	var st := modell.stemning
	var slum := Befolkning.slumkvartaler(modell)
	var arbeidsfolk := (float(st["arbeidere"]["lojalitet"]) + float(st["dagarbeidere"]["lojalitet"])) / 2.0
	var borgere := (float(st["kjopmenn"]["lojalitet"]) + float(st["embetsmenn"]["lojalitet"])) / 2.0
	var innovasjoner := modell.innovasjoner.size()
	var arbeider_lk := Samfunn.livskvalitet(modell, "arbeidere") - float(modell.historie[0]["grupper"]["arbeidere"]["livskvalitet"])
	var konservativ: String
	if modell.kroner > 1500:
		konservativ = "Borgermesteren etterlater %s kr i kassa. Forsiktig, men pengene var skattebetalernes og skulle vært brukt." % Bymodell.tusen(modell.kroner)
	elif borgere >= 52.0:
		konservativ = "Handelsstanden og embetsstanden har hatt et styre de kunne stole på. Orden i finansene, ro i gatene."
	elif borgere >= 42.0:
		konservativ = "Byens skatteytere har betalt mye og fått lite igjen i sine egne strøk."
	else:
		konservativ = "Borgermesteren har styrt for gatens folk og glemt dem som bærer byens utgifter."
	var liberal: String
	if innovasjoner >= 12:
		liberal = "Med %d nye anlegg og ordninger er Kristiania blitt en moderne hovedstad." % innovasjoner
	elif innovasjoner >= 6:
		liberal = "Byen har tatt flere skritt framover, men mye av det nye kom sent."
	else:
		liberal = "Byen gikk inn i det nye århundret med nesten de samme gatene og det samme vannet som før."
	var arbeiderpresse: String
	if slum >= 10:
		arbeiderpresse = "%d kvartaler med slum står igjen på østkanten. Det er arbeiderne som har betalt for veksten." % slum
	elif arbeidsfolk < 45.0:
		arbeiderpresse = "Arbeidsfolket har fått lite ut av disse årene, og ingen har spurt dem til råds."
	elif arbeider_lk >= 4.0:
		arbeiderpresse = "Selv vi må innrømme at kårene på østkanten er blitt bedre. Men stemmeretten har de rike fortsatt for seg selv."
	else:
		arbeiderpresse = "Arbeiderne har holdt ut, men boligene er like trange og arbeidsdagen like lang."
	return [["Morgenbladet", konservativ], ["Dagbladet", liberal], ["Social-Demokraten", arbeiderpresse]]
