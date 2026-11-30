extends SceneTree
## Marginalanalyse (agent okonomi). Spiller en fast strategi fra tools/balanse.gd,
## gjør ÉN ekstra handling X i periode k (etter strategiens trekk og saker) og
## spiller resten likt. Spilleren får prisen på X i gave, så forskjellen måler
## virkningen av X alene. Kontrollhandlingen "penger_N" gir bare N kr.
##
## godot --headless --path . --script tools/agenter/okonomi_marginal.gd -- --basis=blandet --k=3 --ut=C:/sti/ut.jsonl [--overstyr=..] [--bare=base]
## Strategikoden under er kopiert fra tools/balanse.gd (handlinger og strategier).

const STROK := ["grunerlokka", "sagene", "torshov", "toyen", "kampen", "valerenga", "vaterland", "gronland", "frogner", "majorstuen"]
const BYGG := ["trehus", "leiegard", "fabrikk", "park", "arbeiderbolig", "hageby"]
const TILTAK := ["vann", "sporvei", "lokale"]
const LAAS := {"arbeiderbolig": ["byggeforskrifter", "arbeiderboliger"], "hageby": [],
		"vann": ["vann_avlop"], "sporvei": ["brolegging", "hestesporvei"], "lokale": ["folkeskole", "motelokaler"]}

var args := {}
var _brukt := {}
var _handlinger := 0
var _dybde := 0


func _init() -> void:
	for a in OS.get_cmdline_user_args():
		var deler := a.trim_prefix("--").split("=", true, 1)
		args[deler[0]] = deler[1] if deler.size() > 1 else "1"
	if args.has("overstyr"):
		var lest = JSON.parse_string(FileAccess.get_file_as_string(args["overstyr"]))
		if lest is Dictionary:
			Bymodell.overstyring = lest
	var basis: String = args.get("basis", "blandet")
	var k := int(args.get("k", "3"))
	var ut := FileAccess.open(args.get("ut", "user://okonomi.jsonl"), FileAccess.WRITE)
	var liste: Array = [{"type": "base"}]
	if not args.has("bare"):
		for n in [100, 300]:
			liste.append({"type": "penger", "kr": n})
		for b in BYGG:
			for s in STROK:
				liste.append({"type": "bygg", "id": b, "strok": s})
		for t in TILTAK:
			for s in STROK:
				liste.append({"type": "tiltak", "id": t, "strok": s})
		for i in Bymodell.new()._les("res://data/innovasjoner.json")["innovasjoner"]:
			liste.append({"type": "inno", "id": i["id"]})
		liste.append({"type": "rydd", "id": "bare"})
		liste.append({"type": "rydd", "id": "trehus"})
		liste.append({"type": "rydd", "id": "leiegard"})
	var fast: bool = str(args.get("modus", "")) == "fast"
	if fast:
		_logger = true
		spill(basis, k, {"type": "base"})
		_logger = false
		_plan = _logg.duplicate(true)
	for h in liste:
		var res := spill_fast(k, h, basis) if fast else spill(basis, k, h)
		ut.store_line(JSON.stringify(res))
		ut.flush()
	ut.close()
	quit(0)


