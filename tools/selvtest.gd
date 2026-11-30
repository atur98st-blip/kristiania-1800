extends SceneTree
## Sjekker reglene og lar noen enkle spillere spille hele perioden:
## godot --headless --path . --script tools/selvtest.gd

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
	_regler()
	_innovasjonene()
	_slum()
	_tap()
	var utfall := {}
	for navn in ["ingenting", "boliger", "fabrikker", "vest", "blandet"]:
		utfall[navn] = _spill(navn)
	sjekk(utfall["ingenting"] != "fullført", "den som ingenting gjør, skal tape")
	sjekk(utfall["vest"] != "fullført", "den som bare pynter i vest, skal tape")
	sjekk(utfall["blandet"] == "fullført", "en gjennomtenkt spiller skal kunne klare seg")
	_billige_seire()
	print("Selvtest ferdig, %d feil" % feil)
	quit(1 if feil > 0 else 0)


func _regler() -> void:
	var m := ny()
	sjekk(m.kroner == 1000, "start med 1000 kr")
	for g in m.regler_lk["grupper"]:
		var sum := 0.0
		for id in g["vekter"]:
			sum += float(g["vekter"][id])
		sjekk(is_equal_approx(sum, 1.0), "vektene for %s summerer til 1" % g["id"])
		sjekk(m.regler_samfunn["grupper"].has(g["id"]), "%s mangler i samfunn.json" % g["id"])
	for bydel in m.regler_samfunn["fordeling"]:
		var sum := 0.0
		for v in m.regler_samfunn["fordeling"][bydel].values():
			sum += float(v)
		sjekk(is_equal_approx(sum, 1.0), "fordelingen i %s summerer til 1" % bydel)
	var folk := 0.0
	var andeler := 0.0
	var stemmer := 0.0
	for id in Samfunn.ider(m):
		folk += Samfunn.folk(m, id)
		andeler += Samfunn.folkeandel(m, id)
		stemmer += Samfunn.stemmeandel(m, id)
		print("%s: %d prosent av folket, %d prosent av stemmene, livskvalitet %.0f" % [
				id, roundi(Samfunn.folkeandel(m, id) * 100.0), roundi(Samfunn.stemmeandel(m, id) * 100.0), Samfunn.livskvalitet(m, id)])
	sjekk(absf(folk - Befolkning.folk_totalt(m)) < 1.0, "gruppene er hele folket")
	sjekk(is_equal_approx(andeler, 1.0) and is_equal_approx(stemmer, 1.0), "andelene summerer til 1")
	var eksempel := {"bolig": 35, "vann": 30, "luft": 40, "arbeid": 80, "forhold": 40, "transport": 30, "gront": 20}
	sjekk(roundi(Livskvalitet.samlet(m, eksempel, m.gruppe("arbeidere"))) == 44, "eksempelet gir arbeidere 44")
	sjekk(roundi(Livskvalitet.samlet(m, eksempel, m.gruppe("kjopmenn"))) == 32, "eksempelet gir kjøpmenn 32")
	for s in m.strok:
		sjekk(s["tomter"].size() >= 5, "%s har for få tomter" % s["id"])
		for id in s["forhold"]:
			sjekk(s["forhold"][id] >= 5.0 and s["forhold"][id] <= 95.0, "%s %s utenfor 5 til 95" % [s["id"], id])
	var s := m.strok_med_id("toyen")
	var for_vann: float = s["forhold"]["vann"]
	sjekk(not m.innfor_tiltak(s, "vann"), "vann krever innovasjonen først")
	sjekk(Innovasjon.ta_i_bruk(m, "vann_avlop"), "vann og avløp kan tas i bruk straks")
	m.kroner = 1000
	for_vann = s["forhold"]["vann"]
	sjekk(m.innfor_tiltak(s, "vann"), "kan legge vann")
	sjekk(s["forhold"]["vann"] > for_vann, "vann og kloakk bedrer vannet")
	sjekk(not m.innfor_tiltak(s, "vann"), "samme tiltak to ganger går ikke")
	var for_luft: float = s["forhold"]["luft"]
	var for_arbeid: float = s["forhold"]["arbeid"]
	sjekk(m.bygg(s, m.ledige_tomter(s)[0], "fabrikk"), "kan bygge fabrikk")
	sjekk(s["forhold"]["luft"] < for_luft, "fabrikken gir dårligere luft")
	sjekk(s["forhold"]["arbeid"] > for_arbeid, "fabrikken gir mer arbeid")


