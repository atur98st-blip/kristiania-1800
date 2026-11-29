extends SceneTree
## Sjekker reglene og lar tre enkle spillere spille hele perioden:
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
	_slum()
	for navn in ["ingenting", "boliger", "blandet"]:
		_spill(navn)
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
	var eksempel := {"bolig": 35, "vann": 30, "luft": 40, "arbeid": 80, "forhold": 40, "transport": 30, "gront": 20}
	var arbeidere := Livskvalitet.samlet(m, eksempel, m.gruppe("arbeidere"))
	var kjopmenn := Livskvalitet.samlet(m, eksempel, m.gruppe("kjopmenn"))
	sjekk(roundi(arbeidere) == 44, "eksempelet gir arbeidere 44, fikk %.1f" % arbeidere)
	sjekk(roundi(kjopmenn) == 32, "eksempelet gir kjøpmenn 32, fikk %.1f" % kjopmenn)
	var sum_tap := 0.0
	for verdi in Livskvalitet.tap(m, eksempel, m.gruppe("arbeidere")).values():
		sum_tap += verdi
	sjekk(absf(sum_tap - (100.0 - arbeidere)) < 0.01, "tapene summerer til det som mangler")
	for s in m.strok:
		sjekk(s["tomter"].size() >= 5, "%s har for få tomter" % s["id"])
		sjekk(m.regler_lk["strok"].has(s["id"]), "%s mangler grunntall" % s["id"])
		for id in s["forhold"]:
			sjekk(s["forhold"][id] >= 5.0 and s["forhold"][id] <= 95.0, "%s %s utenfor 5 til 95" % [s["id"], id])
	var s := m.strok_med_id("toyen")
	var for_vann: float = s["forhold"]["vann"]
	sjekk(m.innfor_tiltak(s, "vann"), "kan legge vann")
	sjekk(s["forhold"]["vann"] > for_vann, "vann og kloakk bedrer vannet")
	sjekk(not m.innfor_tiltak(s, "vann"), "samme tiltak to ganger går ikke")
	var for_luft: float = s["forhold"]["luft"]
	var for_arbeid: float = s["forhold"]["arbeid"]
	sjekk(m.bygg(s, m.ledige_tomter(s)[0], "fabrikk"), "kan bygge fabrikk")
	sjekk(s["forhold"]["luft"] < for_luft, "fabrikken gir dårligere luft")
	sjekk(s["forhold"]["arbeid"] > for_arbeid, "fabrikken gir mer arbeid")


func _slum() -> void:
	var m := ny()
	while Befolkning.slumkvartaler(m) == 0 and m.neste_periode():
		pass
	sjekk(Befolkning.slumkvartaler(m) > 0, "slum vokser fram uten bygging")
	print("Første slum i %d" % m.aar())
	for s in m.strok:
		sjekk(Befolkning.er_tilflytterstrok(m, s) or Befolkning.antall(s, "slum") == 0, "slum bare i tilflytterstrøk")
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
		sjekk(m.bygg(s, tomt, "leiegard"), "kan bygge samme periode")
		sjekk(m.kroner == 1000 - 60 - 200, "prisen for rydding og bygg")
		break


func _spill(navn: String) -> void:
	var m := ny()
	var linjer := ""
	while true:
		if navn != "ingenting":
			_trekk(m, navn == "blandet")
		var for_kroner := m.kroner
		var inn := m.inntekt()
		if not m.neste_periode():
			break
		sjekk(m.kroner == for_kroner + inn, "inntekten stemmer")
		linjer += "\n  %d: folk %6d, slum %3d, arbeid %.2f, LK arbeidere %2.0f, inn %4d, kasse %4d" % [
				m.aar(), Befolkning.folk_totalt(m), Befolkning.slumkvartaler(m), Befolkning.sysselsetting(m), _snitt(m), inn, m.kroner]
	sjekk(m.aar() == 1911, "slutter i 1911")
	print("Spiller: %s%s" % [navn, linjer])


## Livskvaliteten til arbeidere i tilflytterstrøkene, veid etter folketall.
func _snitt(m: Bymodell) -> float:
	var sum := 0.0
	var folk := 0.0
	for s in m.strok:
		if Befolkning.er_tilflytterstrok(m, s):
			sum += Livskvalitet.samlet(m, s["forhold"], m.gruppe("arbeidere")) * s["folk"]
			folk += s["folk"]
	return sum / folk


func _trekk(m: Bymodell, blandet: bool) -> void:
	if blandet:
		for i in 2:
			if Befolkning.sysselsetting(m) < 0.95:
				_bygg_i_verste(m, "fabrikk", "arbeid")
		var verst := _verste(m, "vann", func(s): return not s["tiltak"].has("vann"))
		if not verst.is_empty() and m.kroner > 500:
			m.innfor_tiltak(verst, "vann")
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
		if best.is_empty() or m.kroner < 80:
			break
		if m.ledige_tomter(best).is_empty():
			m.rydd(best, m.slumtomter(best)[0])
		var type := "leiegard" if m.kroner >= 200 else "trehus"
		if not m.ledige_tomter(best).is_empty():
			m.bygg(best, m.ledige_tomter(best)[0], type)
	# Er det penger igjen, byttes slum ut med leiegårder.
	for s in m.strok:
		while m.kroner >= 260 and not m.slumtomter(s).is_empty():
			var tomt: Dictionary = m.slumtomter(s)[0]
			m.rydd(s, tomt)
			m.bygg(s, tomt, "leiegard")


func _verste(m: Bymodell, forhold: String, krav: Callable) -> Dictionary:
	var verst: Dictionary = {}
	for s in m.strok:
		if Befolkning.er_tilflytterstrok(m, s) and krav.call(s):
			if verst.is_empty() or s["forhold"][forhold] < verst["forhold"][forhold]:
				verst = s
	return verst


func _bygg_i_verste(m: Bymodell, type: String, forhold: String) -> void:
	var s := _verste(m, forhold, func(x): return not m.ledige_tomter(x).is_empty())
	if not s.is_empty():
		m.bygg(s, m.ledige_tomter(s)[0], type)
