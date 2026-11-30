extends SceneTree
## Elevagenten: simulerte Vg3-elever og en redningsspiller.
## Lager NYE filer, endrer ingenting i prosjektet.
##
## godot --headless --path . --script tools/agenter/elev_profiler.gd -- --profil=alle --antall=50 --fro=1 --ut=C:/sti/ut.jsonl
## --profil=<navn>|alle   --overstyr=<json>   --redning=1 (test gjenoppretting ved første varsel)
## --kandidater=N (antall kandidater redningsspilleren prøver per kjøp, standard 40)

const PROFILER := ["bruker_alt", "favoritt", "pynt", "lappen", "treet", "ignorer_saker",
		"svarer_saker", "sparer", "rask"]

var args := {}
var _brukt := {}
var _handlinger := 0


func _init() -> void:
	for a in OS.get_cmdline_user_args():
		var deler := a.trim_prefix("--").split("=", true, 1)
		args[deler[0]] = deler[1] if deler.size() > 1 else "1"
	if args.has("overstyr"):
		var lest = JSON.parse_string(FileAccess.get_file_as_string(args["overstyr"]))
		if lest is Dictionary:
			Bymodell.overstyring = lest
		else:
			printerr("Kunne ikke lese overstyring fra ", args["overstyr"])
			quit(2)
			return
	var profil: String = args.get("profil", "alle")
	var antall := int(args.get("antall", "10"))
	var fro := int(args.get("fro", "1"))
	var ut: FileAccess = null
	if args.has("ut"):
		ut = FileAccess.open(args["ut"], FileAccess.WRITE)
	var liste: Array = PROFILER if profil == "alle" else profil.split(",")
	for p in liste:
		for i in antall:
			var res := spill(p, fro + i)
			var linje := JSON.stringify(res)
			if ut != null:
				ut.store_line(linje)
				ut.flush()
			else:
				print(linje)
			printerr("%s/%d: %s %d varsel=%d %s" % [p, fro + i, res["slutt"], res["aar"], res["tidligste_varsel"],
					str(res.get("redning", {}).get("utfall", ""))])
	if ut != null:
		ut.close()
	quit(0)


# ---------------------------------------------------------------- kopi av modellen

