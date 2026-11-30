extends SceneTree
## QA-agent "saker": simulerer hele runder med ulike valg i sakene og skriver
## én JSON-linje per runde. Etterligner saksmappa: etter hvert svar kalles
## oppdater(), så kjeder kan rulle videre i samme periode.
##
## godot --headless --path . --script tools/agenter/saker_simulering.gd -- --ut=C:/sti/ut.jsonl --antall=10

const SAKSVALG := ["forste", "siste", "tilfeldig", "tiltak", "gratis", "bare_historiske", "ignorer", "en_per_periode"]
const BYGG := ["ingenting", "blandet", "tilfeldig"]

var args := {}
var _brukt := {}


func _init() -> void:
	for a in OS.get_cmdline_user_args():
		var deler := a.trim_prefix("--").split("=", true, 1)
		args[deler[0]] = deler[1] if deler.size() > 1 else "1"
	var antall := int(args.get("antall", "4"))
	var ut: FileAccess = null
	if args.has("ut"):
		ut = FileAccess.open(args["ut"], FileAccess.WRITE)
	var saksvalg: Array = SAKSVALG if not args.has("saker") else str(args["saker"]).split(",")
	var bygg: Array = BYGG if not args.has("bygg") else str(args["bygg"]).split(",")
	for b in bygg:
		for s in saksvalg:
			var n := antall if (s in ["tilfeldig"] or b == "tilfeldig") else 1
			for fro in n:
				var res := spill(b, s, fro + 1)
				var linje := JSON.stringify(res)
				if ut != null:
					ut.store_line(linje)
				else:
					print(linje)
				printerr("%s/%s/%d: %s %d, besvart %d" % [b, s, fro + 1, res["slutt"], res["aar"], res["besvart"].size()])
	if ut != null:
		ut.close()
	quit(0)


func _ord(t: String) -> int:
	var n := 0
	for d in t.split(" ", false):
		if d.strip_edges() != "":
			n += 1
	return n


func spill(bygg: String, saksvalg: String, fro: int) -> Dictionary:
	var m := Bymodell.new()
	m.last()
	var reg: Hendelsesregister = load("res://tools/agenter/saker_register_forslag.gd").new() if args.has("forslag") \
			else Hendelsesregister.new()
	reg.last()
	reg.oppdater(m)
	var rng := RandomNumberGenerator.new()
	rng.seed = fro * 104729 + (bygg + saksvalg).hash()
	_brukt = {"saker": 0}
	var perioder: Array = []
	var sett := {}
	while true:
		var periode := {"aar": m.aar(), "periode": m.periode, "nye": [], "besvart": [], "ord_tekst": 0, "ord_alt": 0,
				"ventende_start": reg.ventende.size(), "kroner": m.kroner}
		for id in reg.ventende:
			if not sett.has(id):
				sett[id] = m.aar()
				periode["nye"].append(id)
		# Saker først (eleven åpner mappa), deretter bygging.
		if saksvalg != "ignorer":
			var runder := 0
			var endret := true
			while endret and runder < 60:
				endret = false
				runder += 1
				for id in reg.ventende.duplicate():
					if saksvalg == "en_per_periode" and periode["besvart"].size() >= 2:
						break
					var sak: Dictionary = reg.saker[id]
					if saksvalg == "bare_historiske" and not sak["historisk"]:
						continue
					if _svar(m, reg, id, saksvalg, rng):
						endret = true
						periode["besvart"].append(id)
						var t := _ord(str(sak["tekst"]))
						periode["ord_tekst"] += t
						var alt := t
						for v in sak["valg"]:
							alt += _ord(str(v["tekst"]))
						var valgt: Dictionary = reg.journal[id]["valg"]
						alt += _ord(str(valgt.get("folge", ""))) + _ord(str(valgt["resultat"]))
						periode["ord_alt"] += alt
						reg.oppdater(m)
						for ny in reg.ventende:
							if not sett.has(ny):
								sett[ny] = m.aar()
								periode["nye"].append(ny)
		match bygg:
			"blandet":
				_blandet(m)
			"tilfeldig":
				_tilfeldig(m, rng)
		periode["ventende_slutt"] = reg.ventende.duplicate()
		perioder.append(periode)
		if not m.neste_periode():
			break
		reg.oppdater(m)
		if m.slutt != "":
			# Sluttsiden vises nå. Registrer hva som ble ventende på slutten.
			var siste := {"aar": m.aar(), "periode": m.periode, "nye": [], "besvart": [], "ord_tekst": 0, "ord_alt": 0,
					"ventende_start": reg.ventende.size(), "slutt": true}
			for id in reg.ventende:
				if not sett.has(id):
					sett[id] = m.aar()
					siste["nye"].append(id)
			perioder.append(siste)
			break
	var aldri: Array = []
	for id in reg.saker:
		if not sett.has(id):
			aldri.append(id)
	var valg := {}
	for id in reg.journal:
		valg[id] = reg.journal[id]["valg"].get("id", "")
	var tiltak := {}
	for s in m.strok:
		if not s["tiltak"].is_empty():
			tiltak[s["id"]] = s["tiltak"].keys()
	return {"bygg": bygg, "saker": saksvalg, "fro": fro, "slutt": m.slutt, "aar": m.aar(),
			"uro": snappedf(Samfunn.uro(m), 0.1), "tillit": snappedf(Samfunn.tillit(m), 0.1),
			"besvart": reg.journal.keys(), "valg": valg, "aldri": aldri, "ventende_til_slutt": reg.ventende.duplicate(),
			"sett": sett, "perioder": perioder, "saker_kroner": _brukt["saker"], "tiltak": tiltak,
			"innovasjoner": m.innovasjoner.keys()}