func spill(strategi: String, k: int, h: Dictionary) -> Dictionary:
	var m := Bymodell.new()
	m.last()
	var reg := Hendelsesregister.new()
	reg.last()
	reg.oppdater(m)
	var rng := RandomNumberGenerator.new()
	rng.seed = strategi.hash()
	var p := _parametre(strategi, rng)
	_brukt = {"bygg": 0, "innovasjon": 0, "tiltak": 0, "rydding": 0, "saker": 0}
	var tillit: Array = []
	var uro: Array = []
	var inntekt: Array = []
	var utfall := {"gjort": h["type"] == "base", "pris": 0}
	while true:
		_handlinger = 0
		_trekk(m, strategi, rng, p)
		_saker(m, reg, rng, p)
		if m.periode == k and h["type"] != "base":
			utfall = _ekstra(m, h)
		inntekt.append(m.inntekt())
		if not m.neste_periode():
			break
		reg.oppdater(m)
		tillit.append(snappedf(Samfunn.tillit(m), 0.1))
		uro.append(snappedf(Samfunn.uro(m), 0.1))
		if m.slutt != "":
			break
	var lojalitet := {}
	var radikal := {}
	for g in Samfunn.ider(m):
		lojalitet[g] = snappedf(m.stemning[g]["lojalitet"], 0.1)
		radikal[g] = snappedf(m.stemning[g]["radikalisme"], 0.1)
	return {"basis": strategi, "k": k, "h": h, "gjort": utfall["gjort"], "pris": utfall["pris"],
			"slutt": m.slutt, "aar": m.aar(), "periode": m.periode, "tillit": tillit, "uro": uro,
			"inntekt": inntekt, "slum": Befolkning.slumkvartaler(m), "folk": Befolkning.folk_totalt(m),
			"kroner_slutt": m.kroner, "lojalitet": lojalitet, "radikalisme": radikal,
			"fabrikker": m.antall_spillerbygg("fabrikk"), "brukt": _brukt.duplicate()}


var _logger := false
var _logg: Array = []
var _plan: Array = []
var _ryddet := {}


func _lg_invester(m: Bymodell, s: Dictionary, id: String) -> Dictionary:
	var t := m.invester(s, id)
	if _logger and not t.is_empty():
		_logg.append({"p": m.periode, "op": "bygg", "s": s["id"], "id": id})
	return t


func _lg_bygg(m: Bymodell, s: Dictionary, tomt: Dictionary, id: String) -> bool:
	var ok := m.bygg(s, tomt, id)
	if _logger and ok:
		_logg.append({"p": m.periode, "op": "bygg", "s": s["id"], "id": id})
	return ok


func _lg_rydd(m: Bymodell, s: Dictionary, tomt: Dictionary) -> bool:
	var ok := m.rydd(s, tomt)
	if _logger and ok:
		_logg.append({"p": m.periode, "op": "rydd", "s": s["id"]})
	return ok


func _lg_tiltak(m: Bymodell, s: Dictionary, id: String) -> bool:
	var ok := m.innfor_tiltak(s, id)
	if _logger and ok:
		_logg.append({"p": m.periode, "op": "tiltak", "s": s["id"], "id": id})
	return ok


func _lg_inno(m: Bymodell, id: String) -> bool:
	var ok := Innovasjon.ta_i_bruk(m, id)
	if _logger and ok:
		_logg.append({"p": m.periode, "op": "inno", "id": id})
	return ok


func _lg_velg(reg: Hendelsesregister, m: Bymodell, id: String, nr: int) -> bool:
	var ok := reg.velg(m, id, nr)
	if _logger and ok:
		_logg.append({"p": m.periode, "op": "velg", "id": id, "nr": nr})
	return ok


## Fast plan: gjør nøyaktig de samme kjøpene som grunnløpet, uansett penger
## (pengene kan bli negative), og legger X til i periode k.
func spill_fast(k: int, h: Dictionary, basis: String) -> Dictionary:
	var m := Bymodell.new()
	m.last()
	var reg := Hendelsesregister.new()
	reg.last()
	reg.oppdater(m)
	_brukt = {"bygg": 0, "innovasjon": 0, "tiltak": 0, "rydding": 0, "saker": 0}
	_ryddet = {}
	var tillit: Array = []
	var uro: Array = []
	var inntekt: Array = []
	var bom := 0
	var utfall := {"gjort": false, "pris": 0}
	while true:
		for op in _plan:
			if int(op["p"]) == m.periode and not _utfor(m, reg, op):
				bom += 1
		if m.periode == k:
			utfall = _ekstra(m, h)
		inntekt.append(m.inntekt())
		if not m.neste_periode():
			break
		reg.oppdater(m)
		tillit.append(snappedf(Samfunn.tillit(m), 0.1))
		uro.append(snappedf(Samfunn.uro(m), 0.1))
		if m.slutt != "":
			break
	var lojalitet := {}
	var radikal := {}
	for g in Samfunn.ider(m):
		lojalitet[g] = snappedf(m.stemning[g]["lojalitet"], 0.1)
		radikal[g] = snappedf(m.stemning[g]["radikalisme"], 0.1)
	return {"basis": basis, "modus": "fast", "k": k, "h": h, "gjort": utfall["gjort"], "pris": utfall["pris"],
			"slutt": m.slutt, "aar": m.aar(), "periode": m.periode, "tillit": tillit, "uro": uro,
			"inntekt": inntekt, "slum": Befolkning.slumkvartaler(m), "folk": Befolkning.folk_totalt(m),
			"kroner_slutt": m.kroner, "lojalitet": lojalitet, "radikalisme": radikal,
			"fabrikker": m.antall_spillerbygg("fabrikk"), "bom": bom}


