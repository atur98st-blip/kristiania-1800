extends SceneTree
## Godot --headless --path . --script tools/hendelsesforlop_test.gd

var feil := 0


func _initialize() -> void:
	_kjor.call_deferred()


func _sjekk(ok: bool, melding: String) -> void:
	if not ok:
		feil += 1
		push_error(melding)


func _valgte(register: Hendelsesregister, by: Bymodell, id: String, nr := 0) -> void:
	_sjekk(register.velg(by, id, nr), "Kunne ikke behandle %s." % id)
	register.oppdater(by)


func _kjor() -> void:
	root.size = Vector2i(1280, 760)
	var spill = load("res://scenes/main.tscn").instantiate()
	root.add_child(spill)
	await process_frame
	await process_frame
	var register: Hendelsesregister = spill.hendelser
	var by: Bymodell = spill.modell
	var steder: Array = by.data["landemerker"].map(func(sted: Dictionary): return sted["id"])
	for id in register.saker:
		var sak: Dictionary = register.saker[id]
		var sti: String = sak["bilde"]
		_sjekk(ResourceLoader.exists(sti, "Texture2D") and register.bilder.has(sti), "Bilde eller kreditering mangler for %s." % id)
		_sjekk(steder.has(sak.get("kartsted", "")) or not by.strok_med_id(sak["strok"]).is_empty(),
			"Ukjent kartsted for %s." % id)
		var vilkar: Dictionary = sak.get("vilkar", {})
		var forelder: String = vilkar.get("etter", vilkar.get("etter_vedtak", ""))
		if not forelder.is_empty():
			_sjekk(register.saker.has(forelder), "Ukjent forelder for %s." % id)
			if register.saker.has(forelder) and vilkar.has("valg"):
				var alternativer: Array = register.saker[forelder]["valg"]
				_sjekk(alternativer.any(func(v: Dictionary): return v.get("id") == vilkar["valg"]),
					"Ukjent valg som skal åpne %s." % id)

	by.periode = 9
	register.oppdater(by)
	_sjekk(register.ventende.has("konsulat_veto_1905") and not register.ventende.has("sjuende_juni_1905"),
		"Vetoet og 7. juni kom ikke i rekkefølge.")
	_valgte(register, by, "konsulat_veto_1905")
	_sjekk(Hendelsesregister.dato(register.saker["sjuende_juni_1905"]) == "7. juni 1905", "Datoen må vises fullt ut.")
	_sjekk(register.ventende.has("sjuende_juni_1905"), "7. juni ble ikke åpnet.")

	# Vis én markør og test samme klikkvei som på kartet.
	var kart: Kartvisning = spill.kart
	var markor: Dictionary = register.kartmarkorer(by).filter(func(s): return s["id"] == "sjuende_juni_1905")[0]
	kart.sett_hendelser([markor])
	var markorplass: Vector2 = kart.skjerm(markor["pos"]) + Vector2(0, -Hendelsesmarkorer.RADIUS * 1.4)
	_sjekk(kart._get_tooltip(markorplass).contains("7. juni 1905"), "Markøren viser ikke dato på hover.")
	kart._klikk(markorplass)
	_sjekk(spill.saksmappe.visible and spill.saksmappe._id == "sjuende_juni_1905", "Kartklikk åpnet ikke kortet.")
	spill.saksmappe._velg(0)
	await spill.saksmappe._bekreft()
	_sjekk(register.ventende.has("juni_opplesning") and not register.ventende.has("juni_handelsfolk"),
		"Opplesningen åpnet feil gren.")
	_sjekk(register.ventende.has("svensk_svar_1905"), "Den historiske rekkefølgen stoppet ved det lokale valget.")
	_sjekk(kart.hendelsesmarkorer.ved(markorplass).all(func(s): return s["id"] != "sjuende_juni_1905"),
		"Ferdigbehandlet sak har fortsatt markør på kartet.")

	spill.saksmappe.hide()
	var flere := register.kartmarkorer(by).filter(func(s): return s["sted"] == "kvadraturen")
	_sjekk(flere.size() > 1, "Testen trenger to saker med samme kartsted.")
	if flere.size() > 1:
		kart.sett_hendelser(flere)
		var plass: Vector2 = kart.skjerm(flere[0]["pos"]) + Vector2(0, -Hendelsesmarkorer.RADIUS * 1.4)
		kart._klikk(plass)
		var meny := kart.hendelsesmarkorer._meny
		_sjekk(meny.visible and meny.item_count == flere.size(), "Kartstedet viser ikke alle sakene i menyen.")
		meny.index_pressed.emit(1)
		meny.hide()
		_sjekk(spill.saksmappe._id == flere[1]["id"], "Valg fra en samlet kartmarkør åpnet feil sak.")

	for id in ["svensk_svar_1905", "august_1905", "karlstad_start_1905", "karlstad_avtale_1905",
			"anerkjent_1905", "kongevalg_1905", "kongeinntog_1905", "kongeeden_1905"]:
		_valgte(register, by, id)
	_sjekk(register.ventende.has("underskrifter_1905"), "Underskriftsaksjonen åpnet ikke.")
	_valgte(register, by, "underskrifter_1905", 1)
	_sjekk(register.ventende.has("lister_leveres") and not register.ventende.has("lister_i_butikker"),
		"Underskriftsaksjonen åpnet feil gren.")

	_valgte(register, by, "krakket_1899", 1)
	_sjekk(not register.ventende.has("krakk_garder"), "Rapporten etter krakket kom før ventetiden.")
	by.periode += 1
	register.oppdater(by)
	_sjekk(register.ventende.has("krakk_garder") and not register.ventende.has("krakk_arbeid"),
		"Krakket åpnet feil gren etter periodeskiftet.")
	by.innovasjoner["vann_avlop"] = true
	by.kroner = 1000
	var pris := register.pris(by, register.saker["krakk_garder"]["valg"][0])
	_valgte(register, by, "krakk_garder")
	_sjekk(by.kroner == 1000 - pris and by.strok_med_id("grunerlokka")["tiltak"].has("vann"),
		"Bevilgningen tok ikke riktig beløp eller ble ikke innført.")
	_sjekk(not register.velg(by, "krakk_garder", 0), "Samme vedtak kunne vedtas på nytt.")

	spill.saksmappe._aapne_fortelling("Fra unionsstrid til egen stat")
	await process_frame
	_sjekk(spill.saksmappe._ark.get_child_count() > 12, "Fortellingen vises ikke som et forløp.")
	print("Hendelsesforløp: %d feil, %d kort." % [feil, register.saker.size()])
	quit(1 if feil > 0 else 0)