func _innovasjonene() -> void:
	var m := ny()
	var ider := {}
	var kategorier := {}
	for i in m.regler_inno["innovasjoner"]:
		ider[i["id"]] = i
		kategorier[i["kategori"]] = kategorier.get(i["kategori"], 0) + 1
	sjekk(ider.size() == 20 and kategorier.size() == 5, "tjue innovasjoner i fem kategorier")
	for id in ider:
		sjekk(not Stil.kilde(id).is_empty(), "%s har kreditering" % id)
		sjekk(ResourceLoader.exists("res://art/innovasjoner/%s.jpg" % id), "%s har bilde" % id)
		for krav in ider[id]["krever"]:
			sjekk(ider.has(krav) and int(ider[krav]["trinn"]) <= int(ider[id]["trinn"]), "%s krever noe tidligere" % id)
		for opp in ider[id]["virkning"].get("laaser_opp", []):
			sjekk(not m.byggvalg(opp).is_empty() or not m.tiltaksvalg(opp).is_empty(), "%s låser opp noe som finnes" % id)
	var forstad: Array = ider["forstadsbane"]["krever"]
	sjekk(forstad.has("elektrisk_trikk") and forstad.has("arbeiderboliger"), "forstadsbanen krever både transport og bygg")
	var s := m.strok_med_id("toyen")
	m.kroner = 100000
	sjekk(not m.innfor_tiltak(s, "sporvei"), "sporvei krever innovasjon")
	sjekk(not Innovasjon.ta_i_bruk(m, "hestesporvei"), "hestesporvei krever brolegging")
	sjekk(Innovasjon.ta_i_bruk(m, "brolegging"), "brolegging virker straks")
	sjekk(m.innovasjoner.has("brolegging"), "brolegging er tatt i bruk")
	var penger := m.kroner
	sjekk(Innovasjon.ta_i_bruk(m, "hestesporvei"), "kan betale for hestesporvei")
	sjekk(m.kroner == penger - 200, "prisen trekkes")
	sjekk(Innovasjon.status(m, "hestesporvei") == "paa_vei", "hestesporveien tar en periode")
	sjekk(not m.innfor_tiltak(s, "sporvei"), "ikke før den er klar")
	sjekk(not Innovasjon.ta_i_bruk(m, "hestesporvei"), "kan ikke betale to ganger")
	m.neste_periode()
	sjekk(m.rapport["klare"].has("Hestesporvei"), "varsles når den er klar")
	sjekk(m.innfor_tiltak(s, "sporvei"), "nå kan sporvei legges")
	for id in ider:
		m.innovasjoner[id] = true
	m.beregn()
	sjekk(Befolkning.plass(m, "leiegard") > int(m.regler_folk["plass_per_kvartal"]["leiegard"]), "moderne leiegårder rommer flere")
	sjekk(Innovasjon.sum(m, "brannvern") > 0.0, "brannvesenet virker")
	var tomt: Dictionary = m.ledige_tomter(s)[0]
	sjekk(m.bygg(s, tomt, "hageby"), "hageby kan bygges når den er låst opp")


func _slum() -> void:
	var m := ny()
	while Befolkning.slumkvartaler(m) == 0 and m.neste_periode():
		pass
	sjekk(Befolkning.slumkvartaler(m) > 0, "slum vokser fram uten bygging")
	print("Første slum i %d" % m.aar())
	for s in m.strok:
		if m.slumtomter(s).is_empty():
			continue
		var tomt: Dictionary = m.slumtomter(s)[0]
		m.kroner = 50
		sjekk(not m.rydd(s, tomt), "rydding koster penger")
		m.kroner = 1000
		sjekk(not m.bygg(s, tomt, "leiegard"), "kan ikke bygge oppå slum")
		var for_plass := Befolkning.kapasitet(m, s)
		sjekk(m.rydd(s, tomt), "kan rydde")
		sjekk(Befolkning.kapasitet(m, s) < for_plass, "rydding tar bort plass")
		var pris := m.byggepris(s, "leiegard")
		sjekk(m.bygg(s, tomt, "leiegard"), "kan bygge samme periode")
		sjekk(m.kroner == 1000 - m.ryddepris() - pris, "prisen for rydding og bygg")
		break


