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
	alt.add_theme_constant_override("separation", 10)
	ark.add_child(alt)

	var tekst: Array = TEKSTER[modell.slutt]
	Stil.tekst(alt, "Kristiania, %d" % modell.aar(), 17, Stil.SVAK)
	Stil.tekst(alt, tekst[0], 40, Stil.BLEKK if modell.slutt == "fullført" else Stil.ROD, true)
	Stil.tekst(alt, tekst[1], 19, Stil.BLEKK, false, true)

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
		bilde.custom_minimum_size = Vector2(200, 133)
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
	graf.custom_minimum_size.y = 140

	var viktige: Array = []
	for h in modell.historie:
		if not h["hendelser"].is_empty():
			viktige.append("%d: %s" % [h["aar"], ", ".join(h["hendelser"])])
	if not viktige.is_empty():
		var linjer := Stil.tekst(alt, "\n".join(viktige.slice(maxi(0, viktige.size() - 4))), 15, Stil.BLEKK, false, true)
		linjer.tooltip_text = "\n".join(viktige)
		linjer.mouse_filter = MOUSE_FILTER_PASS

	var bunn := HBoxContainer.new()
	bunn.add_theme_constant_override("separation", 12)
	alt.add_child(bunn)
	var merk := Stil.tekst(bunn, "Foreløpig tekst. Spillet gir borgermesteren mer makt enn en ordfører hadde.", 14, Stil.SVAK)
	merk.size_flags_horizontal = SIZE_EXPAND_FILL
	for valg in [["Se byen", se_byen], ["Spill på nytt", paa_nytt]]:
		var k := Button.new()
		k.text = valg[0]
		k.focus_mode = FOCUS_NONE
		var signalet: Signal = valg[1]
		k.pressed.connect(func(): signalet.emit())
		bunn.add_child(k)
	show()