func _utfor(m: Bymodell, reg: Hendelsesregister, op: Dictionary) -> bool:
	var ekstra := 1000000
	m.kroner += ekstra
	var ok := false
	var s := m.strok_med_id(op.get("s", ""))
	match op["op"]:
		"bygg":
			var t: Dictionary = _ryddet.get(op["s"], {})
			if not t.is_empty() and t["bygg"] == "lokke":
				ok = m.bygg(s, t, op["id"])
				_ryddet.erase(op["s"])
			else:
				ok = not m.invester(s, op["id"]).is_empty()
		"rydd":
			if not m.slumtomter(s).is_empty():
				var t: Dictionary = m.slumtomter(s)[0]
				ok = m.rydd(s, t)
				if ok:
					_ryddet[op["s"]] = t
		"tiltak":
			ok = m.innfor_tiltak(s, op["id"])
		"inno":
			ok = Innovasjon.ta_i_bruk(m, op["id"])
		"velg":
			if reg.ventende.has(op["id"]):
				ok = reg.velg(m, op["id"], int(op["nr"]))
			if not ok:
				reg.oppdater(m)
				if reg.ventende.has(op["id"]):
					ok = reg.velg(m, op["id"], int(op["nr"]))
	m.kroner -= ekstra
	return ok


## Gjør handlingen med gavepenger. Gir tilbake pengene om den ikke går.
func _ekstra(m: Bymodell, h: Dictionary) -> Dictionary:
	var for_ := m.kroner
	var gave := 0
	var ok := false
	match h["type"]:
		"penger":
			m.kroner += int(h["kr"])
			return {"gjort": true, "pris": int(h["kr"])}
		"bygg", "tiltak":
			var s := m.strok_med_id(h["strok"])
			var id: String = h["id"]
			# Innovasjonene som trengs, kjøpes først (og telles i prisen).
			var laas: Array = LAAS.get(id, [])
			if (h["type"] == "bygg" and m.ledige_tomter(s).is_empty()) or (h["type"] == "tiltak" and s["tiltak"].has(id)):
				return {"gjort": false, "pris": 0}
			if id == "hageby" and not m.innovasjoner.has("hageby"):
				return {"gjort": false, "pris": 0}
			for inno in laas:
				if not m.innovasjoner.has(inno) and int(Innovasjon.finn(m, inno)["perioder"]) > 0:
					return {"gjort": false, "pris": 0}
			for inno in laas:
				if not m.innovasjoner.has(inno):
					if Innovasjon.status(m, inno) != "mulig" or int(Innovasjon.finn(m, inno)["perioder"]) > 0:
						return {"gjort": false, "pris": 0}
					var pi := int(Innovasjon.finn(m, inno)["pris"])
					m.kroner += pi
					gave += pi
					Innovasjon.ta_i_bruk(m, inno)
			if h["type"] == "bygg":
				if m.ledige_tomter(s).is_empty():
					ok = false
				else:
					var pris := m.byggepris(s, id)
					m.kroner += pris
					gave += pris
					ok = not m.invester(s, id).is_empty()
			else:
				var pris := int(m.tiltaksvalg(id)["pris"])
				m.kroner += pris
				gave += pris
				ok = m.innfor_tiltak(s, id)
		"inno":
			var i := Innovasjon.finn(m, h["id"])
			if Innovasjon.status(m, h["id"]) == "mulig":
				m.kroner += int(i["pris"])
				gave += int(i["pris"])
				ok = Innovasjon.ta_i_bruk(m, h["id"])
		"rydd":
			var best: Dictionary = {}
			for s in m.strok:
				if not m.slumtomter(s).is_empty() and (best.is_empty() or m.slumtomter(s).size() > m.slumtomter(best).size()):
					best = s
			if not best.is_empty():
				var tomt: Dictionary = m.slumtomter(best)[0]
				m.kroner += m.ryddepris()
				gave += m.ryddepris()
				ok = m.rydd(best, tomt)
				if ok and h["id"] != "bare":
					var pris := m.byggepris(best, h["id"])
					m.kroner += pris
					gave += pris
					ok = m.bygg(best, tomt, h["id"])
	if not ok:
		m.kroner = for_
		return {"gjort": false, "pris": 0}
	return {"gjort": true, "pris": gave}