func _svar(m: Bymodell, reg: Hendelsesregister, id: String, saksvalg: String, rng: RandomNumberGenerator) -> bool:
	if not reg.ventende.has(id):
		return false
	var valg: Array = reg.saker[id]["valg"]
	var rekke: Array = range(valg.size())
	match saksvalg:
		"siste":
			rekke.reverse()
		"tilfeldig":
			for i in range(rekke.size() - 1, 0, -1):
				var j := rng.randi_range(0, i)
				var tmp = rekke[i]
				rekke[i] = rekke[j]
				rekke[j] = tmp
		"tiltak":
			rekke.sort_custom(func(a, b): return valg[a].has("tiltak") and not valg[b].has("tiltak"))
		"gratis":
			rekke.sort_custom(func(a, b): return not valg[a].has("tiltak") and valg[b].has("tiltak"))
	for nr in rekke:
		var for_ := m.kroner
		if reg.velg(m, id, nr):
			_brukt["saker"] += for_ - m.kroner
			return true
	return false


# ------------------------------------------------ bygging (kopi fra tools/balanse.gd)

func _bygg(m: Bymodell, s: Dictionary, type: String) -> bool:
	if s.is_empty():
		return false
	return not m.invester(s, type).is_empty()


func _rydd_og_bygg(m: Bymodell, s: Dictionary, type: String) -> bool:
	if m.slumtomter(s).is_empty() or m.kroner < m.ryddepris() + m.byggepris(s, type):
		return false
	var tomt: Dictionary = m.slumtomter(s)[0]
	if not m.rydd(s, tomt):
		return false
	return m.bygg(s, tomt, type)


func _tiltak(m: Bymodell, s: Dictionary, id: String) -> bool:
	if s.is_empty():
		return false
	return m.innfor_tiltak(s, id)


func _inno(m: Bymodell, id: String, spar := 0) -> bool:
	var i := Innovasjon.finn(m, id)
	if i.is_empty() or Innovasjon.status(m, id) != "mulig" or m.kroner < int(i["pris"]) + spar:
		return false
	return Innovasjon.ta_i_bruk(m, id)


func _forsk(m: Bymodell, ider: Array, spar: int) -> void:
	for id in ider:
		_inno(m, id, spar)