func _tap() -> void:
	var m := ny()
	m.periode = 3
	for id in Samfunn.ider(m):
		m.stemning[id]["lojalitet"] = 10.0
		m.stemning[id]["radikalisme"] = 95.0
	var forste := Samfunn.sjekk_tap(m)
	sjekk(forste.size() >= 1 and m.slutt == "", "første gang gis bare et varsel")
	Samfunn.sjekk_tap(m)
	sjekk(m.slutt != "", "andre gang er det slutt")
	sjekk(not m.neste_periode(), "ingen perioder etter slutten")
	var rolig := Samfunn.motstand({"radikalisme": 80.0, "lojalitet": 60.0})
	sjekk(rolig == 0.0, "radikalisme blir ikke motstand når lojaliteten er over 50")


func _spill(navn: String) -> String:
	var m := ny()
	var linjer := ""
	while true:
		if navn != "ingenting":
			_trekk(m, navn)
		var for_kroner := m.kroner
		var inn := m.inntekt()
		if not m.neste_periode():
			break
		sjekk(m.kroner == for_kroner + inn, "inntekten stemmer")
		var st := ""
		for id in Samfunn.ider(m):
			st += " %2.0f/%2.0f/%2.0f" % [Samfunn.livskvalitet(m, id), m.stemning[id]["lojalitet"], m.stemning[id]["radikalisme"]]
		linjer += "\n  %d: slum %2d, uro %2.0f, tillit %2.0f, inn %4d |%s | %s" % [
				m.aar(), Befolkning.slumkvartaler(m), Samfunn.uro(m), Samfunn.tillit(m), inn, st,
				", ".join(m.rapport["meldinger"].map(func(x): return x["id"]))]
		if m.slutt != "":
			break
	print("Spiller: %s, utfall: %s i %d%s" % [navn, m.slutt, m.aar(), linjer])
	return m.slutt


## Funnet i balansetesten: noen få billige innovasjoner i 1887 og så ingenting
## skal ikke holde til 1911. Og ingen skal tape ved overgangen til 1911.
func _billige_seire() -> void:
	for sett in [["byggeforskrifter", "folkeskole"], ["folkeskole", "motelokaler", "arbeidsformidling", "bystyremoter"]]:
		var m := ny()
		while true:
			_forsk(m, sett, 0)
			if not m.neste_periode():
				break
		sjekk(m.slutt != "fullført", "billig sett uten kart skal tape: %s" % ", ".join(sett))
	var m := ny()
	m.periode = m.siste_periode - 1
	for id in Samfunn.ider(m):
		m.stemning[id]["lojalitet"] = 10.0
		m.stemning[id]["radikalisme"] = 95.0
	m.varsler["opprør"] = m.periode
	m.periode = m.siste_periode
	Samfunn.sjekk_tap(m)
	sjekk(m.slutt == "fullført" and m.paa_randen, "ingen taper ved overgangen til 1911")


func _forsk(m: Bymodell, ider: Array, spar: int) -> void:
	for id in ider:
		if Innovasjon.status(m, id) == "mulig" and m.kroner >= int(Innovasjon.finn(m, id)["pris"]) + spar:
			Innovasjon.ta_i_bruk(m, id)


func _trekk(m: Bymodell, navn: String) -> void:
	match navn:
		"boliger":
			_forsk(m, ["byggeforskrifter", "vann_avlop", "arbeiderboliger"], 200)
			_boliger(m, 0)
		"fabrikker":
			for i in 10:
				_bygg_i_verste(m, "fabrikk", "arbeid", 300)
		"vest":
			_forsk(m, ["brolegging", "hestesporvei", "vann_avlop"], 0)
			for s in m.strok:
				if s["bydel"] != "vest":
					continue
				m.innfor_tiltak(s, "sporvei")
				m.innfor_tiltak(s, "vann")
				while m.kroner >= 100 and not m.ledige_tomter(s).is_empty():
					m.bygg(s, m.ledige_tomter(s)[0], "park")
		"blandet":
			_blandet(m)