# ---------------------------------------------------------------- handlinger
## Alle kjøp går gjennom disse, så pengebruken kan telles.

func _bygg(m: Bymodell, s: Dictionary, type: String) -> bool:
	if s.is_empty():
		return false
	var pris := m.byggepris(s, type)
	if _lg_invester(m, s, type).is_empty():
		return false
	_brukt["bygg"] += pris
	_handlinger += 1
	return true


func _rydd_og_bygg(m: Bymodell, s: Dictionary, type: String) -> bool:
	if m.slumtomter(s).is_empty() or m.kroner < m.ryddepris() + m.byggepris(s, type):
		return false
	var tomt: Dictionary = m.slumtomter(s)[0]
	if not _lg_rydd(m, s, tomt):
		return false
	_brukt["rydding"] += m.ryddepris()
	_handlinger += 1
	var pris := m.byggepris(s, type)
	if _lg_bygg(m, s, tomt, type):
		_brukt["bygg"] += pris
		_handlinger += 1
		return true
	return false


func _tiltak(m: Bymodell, s: Dictionary, id: String) -> bool:
	if s.is_empty():
		return false
	var pris := int(m.tiltaksvalg(id).get("pris", 0))
	if not _lg_tiltak(m, s, id):
		return false
	_brukt["tiltak"] += pris
	_handlinger += 1
	return true


func _inno(m: Bymodell, id: String, spar := 0) -> bool:
	var i := Innovasjon.finn(m, id)
	if i.is_empty() or Innovasjon.status(m, id) != "mulig" or m.kroner < int(i["pris"]) + spar:
		return false
	if not _lg_inno(m, id):
		return false
	_brukt["innovasjon"] += int(i["pris"])
	_handlinger += 1
	return true


func _forsk(m: Bymodell, ider: Array, spar: int) -> void:
	for id in ider:
		_inno(m, id, spar)


func _alle_inno(m: Bymodell) -> Array:
	return m.regler_inno["innovasjoner"].map(func(i): return i["id"])


## Sakene i saksmappa. Valg med tiltak koster penger.
func _saker(m: Bymodell, reg: Hendelsesregister, rng: RandomNumberGenerator, p: Dictionary) -> void:
	for id in reg.ventende.duplicate():
		var valg: Array = reg.saker[id]["valg"]
		var rekke: Array = range(valg.size())
		match str(p.get("saker", "forste")):
			"tilfeldig":
				rekke.shuffle()
			"tiltak":
				rekke.sort_custom(func(a, b): return valg[a].has("tiltak") and not valg[b].has("tiltak"))
			"gratis":
				rekke.sort_custom(func(a, b): return not valg[a].has("tiltak") and valg[b].has("tiltak"))
			"ignorer":
				return
		for nr in rekke:
			var for_ := m.kroner
			if _lg_velg(reg, m, id, nr):
				_brukt["saker"] += for_ - m.kroner
				_handlinger += 1
				break
	# Som i saksmappa: et svar kan åpne neste sak i kjeden med en gang.
	reg.oppdater(m)
	if not reg.ventende.is_empty() and p.get("saker", "forste") != "ignorer" and _dybde < 20:
		_dybde += 1
		_saker(m, reg, rng, p)
	_dybde = 0


# ---------------------------------------------------------------- strategier

