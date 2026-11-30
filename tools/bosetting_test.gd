extends SceneTree
## Sjekker hvem som bor hvor, valgene og den politiske kapitalen:
## godot --headless --path . --script tools/bosetting_test.gd

var feil := 0


func sjekk(sant: bool, hva: String) -> void:
	if not sant:
		feil += 1
		print("FEIL: ", hva)


func ny() -> Bymodell:
	var m := Bymodell.new()
	sjekk(m.last(), "data lastes")
	return m


func _init() -> void:
	var m := ny()
	print("Husleie og arbeidsfolk ved start")
	for s in m.strok:
		print("  %-14s leie %.2f (%s), arbeidsfolk %2d %%, rike %2d %%" % [s["id"], Bosetting.husleie(m, s), Bosetting.leieord(Bosetting.husleie(m, s)),
				roundi((Samfunn.andel_i(m, s, "arbeidere") + Samfunn.andel_i(m, s, "dagarbeidere")) * 100.0),
				roundi((Samfunn.andel_i(m, s, "kjopmenn") + Samfunn.andel_i(m, s, "embetsmenn")) * 100.0)])
	_summer(m, "ved start")

	# Uten spiller skal fordelingen bare flytte seg litt.
	var rolig := ny()
	var fortrengt := ny()
	var vest := ["frogner", "homansbyen", "majorstuen", "fagerborg"]
	for p in 6:
		_pynt(fortrengt, vest)
		rolig.neste_periode()
		fortrengt.neste_periode()
		_summer(rolig, "uten spiller %d" % rolig.aar())
		_summer(fortrengt, "med pynt %d" % fortrengt.aar())
		if not fortrengt.rapport["fortrengt"].is_empty():
			print("  %d fortrengt: %s" % [fortrengt.aar(), fortrengt.rapport["fortrengt"]])
	var a := _arbeidsfolk(rolig, vest)
	var b := _arbeidsfolk(fortrengt, vest)
	print("Arbeidsfolk i vest 1899: uten spiller %d, med parker og sporvei %d" % [a, b])
	sjekk(b < a, "pynt i vest skal presse arbeidsfolk ut")

	# Arbeiderboliger gir lav husleie.
	var bolig := ny()
	bolig.kroner = 100000
	var s := bolig.strok_med_id("gronland")
	Innovasjon.ta_i_bruk(bolig, "byggeforskrifter")
	Innovasjon.ta_i_bruk(bolig, "arbeiderboliger")
	bolig.neste_periode()
	var leie_for := Bosetting.husleie(bolig, s)
	var leie_leiegard := _leie_med(bolig, s, "leiegard")
	var leie_arbeider := _leie_med(bolig, s, "arbeiderbolig")
	print("Grønland: leie %.3f, med fire leiegårder %.3f, med fire arbeiderboliger %.3f" % [leie_for, leie_leiegard, leie_arbeider])
	sjekk(leie_arbeider < leie_leiegard, "arbeiderboliger gir lavere leie enn leiegårder")

	_politikk()
	print("Bosettingstest ferdig, %d feil" % feil)
	quit(1 if feil > 0 else 0)


func _leie_med(m: Bymodell, s: Dictionary, type: String) -> float:
	var kopi: Array = s["tomter"].duplicate(true)
	var n := 0
	for t in s["tomter"]:
		if n < 4 and t["bygg"] != "lokke" and t["bygg"] != "park":
			t["bygg"] = type
			n += 1
	m.beregn()
	var leie := Bosetting.husleie(m, s)
	s["tomter"] = kopi
	m.beregn()
	return leie


func _pynt(m: Bymodell, ider: Array) -> void:
	m.kroner += 1500
	for id in ["brolegging", "hestesporvei", "vann_avlop"]:
		if Innovasjon.status(m, id) == "mulig":
			Innovasjon.ta_i_bruk(m, id)
	for id in ider:
		var s := m.strok_med_id(id)
		m.innfor_tiltak(s, "sporvei")
		m.innfor_tiltak(s, "vann")
		for i in 2:
			if not m.ledige_tomter(s).is_empty():
				m.bygg(s, m.ledige_tomter(s)[0], "park")


func _arbeidsfolk(m: Bymodell, ider: Array) -> int:
	var sum := 0.0
	for id in ider:
		var s := m.strok_med_id(id)
		sum += Samfunn.folk_i(m, s, "arbeidere") + Samfunn.folk_i(m, s, "dagarbeidere")
	return roundi(sum)


func _summer(m: Bymodell, hva: String) -> void:
	for s in m.strok:
		var sum := 0.0
		for id in s["grupper"]:
			sjekk(float(s["grupper"][id]) >= 0.0, "negativt antall i %s %s" % [s["id"], hva])
			sum += float(s["grupper"][id])
		sjekk(absf(sum - float(s["folk"])) < 1.0, "gruppene i %s er hele folket %s" % [s["id"], hva])


func _politikk() -> void:
	var m := ny()
	sjekk(m.kapital == int(m.regler_valg["kapital"]["start"]), "startkapital")
	var sum := 0.0
	for p in m.bystyre:
		sum += float(m.bystyre[p])
	sjekk(is_equal_approx(sum, 1.0), "bystyret er hele")
	print("Bystyret 1887: %s, %d av 100 kan stemme" % [m.valg[0]["mandater"], roundi(Politikk.med_stemmerett(m) * 100.0)])
	m.kroner = 100000
	var kost := Politikk.kostnad(m, "innovasjon:byggeforskrifter")
	sjekk(kost > 0, "byggeforskrifter koster kapital")
	var for_ := m.kapital
	Innovasjon.ta_i_bruk(m, "byggeforskrifter")
	sjekk(m.kapital == for_ - kost, "kapitalen trekkes")
	sjekk(Politikk.kostnad(m, "innovasjon:folkeskole") == 0, "folkeskolen er ikke omstridt")
	m.kapital = 0
	var tap := Politikk.fullmaktstap(m, "innovasjon:arbeiderboliger")
	sjekk(tap.has("kjopmenn") and not tap.has("dagarbeidere") or float(tap.get("kjopmenn", 0.0)) > float(tap.get("dagarbeidere", 0.0)), "fullmakt rammer høyres velgere mest")
	Innovasjon.ta_i_bruk(m, "arbeiderboliger")
	sjekk(m.fullmakter == 1 and float(m.fullmaktsminne.get("kjopmenn", 0.0)) < 0.0, "fullmakt gir lojalitetstap")
	print(Politikk.forklaring(m, "bygg:arbeiderbolig"))
	var aar_med_valg: Array = []
	var stemmerett_1887 := Politikk.stemmerett(m, "arbeidere")
	while m.neste_periode():
		if not m.rapport["valg"].is_empty():
			aar_med_valg.append(m.aar())
			print("Valg %d: %s, kapital +%d, %d av 100 kan stemme" % [m.aar(), m.rapport["valg"]["mandater"], m.rapport["valg"]["kapital"], roundi(m.rapport["valg"]["med_stemmerett"] * 100.0)])
		if m.slutt != "" and m.slutt != "fullført":
			break
	print("Valgår: %s, slutt %s %d" % [aar_med_valg, m.slutt, m.aar()])
	sjekk(aar_med_valg.size() >= 1 and aar_med_valg[0] == 1895, "første valg i 1895")
	sjekk(Politikk.stemmerett(m, "arbeidere") > stemmerett_1887, "flere arbeidere får stemmerett")
