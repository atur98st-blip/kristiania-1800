extends SceneTree
## Kjør med Godot headless og --script tools/bygging_arbeid_test.gd.

var feil := 0


func _initialize() -> void:
	_kjor.call_deferred()


func _sjekk(ok: bool, hva: String) -> void:
	if not ok:
		feil += 1
		push_error(hva)


func _kjor() -> void:
	_pris_og_fordeling()
	await _spill()
	print("Bygging, tilflytting og arbeid: %d feil." % feil)
	quit(feil)


func _pris_og_fordeling() -> void:
	var m := Bymodell.new()
	if not m.last():
		_sjekk(false, "Modellen kunne ikke lastes.")
		return
	var a := {"id": "a", "bydel": "vest", "folk": 600, "tomter": []}
	var b := {"id": "b", "bydel": "vest", "folk": 600, "tomter": []}
	for i in 10:
		a["tomter"].append({"bygg": "mur" if i == 0 else "park" if i < 6 else "lokke"})
		b["tomter"].append({"bygg": "mur" if i == 0 else "park" if i < 6 else "lokke"})
	m.strok = [a, b]
	_sjekk(m.byggepris(a, "leiegard") == 200, "Grunnpris ved 60 prosent.")
	a["tomter"][6]["bygg"] = "park"
	var med_ett_tillegg := m.byggepris(a, "leiegard")
	_sjekk(med_ett_tillegg > 200, "Prisen stiger over 60 prosent på tvers av strøkene i bydelen.")
	a["tomter"][7]["bygg"] = "park"
	a["tomter"][8]["bygg"] = "park"
	var med_tre_tillegg := m.byggepris(a, "leiegard")
	_sjekk(med_tre_tillegg - med_ett_tillegg > 2 * (med_ett_tillegg - 200), "Prisøkningen tiltar når arealet fylles.")
	_sjekk(m.byggepris(a, "fabrikk") == 300, "Boligpremien påvirker ikke fabrikkprisen.")
	var med_areal := Befolkning.fordeling(m, 113)
	_sjekk(int(med_areal["b"]) > int(med_areal["a"]), "Andelen ledige tomter påvirker tilflyttingen selv med lik boligplass.")
	a["folk"] = 100
	var med_plass := Befolkning.fordeling(m, 113)
	_sjekk(int(med_plass["a"]) > int(med_plass["b"]), "Mer ledig boligplass kan veie opp for færre tomter.")
	_sjekk(int(med_plass["a"]) + int(med_plass["b"]) == 113, "Ingen tilflyttere forsvinner ved avrunding.")


func _spill() -> void:
	root.size = Vector2i(1600, 900)
	var spill = load("res://scenes/main.tscn").instantiate()
	root.add_child(spill)
	await process_frame
	await process_frame
	var m: Bymodell = spill.modell
	var s := m.strok_med_id("toyen")
	var tomter := m.ledige_tomter(s)
	if tomter.is_empty():
		_sjekk(false, "Byggetesten trenger tomter på Tøyen.")
		return
	spill._gaa_til(s)
	var pris := m.byggepris(s, "leiegard")
	var foer := m.kroner
	spill.side._ruter["leiegard"].pressed.emit()
	_sjekk(tomter[0]["bygg"] == "leiegard" and m.kroner == foer - pris, "Byggeknappen velger tomta og trekker vist pris.")
	_sjekk(spill.kart.levende.byggtype == "" and spill.kart.bykart.byggeplasser.size() == 1, "Bygget animeres uten å aktivere tomtevalg.")
	var ledig_foer := m.ledige_tomter(s).size()
	m.kroner = 0
	_sjekk(m.invester(s, "leiegard").is_empty() and m.ledige_tomter(s).size() == ledig_foer, "Avvist kjøp endrer ingen tomter.")
	_sjekk(spill.boble.visible and spill.boble._innhold.get_children().any(
		func(rad): return rad is HBoxContainer and rad.get_child_count() > 0 and rad.get_child(0) is Label and rad.get_child(0).text == "Jobber i egen bydel"), "Strøkslappen viser arbeidsreiser.")
	_kontroller_arbeid(m)
	m.privat_arbeid *= 0.36
	m.beregn()
	_kontroller_arbeid(m)
	m.regler_folk["arbeid"]["private_jobber_bydel"] = {"vest": 1.0}
	m.beregn()
	_kontroller_arbeid(m)
	m.privat_arbeid = 0.0
	m.beregn()
	_kontroller_arbeid(m)
	_sjekk(Befolkning.sysselsetting(m) == 0.0, "Null jobber håndteres uten deling på null.")


func _kontroller_arbeid(m: Bymodell) -> void:
	var modell: Dictionary = m.arbeidsreiser
	var sysselsatte := 0
	var sokere := 0
	var inn := 0
	var ut := 0
	for id in modell["bydeler"]:
		var bydel: Dictionary = modell["bydeler"][id]
		_sjekk(int(bydel["lokalt"]) + int(bydel["innpendlere"]) <= int(bydel["jobber"]), "Bydelen deler ikke ut samme jobb to ganger.")
		inn += int(bydel["innpendlere"])
		ut += int(bydel["pendlere"])
		for gruppe: Dictionary in bydel["grupper"].values():
			var jobb := int(gruppe["lokalt"]) + int(gruppe["pendlere"])
			var reiser := 0
			for til in gruppe["reisemaal"]:
				_sjekk(til != id, "Pendlerens reisemål er utenfor egen bydel.")
				reiser += int(gruppe["reisemaal"][til])
			_sjekk(reiser == int(gruppe["pendlere"]), "Reisemålene summerer til antall pendlere i gruppa.")
			_sjekk(reiser >= jobb * float(gruppe["minst"]) - 0.000001, "Minsteandelen holder også ved mangel på jobber.")
			_sjekk(jobb + int(gruppe["uten_arbeid"]) == int(gruppe["sokere"]) and int(gruppe["uten_arbeid"]) >= 0, "Alle arbeidssøkere er bokført én gang.")
			sysselsatte += jobb
			sokere += int(gruppe["sokere"])
	_sjekk(sysselsatte == int(modell["sysselsatte"]) and sokere == int(modell["sokere"]) and inn == ut, "Bydelene og hele byen har samme tall.")