## En spiller som holder arbeid, vann, boliger og de mest misfornøyde i orden.
func _blandet(m: Bymodell) -> void:
	_forsk(m, ["vann_avlop", "distriktslege", "folkeskole", "brolegging", "byggeforskrifter"], 250)
	_forsk(m, ["brannvesen", "arbeiderboliger", "motelokaler", "arbeidsformidling", "hestesporvei", "badeanstalt", "bystyremoter"], 350)
	_forsk(m, ["elektrisitetsverk", "elektrisk_trikk", "tuberkulose"], 600)
	for i in 2:
		if Befolkning.sysselsetting(m) < 0.95:
			_bygg_i_verste(m, "fabrikk", "arbeid", 300)
	var verst := _verste(m, "vann", func(s): return not s["tiltak"].has("vann") and Befolkning.er_tilflytterstrok(m, s))
	if not verst.is_empty() and m.kroner > 450:
		m.innfor_tiltak(verst, "vann")
	_boliger(m, 150 if Samfunn.tillit(m) < 50.0 else 0)
	if Samfunn.tillit(m) < 50.0:
		for s in m.strok:
			if s["bydel"] == "vest" or s["bydel"] == "sentrum":
				if m.kroner >= 200 and not s["tiltak"].has("sporvei"):
					m.innfor_tiltak(s, "sporvei")
				if m.kroner >= 100 and not m.ledige_tomter(s).is_empty():
					m.bygg(s, m.ledige_tomter(s)[0], "park")
	if m.kroner > 600:
		var svak := _verste(m, "vann", func(s): return not s["tiltak"].has("vann"))
		if not svak.is_empty():
			m.innfor_tiltak(svak, "vann")
		var langt := _verste(m, "transport", func(s): return not s["tiltak"].has("sporvei"))
		if not langt.is_empty():
			m.innfor_tiltak(langt, "sporvei")


func _boliger(m: Bymodell, spar: int) -> void:
	for forsok in 60:
		var fordelt := Befolkning.fordeling(m, Befolkning.tilflytting_neste(m))
		var best: Dictionary = {}
		var mest := 0
		for s in m.strok:
			var mangler := Befolkning.mangler(m, s, fordelt)
			var mulig := not m.ledige_tomter(s).is_empty() or (not m.slumtomter(s).is_empty() and m.kroner >= 140)
			if mangler > mest and mulig:
				best = s
				mest = mangler
		if best.is_empty() or m.kroner < 80 + spar:
			break
		if m.ledige_tomter(best).is_empty():
			m.rydd(best, m.slumtomter(best)[0])
		var type := "leiegard" if m.kroner >= 200 else "trehus"
		if m.innovasjoner.has("arbeiderboliger") and m.kroner >= 180:
			type = "arbeiderbolig"
		if not m.ledige_tomter(best).is_empty():
			m.bygg(best, m.ledige_tomter(best)[0], type)
	for s in m.strok:
		while m.kroner >= m.ryddepris() + m.byggepris(s, "leiegard") + spar and not m.slumtomter(s).is_empty():
			var tomt: Dictionary = m.slumtomter(s)[0]
			m.rydd(s, tomt)
			m.bygg(s, tomt, "leiegard")


func _verste(m: Bymodell, forhold: String, krav: Callable) -> Dictionary:
	var verst: Dictionary = {}
	for s in m.strok:
		if krav.call(s):
			if verst.is_empty() or s["forhold"][forhold] < verst["forhold"][forhold]:
				verst = s
	return verst


func _bygg_i_verste(m: Bymodell, type: String, forhold: String, pris: int) -> void:
	if m.kroner < pris:
		return
	var s := _verste(m, forhold, func(x): return Befolkning.er_tilflytterstrok(m, x) and not m.ledige_tomter(x).is_empty())
	if not s.is_empty():
		m.bygg(s, m.ledige_tomter(s)[0], type)