func _tilfeldig(m: Bymodell, rng: RandomNumberGenerator) -> void:
	var gjort := 0
	for forsok in 60:
		if gjort >= 5 or m.kroner <= 100:
			return
		var r := rng.randf()
		var s: Dictionary = m.strok[rng.randi_range(0, m.strok.size() - 1)]
		var ok := false
		if r < 0.45:
			var typer: Array = m.oppsett["bygg"].filter(func(b): return m.er_laast_opp(b)).map(func(b): return b["id"])
			ok = _bygg(m, s, typer[rng.randi_range(0, typer.size() - 1)])
		elif r < 0.7:
			var mulige: Array = m.regler_inno["innovasjoner"].map(func(i): return i["id"]).filter(func(id): return Innovasjon.status(m, id) == "mulig")
			if not mulige.is_empty():
				ok = _inno(m, mulige[rng.randi_range(0, mulige.size() - 1)])
		elif r < 0.9:
			var tiltak: Array = m.oppsett["tiltak"].filter(func(t): return m.er_laast_opp(t)).map(func(t): return t["id"])
			if not tiltak.is_empty():
				ok = _tiltak(m, s, tiltak[rng.randi_range(0, tiltak.size() - 1)])
		else:
			ok = _rydd_og_bygg(m, s, "leiegard" if rng.randf() < 0.5 else "trehus")
		if ok:
			gjort += 1


func _blandet(m: Bymodell) -> void:
	_forsk(m, ["vann_avlop", "distriktslege", "folkeskole", "brolegging", "byggeforskrifter"], 250)
	_forsk(m, ["brannvesen", "arbeiderboliger", "motelokaler", "arbeidsformidling", "hestesporvei", "badeanstalt", "bystyremoter"], 350)
	_forsk(m, ["elektrisitetsverk", "elektrisk_trikk", "tuberkulose"], 600)
	for i in 2:
		if Befolkning.sysselsetting(m) < 0.95:
			_bygg_i_verste(m, "fabrikk", "arbeid")
	var verst := _verste(m, "vann", func(s): return not s["tiltak"].has("vann") and Befolkning.er_tilflytterstrok(m, s))
	if not verst.is_empty() and m.kroner > 450:
		_tiltak(m, verst, "vann")
	_boliger(m, 150 if Samfunn.tillit(m) < 50.0 else 0, false)
	if Samfunn.tillit(m) < 50.0:
		for s in m.strok:
			if s["bydel"] == "vest" or s["bydel"] == "sentrum":
				if m.kroner >= 200 and not s["tiltak"].has("sporvei"):
					_tiltak(m, s, "sporvei")
				if m.kroner >= 100 and not m.ledige_tomter(s).is_empty():
					_bygg(m, s, "park")
	if m.kroner > 600:
		var svak := _verste(m, "vann", func(s): return not s["tiltak"].has("vann"))
		if not svak.is_empty():
			_tiltak(m, svak, "vann")
		var langt := _verste(m, "transport", func(s): return not s["tiltak"].has("sporvei"))
		if not langt.is_empty():
			_tiltak(m, langt, "sporvei")


func _boliger(m: Bymodell, spar: int, billig: bool) -> void:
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
		var type := "trehus"
		if not billig:
			type = "leiegard" if m.kroner >= m.byggepris(best, "leiegard") + spar else "trehus"
			if m.innovasjoner.has("arbeiderboliger") and m.kroner >= m.byggepris(best, "arbeiderbolig") + spar:
				type = "arbeiderbolig"
		if m.ledige_tomter(best).is_empty():
			if not _rydd_og_bygg(m, best, type):
				break
		elif not _bygg(m, best, type):
			break
	if billig:
		return
	for s in m.strok:
		while m.kroner >= m.ryddepris() + m.byggepris(s, "leiegard") + spar and not m.slumtomter(s).is_empty():
			if not _rydd_og_bygg(m, s, "leiegard"):
				break


func _verste(m: Bymodell, forhold: String, krav: Callable) -> Dictionary:
	var verst: Dictionary = {}
	for s in m.strok:
		if krav.call(s):
			if verst.is_empty() or s["forhold"][forhold] < verst["forhold"][forhold]:
				verst = s
	return verst


func _bygg_i_verste(m: Bymodell, type: String, forhold: String, spar := 0) -> bool:
	if m.kroner < int(m.byggvalg(type)["pris"]) + spar:
		return false
	var s := _verste(m, forhold, func(x): return Befolkning.er_tilflytterstrok(m, x) and not m.ledige_tomter(x).is_empty())
	return _bygg(m, s, type)