func _parametre(strategi: String, rng: RandomNumberGenerator) -> Dictionary:
	match strategi:
		"tilfeldig":
			return {"handlinger": rng.randi_range(2, 8), "spar": rng.randi_range(0, 200), "saker": "tilfeldig",
					"vekt": {"bygg": 0.45, "inno": 0.25, "tiltak": 0.2, "rydd": 0.1}}
		"tilfeldig_forsiktig":
			return {"handlinger": rng.randi_range(1, 4), "spar": rng.randi_range(200, 600), "saker": "tilfeldig",
					"vekt": {"bygg": 0.4, "inno": 0.3, "tiltak": 0.2, "rydd": 0.1}}
		"tilfeldig_ivrig":
			return {"handlinger": 40, "spar": 0, "saker": "tilfeldig",
					"vekt": {"bygg": 0.45, "inno": 0.25, "tiltak": 0.2, "rydd": 0.1}}
		"tilfeldig_bygger":
			return {"handlinger": rng.randi_range(3, 12), "spar": rng.randi_range(0, 150), "saker": "tilfeldig",
					"vekt": {"bygg": 0.8, "inno": 0.1, "tiltak": 0.05, "rydd": 0.05}}
		"vektet":
			# En spiller med egne prioriteringer. Brukes til å se hvilke vaner som bærer.
			return {"saker": ["forste", "tilfeldig", "tiltak", "gratis"][rng.randi_range(0, 3)],
					"fabrikk_til": rng.randf_range(0.85, 1.02), "maks_fabrikker": rng.randi_range(0, 4),
					"bolig": rng.randf(), "vann": rng.randf(), "inno": rng.randf(), "vest": rng.randf(),
					"rydd": rng.randf(), "sporvei": rng.randf(), "lokale": rng.randf(), "politi": rng.randf() < 0.3,
					"spar": rng.randi_range(0, 400), "billig_bolig": rng.randf() < 0.4}
	return {"saker": "forste"}


func _trekk(m: Bymodell, strategi: String, rng: RandomNumberGenerator, p: Dictionary) -> void:
	match strategi:
		"ingenting":
			pass
		"bare_innovasjoner":
			var billigst := _alle_inno(m)
			billigst.sort_custom(func(a, b): return int(Innovasjon.finn(m, a)["pris"]) < int(Innovasjon.finn(m, b)["pris"]))
			_forsk(m, billigst, 0)
		"fabrikker":
			for i in 10:
				_bygg_i_verste(m, "fabrikk", "arbeid")
		"boliger":
			_forsk(m, ["byggeforskrifter", "vann_avlop", "arbeiderboliger"], 200)
			_boliger(m, 0, false)
		"trehus":
			_boliger(m, 0, true)
		"vest":
			_forsk(m, ["brolegging", "hestesporvei", "vann_avlop"], 0)
			for s in m.strok:
				if s["bydel"] != "vest":
					continue
				_tiltak(m, s, "sporvei")
				_tiltak(m, s, "vann")
				while m.kroner >= 100 and not m.ledige_tomter(s).is_empty():
					if not _bygg(m, s, "park"):
						break
		"vann":
			_forsk(m, ["vann_avlop", "badeanstalt", "distriktslege"], 0)
			while true:
				var s := _verste(m, "vann", func(x): return not x["tiltak"].has("vann"))
				if s.is_empty() or not _tiltak(m, s, "vann"):
					break
		"politi":
			_forsk(m, ["vann_avlop", "brannvesen", "politi"], 0)
			_boliger(m, 300, true)
		"hamstre":
			# Sparer alt til 1899, og bruker så som den blandede spilleren.
			if m.periode >= 6:
				_blandet(m)
		"blandet":
			_blandet(m)
		"sparsom":
			# Bare det billigste som holder folk i arbeid og under tak.
			if Befolkning.sysselsetting(m) < 0.93:
				_bygg_i_verste(m, "fabrikk", "arbeid")
			_boliger(m, 400, true)
		"fabrikk_og_bolig":
			for i in 3:
				if Befolkning.sysselsetting(m) < 0.97:
					_bygg_i_verste(m, "fabrikk", "arbeid")
			_boliger(m, 0, false)
		"rydder":
			_forsk(m, ["byggeforskrifter", "vann_avlop"], 0)
			for s in m.strok:
				while _rydd_og_bygg(m, s, "leiegard"):
					pass
			_boliger(m, 0, false)
		"vektet":
			_vektet(m, rng, p)
		_:
			if strategi.begins_with("tilfeldig"):
				_tilfeldig(m, rng, p)