func kopi(m: Bymodell) -> Bymodell:
	var n := Bymodell.new()
	for p in m.get_property_list():
		if not (int(p["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE):
			continue
		var navn: String = p["name"]
		var v = m.get(navn)
		if navn in ["data", "oppsett", "regler_folk", "regler_lk", "regler_samfunn", "regler_inno"]:
			n.set(navn, v)
		elif v is Dictionary or v is Array:
			n.set(navn, v.duplicate(true))
		else:
			n.set(navn, v)
	return n


# ---------------------------------------------------------------- runden

func _tilstand(m: Bymodell) -> Dictionary:
	return {"uro": snappedf(Samfunn.uro(m), 0.1), "tillit": snappedf(Samfunn.tillit(m), 0.1)}


func spill(profil: String, fro: int) -> Dictionary:
	var m := Bymodell.new()
	m.last()
	var reg := Hendelsesregister.new()
	reg.last()
	reg.oppdater(m)
	var rng := RandomNumberGenerator.new()
	rng.seed = fro * 104729 + profil.hash()
	var p := _parametre(profil, rng)
	_brukt = {"bygg": 0, "innovasjon": 0, "tiltak": 0, "rydding": 0, "saker": 0}
	var perioder: Array = []
	var tidligste_varsel := 0
	var varsel_periode := -1
	var varsler: Array = []
	var redning := {}
	var tomme := 0
	var fattige := 0
	var rike := 0
	while true:
		var for_kroner := m.kroner
		var billigst := _billigste_mulige(m)
		_handlinger = 0
		_trekk(m, profil, rng, p)
		_saker(m, reg, rng, p)
		if _handlinger == 0:
			tomme += 1
		if for_kroner < billigst:
			fattige += 1
		var inn := m.inntekt()
		if not m.neste_periode():
			break
		reg.oppdater(m)
		var fikk_varsel := false
		for melding in m.rapport["meldinger"]:
			var id: String = melding["id"]
			if id.begins_with("varsel"):
				varsler.append([m.aar(), id])
				fikk_varsel = true
				if tidligste_varsel == 0:
					tidligste_varsel = m.aar()
					varsel_periode = m.periode
		var mulige := _antall_mulige(m)
		if m.kroner >= 1500:
			rike += 1
		perioder.append({"aar": m.aar(), "for": for_kroner, "brukt": for_kroner - m.kroner + inn, "h": _handlinger,
				"inn": inn, "kroner": m.kroner, "mulige": mulige, "uro": snappedf(Samfunn.uro(m), 0.1),
				"tillit": snappedf(Samfunn.tillit(m), 0.1), "slum": Befolkning.slumkvartaler(m),
				"syss": snappedf(Befolkning.sysselsetting(m), 0.001),
				"loj": _gruppetall(m, "lojalitet"), "rad": _gruppetall(m, "radikalisme"),
				"hend": m.rapport["meldinger"].map(func(x): return x["id"])})
		var forvarsel := args.has("forvarsel") and (Samfunn.uro(m) >= float(args["forvarsel"]) or Samfunn.tillit(m) < float(args.get("forvarsel_tillit", "39")))
		if (fikk_varsel or forvarsel) and redning.is_empty() and args.has("redning") and m.slutt == "":
			redning = _redning(m)
		if m.slutt != "":
			break
	return {"profil": profil, "fro": fro, "parametre": p, "slutt": m.slutt, "aar": m.aar(), "periode": m.periode,
			"tidligste_varsel": tidligste_varsel, "varsler": varsler, "uro": snappedf(Samfunn.uro(m), 0.1),
			"tillit": snappedf(Samfunn.tillit(m), 0.1), "slum": Befolkning.slumkvartaler(m),
			"kroner_slutt": m.kroner, "tomme": tomme, "fattige": fattige, "rike": rike,
			"brukt": _brukt.duplicate(), "innovasjoner": m.innovasjoner.keys(), "redning": redning,
			"perioder": perioder}


func _gruppetall(m: Bymodell, felt: String) -> Dictionary:
	var ut := {}
	for g in Samfunn.ider(m):
		ut[g.substr(0, 3)] = roundi(m.stemning[g][felt])
	return ut


## Hvor mange ulike ting spilleren har råd til nå (bygg, innovasjoner, tiltak).
func _antall_mulige(m: Bymodell) -> int:
	var n := 0
	for b in m.oppsett["bygg"]:
		if m.er_laast_opp(b) and m.kroner >= int(b["pris"]):
			n += 1
	for t in m.oppsett["tiltak"]:
		if m.er_laast_opp(t) and m.kroner >= int(t["pris"]):
			n += 1
	for id in _alle_inno(m):
		if Innovasjon.status(m, id) == "mulig" and m.kroner >= int(Innovasjon.finn(m, id)["pris"]):
			n += 1
	return n


func _billigste_mulige(m: Bymodell) -> int:
	var minst := 100000
	for b in m.oppsett["bygg"]:
		if m.er_laast_opp(b):
			minst = mini(minst, int(b["pris"]))
	return minst


# ---------------------------------------------------------------- redningsspilleren

## Fra tilstanden rett etter første varsel: prøver gjør-ingenting og en grådig
## redningsspiller som ser én periode fram. Spiller videre ut spillet.
func _redning(m0: Bymodell) -> Dictionary:
	var ut := {"aar": m0.aar(), "periode": m0.periode, "kroner": m0.kroner, "varsel": m0.varsler.keys(),
			"for": _tilstand(m0), "inntekt": m0.inntekt(),
			"loj": _gruppetall(m0, "lojalitet"), "rad": _gruppetall(m0, "radikalisme"),
			"bev": _gruppetall(m0, "bevissthet")}
	# Enkel redning: alle pengene på fabrikker der arbeidet er dårligst, så boliger.
	var h := kopi(m0)
	ut["enkel_kjop"] = _enkel_redning(h)
	h.neste_periode()
	ut["enkel_neste"] = _tilstand(h)
	ut["enkel_slutt"] = h.slutt
	if args["redning"] == "billig":
		var ing0 := kopi(m0)
		ing0.neste_periode()
		ut["ingenting_neste"] = _tilstand(ing0)
		ut["ingenting_slutt"] = ing0.slutt
		return ut
	# Ingenting.
	var ing := kopi(m0)
	ing.neste_periode()
	ut["ingenting_neste"] = _tilstand(ing)
	ut["ingenting_slutt"] = ing.slutt
	# Redning med ubegrensede penger (er det i det hele tatt mulig?).
	var rik := kopi(m0)
	rik.kroner += 5000
	var kjop_rik := _gradig(rik, 10, false, 25)
	rik.neste_periode()
	ut["rik_neste"] = _tilstand(rik)
	ut["rik_slutt"] = rik.slutt
	ut["rik_kjop"] = kjop_rik
	# Redning med de pengene som finnes.
	var r := kopi(m0)
	var kjop := _gradig(r, 12, true, 25)
	r.neste_periode()
	ut["neste"] = _tilstand(r)
	ut["kjop"] = kjop
	ut["overlevde_neste"] = r.slutt == "" or r.slutt == "fullført"
	# Spill videre med redningsspilleren.
	var forlop: Array = [[r.aar(), ut["neste"]["uro"], ut["neste"]["tillit"], r.slutt]]
	while r.slutt == "":
		_gradig(r, 3, false, 14)
		if not r.neste_periode():
			break
		forlop.append([r.aar(), snappedf(Samfunn.uro(r), 0.1), snappedf(Samfunn.tillit(r), 0.1), r.slutt])
	ut["forlop"] = forlop
	ut["utfall"] = "%s %d" % [r.slutt, r.aar()]
	return ut


func _enkel_redning(m: Bymodell) -> int:
	var n := 0
	for i in 40:
		var ok := false
		if Befolkning.sysselsetting(m) < 0.96 and m.kroner >= int(m.byggvalg("fabrikk")["pris"]):
			var liste: Array = m.strok.filter(func(s): return not m.ledige_tomter(s).is_empty())
			liste.sort_custom(func(a, b): return a["forhold"]["arbeid"] < b["forhold"]["arbeid"])
			if not liste.is_empty():
				ok = not m.invester(liste[0], "fabrikk").is_empty()
		if not ok:
			var slum: Array = m.strok.filter(func(s): return not m.slumtomter(s).is_empty())
			if not slum.is_empty():
				ok = _rydd_og_bygg(m, slum[0], "leiegard")
		if not ok:
			break
		n += 1
	return n


## Fare-score etter ett periodeskifte: hvor langt unna begge grensene (større er bedre).
func _score(m: Bymodell) -> float:
	var t: Dictionary = m.regler_samfunn["tap"]
	var u := float(t["uro_grense"]) - Samfunn.uro(m)
	var ti := Samfunn.tillit(m) - float(t["tillit_grense"])
	return minf(u, ti) + 0.05 * (u + ti)


func _kandidater(m: Bymodell) -> Array:
	var ut: Array = []
	for id in _alle_inno(m):
		if Innovasjon.status(m, id) == "mulig" and m.kroner >= int(Innovasjon.finn(m, id)["pris"]):
			ut.append(["inno", id, ""])
	var etter := func(forhold: String, n: int, krav: Callable) -> Array:
		var liste: Array = m.strok.filter(func(s): return krav.call(s))
		liste.sort_custom(func(a, b): return a["forhold"][forhold] < b["forhold"][forhold])
		return liste.slice(0, n)
	for s in etter.call("arbeid", 4, func(s): return not m.ledige_tomter(s).is_empty()):
		ut.append(["bygg", "fabrikk", s["id"]])
	var fordelt := Befolkning.fordeling(m, Befolkning.tilflytting_neste(m))
	var mangel: Array = m.strok.filter(func(s): return Befolkning.mangler(m, s, fordelt) > 0)
	mangel.sort_custom(func(a, b): return Befolkning.mangler(m, a, fordelt) > Befolkning.mangler(m, b, fordelt))
	for s in mangel.slice(0, 3):
		for type in ["arbeiderbolig", "leiegard", "trehus"]:
			ut.append(["bolig", type, s["id"]])
	var slum: Array = m.strok.filter(func(s): return not m.slumtomter(s).is_empty())
	slum.sort_custom(func(a, b): return m.slumtomter(a).size() > m.slumtomter(b).size())
	for s in slum.slice(0, 3):
		ut.append(["rydd", "arbeiderbolig" if m.innovasjoner.has("arbeiderboliger") else "leiegard", s["id"]])
	for s in etter.call("vann", 4, func(s): return not s["tiltak"].has("vann")):
		ut.append(["tiltak", "vann", s["id"]])
	for s in etter.call("transport", 3, func(s): return not s["tiltak"].has("sporvei")):
		ut.append(["tiltak", "sporvei", s["id"]])
	for s in etter.call("forhold", 3, func(s): return not s["tiltak"].has("lokale")):
		ut.append(["tiltak", "lokale", s["id"]])
	for s in etter.call("luft", 2, func(s): return not m.ledige_tomter(s).is_empty()):
		ut.append(["bygg", "park", s["id"]])
	for s in etter.call("gront", 2, func(s): return not m.ledige_tomter(s).is_empty() and s["bydel"] == "vest"):
		ut.append(["bygg", "park", s["id"]])
	var maks := int(args.get("kandidater", "40"))
	return ut.slice(0, maks)


func _utfor(m: Bymodell, k: Array) -> bool:
	var s := m.strok_med_id(k[2]) if k[2] != "" else {}
	match k[0]:
		"inno":
			return Innovasjon.ta_i_bruk(m, k[1])
		"bygg", "bolig":
			if s.is_empty() or m.ledige_tomter(s).is_empty():
				if k[0] == "bolig" and not s.is_empty():
					return _rydd_og_bygg(m, s, k[1])
				return false
			return not m.invester(s, k[1]).is_empty()
		"rydd":
			return _rydd_og_bygg(m, s, k[1])
		"tiltak":
			return m.innfor_tiltak(s, k[1])
	return false


## Kjøper det som gir best score etter neste periodeskifte, til pengene er brukt
## eller ingenting hjelper lenger. Ser også to perioder fram når det er råd.
func _gradig(m: Bymodell, maks_kjop: int, dyp := true, maks_k := 40) -> Array:
	var kjopt: Array = []
	var basis := kopi(m)
	basis.neste_periode()
	var naa := _score(basis) + (0.3 * _score2(basis) if dyp else 0.0)
	for runde in maks_kjop:
		var best: Array = []
		var best_score := naa
		for k in _kandidater(m).slice(0, maks_k):
			var prove := kopi(m)
			if not _utfor(prove, k):
				continue
			prove.neste_periode()
			var sc := _score(prove) + (0.3 * _score2(prove) if dyp else 0.0)
			if sc > best_score + 0.01:
				best_score = sc
				best = k
		if best.is_empty():
			break
		_utfor(m, best)
		kjopt.append("%s:%s:%s" % best)
		naa = best_score
	return kjopt


## Hvordan det går perioden etter, hvis ingenting mer gjøres.
func _score2(m: Bymodell) -> float:
	if m.slutt != "" or m.periode >= m.siste_periode:
		return _score(m)
	var k := kopi(m)
	k.neste_periode()
	return _score(k)


# ---------------------------------------------------------------- handlinger

func _bygg(m: Bymodell, s: Dictionary, type: String) -> bool:
	if s.is_empty():
		return false
	var pris := m.byggepris(s, type)
	if m.invester(s, type).is_empty():
		return false
	_brukt["bygg"] += pris
	_handlinger += 1
	return true


func _rydd_og_bygg(m: Bymodell, s: Dictionary, type: String) -> bool:
	if s.is_empty() or m.slumtomter(s).is_empty() or m.kroner < m.ryddepris() + m.byggepris(s, type):
		return false
	if not m.er_laast_opp(m.byggvalg(type)):
		return false
	var tomt: Dictionary = m.slumtomter(s)[0]
	if not m.rydd(s, tomt):
		return false
	_brukt["rydding"] += m.ryddepris()
	_handlinger += 1
	var pris := m.byggepris(s, type)
	if m.bygg(s, tomt, type):
		_brukt["bygg"] += pris
		_handlinger += 1
		return true
	return false


func _tiltak(m: Bymodell, s: Dictionary, id: String) -> bool:
	if s.is_empty():
		return false
	var pris := int(m.tiltaksvalg(id).get("pris", 0))
	if not m.innfor_tiltak(s, id):
		return false
	_brukt["tiltak"] += pris
	_handlinger += 1
	return true


func _inno(m: Bymodell, id: String, spar := 0) -> bool:
	var i := Innovasjon.finn(m, id)
	if i.is_empty() or Innovasjon.status(m, id) != "mulig" or m.kroner < int(i["pris"]) + spar:
		return false
	if not Innovasjon.ta_i_bruk(m, id):
		return false
	_brukt["innovasjon"] += int(i["pris"])
	_handlinger += 1
	return true


func _alle_inno(m: Bymodell) -> Array:
	return m.regler_inno["innovasjoner"].map(func(i): return i["id"])


func _saker(m: Bymodell, reg: Hendelsesregister, rng: RandomNumberGenerator, p: Dictionary) -> void:
	var modus := str(p.get("saker", "tilfeldig"))
	if modus == "ignorer":
		return
	for id in reg.ventende.duplicate():
		if rng.randf() > float(p.get("sak_sjanse", 1.0)):
			continue
		var valg: Array = reg.saker[id]["valg"]
		var rekke: Array = range(valg.size())
		if modus == "tilfeldig":
			rekke.shuffle()
		for nr in rekke:
			var for_ := m.kroner
			if reg.velg(m, id, nr):
				_brukt["saker"] += for_ - m.kroner
				_handlinger += 1
				break


# ---------------------------------------------------------------- profilene

const SENTRUM := ["kvadraturen", "vika", "hammersborg"]
const ALLE_STROK := ["kvadraturen", "vika", "hammersborg", "grunerlokka", "sagene", "gronland", "vaterland",
		"homansbyen", "rodelokka", "kampen", "valerenga"]


func _parametre(profil: String, rng: RandomNumberGenerator) -> Dictionary:
	match profil:
		"bruker_alt":
			return {"saker": "tilfeldig", "vekt_bygg": rng.randf_range(0.4, 0.8), "vekt_inno": rng.randf_range(0.1, 0.4)}
		"favoritt":
			var fav: String = SENTRUM[rng.randi_range(0, 2)] if rng.randf() < 0.6 else ALLE_STROK[rng.randi_range(0, ALLE_STROK.size() - 1)]
			return {"saker": "tilfeldig", "strok": fav, "handlinger": rng.randi_range(2, 8)}
		"pynt":
			return {"saker": "tilfeldig", "handlinger": rng.randi_range(2, 8), "vest": rng.randf_range(0.3, 0.9),
					"hageby_jakt": rng.randf() < 0.6}
		"lappen":
			return {"saker": "tilfeldig", "handlinger": rng.randi_range(1, 6), "gruppe": "verste" if rng.randf() < 0.5 else "arbeidere"}
		"treet":
			return {"saker": "tilfeldig", "rekke": "kolonne" if rng.randf() < 0.5 else "rad",
					"bygg_etter": rng.randf() < 0.5}
		"ignorer_saker", "svarer_saker":
			return {"saker": "ignorer" if profil == "ignorer_saker" else "tilfeldig", "handlinger": rng.randi_range(2, 7),
					"spar": rng.randi_range(0, 200)}
		"sparer":
			return {"saker": "tilfeldig", "mal": rng.randi_range(500, 1200), "sak_sjanse": 0.5}
		"rask":
			return {"saker": "tilfeldig", "handlinger": rng.randi_range(1, 2), "sak_sjanse": 0.3}
	return {"saker": "tilfeldig"}


func _trekk(m: Bymodell, profil: String, rng: RandomNumberGenerator, p: Dictionary) -> void:
	match profil:
		"bruker_alt":
			_tilfeldig(m, rng, 200, 0, p["vekt_bygg"], p["vekt_inno"])
		"favoritt":
			_favoritt(m, rng, p)
		"pynt":
			_pynt(m, rng, p)
		"lappen":
			_lappen(m, rng, p)
		"treet":
			_treet(m, rng, p)
		"ignorer_saker", "svarer_saker":
			_tilfeldig(m, rng, int(p["handlinger"]), int(p["spar"]), 0.5, 0.25)
		"sparer":
			_sparer(m, rng, p)
		"rask":
			_tilfeldig(m, rng, int(p["handlinger"]), 0, 0.55, 0.25)


## Klikker rundt uten plan til handlingene eller pengene er brukt.
func _tilfeldig(m: Bymodell, rng: RandomNumberGenerator, handlinger: int, spar: int, vb: float, vi: float) -> void:
	var gjort := 0
	for forsok in 300:
		if gjort >= handlinger or m.kroner <= spar or m.kroner < 60:
			return
		var r := rng.randf()
		var s: Dictionary = m.strok[rng.randi_range(0, m.strok.size() - 1)]
		var ok := false
		if r < vb:
			var typer: Array = m.oppsett["bygg"].filter(func(b): return m.er_laast_opp(b)).map(func(b): return b["id"])
			ok = _bygg(m, s, typer[rng.randi_range(0, typer.size() - 1)])
		elif r < vb + vi:
			var mulige: Array = _alle_inno(m).filter(func(id): return Innovasjon.status(m, id) == "mulig")
			if not mulige.is_empty():
				ok = _inno(m, mulige[rng.randi_range(0, mulige.size() - 1)])
		elif r < vb + vi + 0.8 * (1.0 - vb - vi):
			var tiltak: Array = m.oppsett["tiltak"].filter(func(t): return m.er_laast_opp(t)).map(func(t): return t["id"])
			if not tiltak.is_empty():
				ok = _tiltak(m, s, tiltak[rng.randi_range(0, tiltak.size() - 1)])
		else:
			ok = _rydd_og_bygg(m, s, "leiegard" if rng.randf() < 0.5 else "trehus")
		if ok:
			gjort += 1


## Bygger bare i favorittstrøket (alt mulig), og tar innovasjoner som låser opp tiltak der.
func _favoritt(m: Bymodell, rng: RandomNumberGenerator, p: Dictionary) -> void:
	var s := m.strok_med_id(p["strok"])
	if s.is_empty():
		return
	var gjort := 0
	for forsok in 40:
		if gjort >= int(p["handlinger"]) or m.kroner < 60:
			return
		var r := rng.randf()
		var ok := false
		if r < 0.55:
			var typer: Array = m.oppsett["bygg"].filter(func(b): return m.er_laast_opp(b)).map(func(b): return b["id"])
			var type: String = typer[rng.randi_range(0, typer.size() - 1)]
			ok = _bygg(m, s, type) or _rydd_og_bygg(m, s, type)
		elif r < 0.8:
			for t in ["vann", "sporvei", "lokale"]:
				if _tiltak(m, s, t):
					ok = true
					break
		else:
			for id in ["vann_avlop", "brolegging", "hestesporvei", "folkeskole", "motelokaler"]:
				if _inno(m, id):
					ok = true
					break
		if ok:
			gjort += 1


## Det som ser fint ut: parker (helst i vest), og jakter på hagebyene.
func _pynt(m: Bymodell, rng: RandomNumberGenerator, p: Dictionary) -> void:
	if p["hageby_jakt"]:
		for id in ["byggeforskrifter", "vann_avlop", "arbeiderboliger", "brolegging", "brannvesen", "hestesporvei",
				"elektrisitetsverk", "leiegarder", "elektrisk_trikk", "hageby"]:
			if _inno(m, id):
				break
	var gjort := 0
	for forsok in 40:
		if gjort >= int(p["handlinger"]) or m.kroner < 100:
			return
		var kandidater: Array = m.strok.filter(func(s): return not m.ledige_tomter(s).is_empty())
		if kandidater.is_empty():
			return
		if rng.randf() < float(p["vest"]):
			var vest: Array = kandidater.filter(func(s): return s["bydel"] == "vest")
			if not vest.is_empty():
				kandidater = vest
		var s: Dictionary = kandidater[rng.randi_range(0, kandidater.size() - 1)]
		var type := "park"
		if m.innovasjoner.has("hageby") and rng.randf() < 0.6:
			type = "hageby"
		elif rng.randf() < 0.25:
			type = "leiegard"
		if _bygg(m, s, type):
			gjort += 1


## Følger "Det største problemet" i samfunnsvinduet.
const RAAD := {
	"bolig": ["", "arbeiderboliger"], "vann": ["vann", "vann_avlop"], "luft": ["", "tuberkulose"],
	"arbeid": ["", "arbeidsformidling"], "forhold": ["lokale", "motelokaler"], "transport": ["sporvei", "hestesporvei"],
	"gront": ["", ""],
}
const FORLOPERE := {"arbeiderboliger": ["byggeforskrifter"], "vann_avlop": [], "tuberkulose": ["distriktslege", "vann_avlop", "badeanstalt", "byggeforskrifter"],
		"arbeidsformidling": ["folkeskole", "motelokaler"], "motelokaler": ["folkeskole"], "hestesporvei": ["brolegging"]}


func _lappen(m: Bymodell, rng: RandomNumberGenerator, p: Dictionary) -> void:
	for gjort in int(p["handlinger"]):
		if m.kroner < 60:
			return
		var gruppe := "arbeidere"
		if p["gruppe"] == "verste":
			var minst := 999.0
			for g in Samfunn.ider(m):
				if m.stemning[g]["lojalitet"] < minst:
					minst = m.stemning[g]["lojalitet"]
					gruppe = g
		var behov := Samfunn.behov(m, gruppe)
		var ok := false
		for b in behov.slice(0, 3):
			var s: Dictionary = b["verst"]
			var raad: Array = RAAD[b["id"]]
			if raad[0] != "" and not s["tiltak"].has(raad[0]):
				if m.innovasjoner.has(m.tiltaksvalg(raad[0])["krever"]):
					ok = _tiltak(m, s, raad[0])
			if not ok and raad[1] != "" and not m.innovasjoner.has(raad[1]):
				for id in FORLOPERE.get(raad[1], []) + [raad[1]]:
					if _inno(m, id):
						ok = true
						break
			if not ok:
				match b["id"]:
					"bolig":
						var type := "arbeiderbolig" if m.innovasjoner.has("arbeiderboliger") else "leiegard"
						ok = _bygg(m, s, type) or _rydd_og_bygg(m, s, type) or _bygg(m, s, "trehus")
					"arbeid":
						ok = _bygg(m, s, "fabrikk")
					"luft", "gront":
						ok = _bygg(m, s, "park")
			if ok:
				break
		if not ok:
			return


## Kjøper innovasjonene i den rekkefølgen de står i treet.
func _treet(m: Bymodell, rng: RandomNumberGenerator, p: Dictionary) -> void:
	var rekke: Array = m.regler_inno["innovasjoner"].duplicate()
	if p["rekke"] == "rad":
		var kat := ["bygg", "transport", "infrastruktur", "helse", "samfunn"]
		rekke.sort_custom(func(a, b): return int(a["trinn"]) * 10 + kat.find(a["kategori"]) < int(b["trinn"]) * 10 + kat.find(b["kategori"]))
	for i in rekke:
		_inno(m, i["id"])
	if p["bygg_etter"]:
		_tilfeldig(m, rng, 3, 0, 0.7, 0.0)


## Sparer til målet, og kjøper så de dyreste tingene.
func _sparer(m: Bymodell, rng: RandomNumberGenerator, p: Dictionary) -> void:
	if m.kroner < int(p["mal"]):
		return
	for forsok in 20:
		if m.kroner < 200:
			return
		var valg: Array = []
		for id in _alle_inno(m):
			if Innovasjon.status(m, id) == "mulig" and m.kroner >= int(Innovasjon.finn(m, id)["pris"]):
				valg.append([int(Innovasjon.finn(m, id)["pris"]), "inno", id])
		for b in m.oppsett["bygg"]:
			if m.er_laast_opp(b) and int(b["pris"]) >= 180:
				valg.append([int(b["pris"]), "bygg", b["id"]])
		for t in m.oppsett["tiltak"]:
			if m.er_laast_opp(t) and int(t["pris"]) >= 200:
				valg.append([int(t["pris"]), "tiltak", t["id"]])
		valg = valg.filter(func(v): return v[0] <= m.kroner)
		if valg.is_empty():
			return
		valg.sort_custom(func(a, b): return a[0] > b[0])
		var v: Array = valg[rng.randi_range(0, mini(1, valg.size() - 1))]
		var s: Dictionary = m.strok[rng.randi_range(0, m.strok.size() - 1)]
		match v[1]:
			"inno":
				_inno(m, v[2])
			"bygg":
				if not _bygg(m, s, v[2]):
					return
			"tiltak":
				if not _tiltak(m, s, v[2]):
					var uten: Array = m.strok.filter(func(x): return not x["tiltak"].has(v[2]))
					if uten.is_empty() or not _tiltak(m, uten[0], v[2]):
						return
