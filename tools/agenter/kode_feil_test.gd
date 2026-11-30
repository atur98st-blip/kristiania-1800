extends SceneTree
## Målrettede sjekker fra kode-agenten. Kjør:
## godot --headless --path . --script tools/agenter/kode_feil_test.gd

var funn := 0


func meld(sant: bool, hva: String) -> void:
	if not sant:
		funn += 1
		print("FUNN: ", hva)
	else:
		print("ok:   ", hva)


func ny() -> Bymodell:
	var m := Bymodell.new()
	m.last()
	return m


func _init() -> void:
	_etter_slutt()
	_invarianter()
	_brann_og_slum()
	print("Kode-test ferdig, %d funn" % funn)
	quit(0)


## Hva modellen tillater når spillet er slutt (UI vakter noen av dem).
func _etter_slutt() -> void:
	var m := ny()
	m.kroner = 5000
	m.innovasjoner["vann_avlop"] = true
	m.slutt = "opprør"
	var s := m.strok_med_id("gronland")
	meld(not m.innfor_tiltak(s, "vann"), "innfor_tiltak nekter etter slutt (modellnivå)")
	var slum: Array = []
	for st in m.strok:
		slum.append_array(m.slumtomter(st))
	if slum.is_empty():
		var t: Dictionary = s["tomter"][-1]
		t["bygg"] = "slum"
	var st2 := m.strok_med_id("gronland")
	var tomt: Dictionary = m.slumtomter(st2)[0] if not m.slumtomter(st2).is_empty() else {}
	if not tomt.is_empty():
		meld(not m.rydd(st2, tomt), "rydd nekter etter slutt (modellnivå)")
	var r := Hendelsesregister.new()
	r.last()
	m.slutt = ""
	r.oppdater(m)
	m.slutt = "opprør"
	if not r.ventende.is_empty():
		var id: String = r.ventende[0]
		meld(not r.velg(m, id, 0), "Hendelsesregister.velg nekter usignerte valg etter slutt (%s)" % id)


## Spiller tilfeldig mange runder og sjekker at tallene holder seg innenfor.
func _invarianter() -> void:
	var rng := RandomNumberGenerator.new()
	var brudd := []
	for runde in 30:
		rng.seed = runde
		var m := ny()
		var typer := ["trehus", "leiegard", "fabrikk", "park", "arbeiderbolig", "hageby"]
		while m.slutt == "":
			for i in rng.randi_range(0, 6):
				var s: Dictionary = m.strok[rng.randi() % m.strok.size()]
				match rng.randi() % 4:
					0, 1:
						m.invester(s, typer[rng.randi() % typer.size()])
					2:
						var sl := m.slumtomter(s)
						if not sl.is_empty():
							m.rydd(s, sl[0])
					3:
						var ids: Array = m.regler_inno["innovasjoner"].map(func(x): return x["id"])
						Innovasjon.ta_i_bruk(m, ids[rng.randi() % ids.size()])
			m.neste_periode()
			for s in m.strok:
				if int(s["folk"]) < 0:
					brudd.append("negativt folketall %s %d" % [s["id"], m.periode])
				for f in s["forhold"]:
					var v: float = s["forhold"][f]
					if v < 0.0 or v > 100.0 or is_nan(v):
						brudd.append("forhold %s %s=%f" % [s["id"], f, v])
			for g in m.stemning:
				for k in ["lojalitet", "radikalisme", "bevissthet"]:
					var v: float = m.stemning[g][k]
					if v < 0.0 or v > 100.0 or is_nan(v):
						brudd.append("stemning %s %s=%f" % [g, k, v])
			if m.kroner < 0:
				brudd.append("negative kroner %d" % m.kroner)
			var u := Samfunn.uro(m)
			var meldt := Samfunn.meldt_uro(m)
			if u < meldt.x - 0.001 or u > meldt.y + 0.001:
				brudd.append("sann uro %f utenfor meldt %s" % [u, meldt])
		if m.periode > m.siste_periode:
			brudd.append("periode forbi slutten")
	meld(brudd.is_empty(), "invarianter over 30 tilfeldige runder %s" % str(brudd.slice(0, 5)))


## Bybrann gjør slum om til løkke uten å flytte folk: skatten øker og
## slumstraffen forsvinner til neste periode.
func _brann_og_slum() -> void:
	var m := ny()
	var s := m.strok_med_id("gronland")
	var n := 0
	for t in s["tomter"]:
		if n < 14 and t["bygg"] != "lokke":
			t["bygg"] = "slum"
			n += 1
	m.beregn()
	var skatt_for := m.inntekt()
	var slum_for := Befolkning.folk_i_slum(m, s)
	m.periode = 2
	m.sist_brann = -1
	var hendelse := Samfunn._bybrann(m, m.regler_samfunn["hendelser"])
	m.beregn()
	print("      brann: ", hendelse.get("tittel", "ingen"), ", slumfolk ", slum_for, " -> ", Befolkning.folk_i_slum(m, s),
			", inntekt ", skatt_for, " -> ", m.inntekt())
	meld(m.inntekt() <= skatt_for, "bybrann skal ikke øke skatteinntekten")