## En elev som klikker rundt uten plan.
func _tilfeldig(m: Bymodell, rng: RandomNumberGenerator, p: Dictionary) -> void:
	var vekt: Dictionary = p["vekt"]
	var gjort := 0
	for forsok in 60:
		if gjort >= int(p["handlinger"]) or m.kroner <= int(p["spar"]):
			return
		var r := rng.randf()
		var s: Dictionary = m.strok[rng.randi_range(0, m.strok.size() - 1)]
		var ok := false
		if r < vekt["bygg"]:
			var typer: Array = m.oppsett["bygg"].filter(func(b): return m.er_laast_opp(b)).map(func(b): return b["id"])
			ok = _bygg(m, s, typer[rng.randi_range(0, typer.size() - 1)])
		elif r < vekt["bygg"] + vekt["inno"]:
			var mulige: Array = _alle_inno(m).filter(func(id): return Innovasjon.status(m, id) == "mulig")
			if not mulige.is_empty():
				ok = _inno(m, mulige[rng.randi_range(0, mulige.size() - 1)])
		elif r < vekt["bygg"] + vekt["inno"] + vekt["tiltak"]:
			var tiltak: Array = m.oppsett["tiltak"].filter(func(t): return m.er_laast_opp(t)).map(func(t): return t["id"])
			if not tiltak.is_empty():
				ok = _tiltak(m, s, tiltak[rng.randi_range(0, tiltak.size() - 1)])
		else:
			ok = _rydd_og_bygg(m, s, "leiegard" if rng.randf() < 0.5 else "trehus")
		if ok:
			gjort += 1


func _vektet(m: Bymodell, rng: RandomNumberGenerator, p: Dictionary) -> void:
	var spar := int(p["spar"])
	if p["politi"]:
		_forsk(m, ["vann_avlop", "brannvesen", "politi"], spar)
	if rng.randf() < p["inno"]:
		var rekke := _alle_inno(m)
		rekke.shuffle()
		_forsk(m, rekke.slice(0, 3), spar)
	var fabrikker := 0
	while fabrikker < int(p["maks_fabrikker"]) and Befolkning.sysselsetting(m) < float(p["fabrikk_til"]):
		if not _bygg_i_verste(m, "fabrikk", "arbeid", spar):
			break
		fabrikker += 1
	if rng.randf() < p["vann"]:
		_inno(m, "vann_avlop", spar)
		var s := _verste(m, "vann", func(x): return not x["tiltak"].has("vann"))
		if m.kroner >= 250 + spar:
			_tiltak(m, s, "vann")
	if rng.randf() < p["sporvei"]:
		_forsk(m, ["brolegging", "hestesporvei"], spar)
		var s := _verste(m, "transport", func(x): return not x["tiltak"].has("sporvei"))
		if m.kroner >= 200 + spar:
			_tiltak(m, s, "sporvei")
	if rng.randf() < p["lokale"]:
		_forsk(m, ["folkeskole", "motelokaler"], spar)
		var s := _verste(m, "forhold", func(x): return not x["tiltak"].has("lokale"))
		if m.kroner >= 120 + spar:
			_tiltak(m, s, "lokale")
	if rng.randf() < p["rydd"]:
		for s in m.strok:
			if m.kroner >= 400 + spar:
				_rydd_og_bygg(m, s, "leiegard")
	if rng.randf() < p["vest"]:
		for s in m.strok:
			if s["bydel"] == "vest" and m.kroner >= 100 + spar:
				_bygg(m, s, "park")
	if rng.randf() < p["bolig"]:
		_boliger(m, spar, p["billig_bolig"])


## Den blandede spilleren fra selvtesten.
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


## Bygger der det mangler mest plass til neste periode.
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
