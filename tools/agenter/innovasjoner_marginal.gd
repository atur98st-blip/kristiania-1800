extends SceneTree
## Balansetest. Lar mange slags spillere spille hele runder og skriver ett
## JSON-objekt per runde (én linje) til --ut, eller til skjermen.
##
## godot --headless --path . --script tools/balanse.gd -- --strategi=tilfeldig --antall=40 --fro=1 --ut=C:/sti/ut.jsonl
## --strategi=alle kjører hver fast strategi én gang og alle tilfeldige --antall ganger.
## --overstyr=C:/sti/endring.json endrer tall i datafilene for kjøringen, se Bymodell.overstyring.
## --detalj=1 tar med tilstanden for hver periode.

const FASTE := ["ingenting", "bare_innovasjoner", "fabrikker", "boliger", "trehus", "vest",
		"vann", "politi", "hamstre", "blandet", "sparsom", "fabrikk_og_bolig", "rydder"]
const TILFELDIGE := ["tilfeldig", "tilfeldig_forsiktig", "tilfeldig_ivrig", "tilfeldig_bygger", "vektet"]

var args := {}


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
	# Innovasjonsagenten: --strategier=a,b  --varianter=alle|basis|id1,id2  --modus=utelat,noytral
	# Varianten "basis" er strategien uendret. For hver innovasjon X:
	#   utelat:X  = X kjøpes aldri (og det som krever X blir sperret), pengene er frie.
	#   noytral:X = X kjøpes som før, men virkningen (alt unntatt laaser_opp) er fjernet.
	# Strategien "kjede:X" kjøper bare X og det X krever, billigst først, ellers ingenting.
	var strategier: Array = str(args.get("strategier", "bare_innovasjoner,blandet")).split(",")
	var moduser: Array = str(args.get("modus", "utelat,noytral")).split(",")
	var ider: Array = []
	var m0 := Bymodell.new()
	m0.last()
	for i in m0.regler_inno["innovasjoner"]:
		ider.append(i["id"])
	var varianter: Array = ["basis"]
	var valgt: String = args.get("varianter", "alle")
	if valgt != "alle":
		varianter = valgt.split(",")
	else:
		for md in moduser:
			for id in ider:
				varianter.append("%s:%s" % [md, id])
	var ut: FileAccess = null
	if args.has("ut"):
		ut = FileAccess.open(args["ut"], FileAccess.WRITE)
	for strategi in strategier:
		var egne: Array = varianter
		if strategi == "kjede":
			# kjede:X med og uten X nøytral, for hver X.
			egne = []
			for id in ider:
				egne.append(["kjede:" + id, "basis"])
				egne.append(["kjede:" + id, "noytral:" + id])
				egne.append(["kjede_uten:" + id, "basis"])
		for v in egne:
			var s: String = strategi
			var variant := ""
			if v is Array:
				s = v[0]
				variant = v[1]
			else:
				variant = v
			_variant = variant
			var res := spill(s, 0)
			res["variant"] = variant
			res.erase("parametre")
			var linje := JSON.stringify(res)
			if ut != null:
				ut.store_line(linje)
			else:
				print(linje)
			printerr("%s %s: %s %d minT %.1f maksU %.1f" % [s, variant, res["slutt"], res["aar"], res["min_tillit"], res["maks_uro"]])
	if ut != null:
		ut.close()
	quit(0)


var _variant := "basis"


func _utelatt(id: String) -> bool:
	return _variant == "utelat:" + id


## Kjeden av krav for en innovasjon, inkludert den selv.
func _kjede(m: Bymodell, id: String, ut: Array = []) -> Array:
	for k in Innovasjon.finn(m, id)["krever"]:
		_kjede(m, k, ut)
	if not ut.has(id):
		ut.append(id)
	return ut


# ---------------------------------------------------------------- runden

var _brukt := {}
var _handlinger := 0


func spill(strategi: String, fro: int) -> Dictionary:
	var m := Bymodell.new()
	m.last()
	if _variant.begins_with("noytral:"):
		var i := Innovasjon.finn(m, _variant.trim_prefix("noytral:"))
		var v := {}
		if i["virkning"].has("laaser_opp"):
			v["laaser_opp"] = i["virkning"]["laaser_opp"]
		i["virkning"] = v
	var maks_motstand := {}
	var tillit_sum := 0.0
	var uro_sum := 0.0
	var reg := Hendelsesregister.new()
	reg.last()
	reg.oppdater(m)
	var rng := RandomNumberGenerator.new()
	rng.seed = fro * 7919 + strategi.hash()
	var p := _parametre(strategi, rng)
	_brukt = {"bygg": 0, "innovasjon": 0, "tiltak": 0, "rydding": 0, "saker": 0}
	var bygg_antall := {}
	var perioder: Array = []
	var hendelser := {}
	var tidligste_varsel := 0
	var maks_uro := 0.0
	var min_tillit := 100.0
	var ubrukt := 0
	var tomme_perioder := 0
	var inntekt_sum := 0
	var innovasjon_aar := {}
	while true:
		var for_kroner := m.kroner
		_handlinger = 0
		_trekk(m, strategi, rng, p)
		_saker(m, reg, rng, p)
		if _handlinger == 0:
			tomme_perioder += 1
		var brukte := for_kroner - m.kroner
		var inn := m.inntekt()
		if not m.neste_periode():
			break
		reg.oppdater(m)
		inntekt_sum += inn
		ubrukt += m.kroner - inn
		for id in m.innovasjoner:
			if not innovasjon_aar.has(id):
				innovasjon_aar[id] = m.aar()
		var uro := Samfunn.uro(m)
		var tillit := Samfunn.tillit(m)
		maks_uro = maxf(maks_uro, uro)
		min_tillit = minf(min_tillit, tillit)
		tillit_sum += tillit
		uro_sum += uro
		for g in Samfunn.ider(m):
			maks_motstand[g] = maxf(float(maks_motstand.get(g, 0.0)), Samfunn.motstand(m.stemning[g]))
		for melding in m.rapport["meldinger"]:
			var id: String = melding["id"]
			hendelser[id] = int(hendelser.get(id, 0)) + 1
			if id.begins_with("varsel") and tidligste_varsel == 0:
				tidligste_varsel = m.aar()
		if args.has("detalj"):
			var grupper := {}
			for g in Samfunn.ider(m):
				grupper[g] = [roundi(Samfunn.livskvalitet(m, g)), roundi(m.stemning[g]["lojalitet"]),
						roundi(m.stemning[g]["radikalisme"]), roundi(m.stemning[g]["bevissthet"])]
			perioder.append({"aar": m.aar(), "kroner_for": for_kroner, "brukt": brukte, "handlinger": _handlinger,
					"inntekt": inn, "uro": snappedf(uro, 0.1), "tillit": snappedf(tillit, 0.1),
					"slum": Befolkning.slumkvartaler(m), "folk": Befolkning.folk_totalt(m),
					"syss": snappedf(Befolkning.sysselsetting(m), 0.001), "grupper": grupper,
					"hendelser": m.rapport["meldinger"].map(func(x): return x["id"])})
		if m.slutt != "":
			break
	for s in m.strok:
		for t in s["tomter"]:
			if t["spiller"]:
				bygg_antall[t["bygg"]] = int(bygg_antall.get(t["bygg"], 0)) + 1
	var lojalitet := {}
	var radikal := {}
	var lk := {}
	for g in Samfunn.ider(m):
		lojalitet[g] = roundi(m.stemning[g]["lojalitet"])
		radikal[g] = roundi(m.stemning[g]["radikalisme"])
		lk[g] = roundi(Samfunn.livskvalitet(m, g))
	var tiltak := 0
	for s in m.strok:
		tiltak += s["tiltak"].size()
	return {
		"strategi": strategi, "fro": fro, "parametre": p, "slutt": m.slutt, "aar": m.aar(), "periode": m.periode,
		"uro": snappedf(Samfunn.uro(m), 0.1), "tillit": snappedf(Samfunn.tillit(m), 0.1),
		"maks_uro": snappedf(maks_uro, 0.1), "min_tillit": snappedf(min_tillit, 0.1),
		"tidligste_varsel": tidligste_varsel, "slum": Befolkning.slumkvartaler(m),
		"folk": Befolkning.folk_totalt(m), "syss": snappedf(Befolkning.sysselsetting(m), 0.001),
		"kroner_slutt": m.kroner, "inntekt_sum": inntekt_sum,
		"snitt_ubrukt": roundi(ubrukt / maxf(1.0, m.periode)), "tomme_perioder": tomme_perioder,
		"brukt": _brukt.duplicate(), "bygg": bygg_antall, "tiltak": tiltak,
		"innovasjoner": innovasjon_aar, "hendelser": hendelser,
		"lojalitet": lojalitet, "radikalisme": radikal, "livskvalitet": lk,
		"saker_besvart": reg.journal.size(), "saker_ventende": reg.ventende.size(),
		"snitt_tillit": snappedf(tillit_sum / maxf(1.0, m.periode), 0.1), "snitt_uro": snappedf(uro_sum / maxf(1.0, m.periode), 0.1),
		"maks_motstand": maks_motstand,
		"perioder": perioder,
	}


# ---------------------------------------------------------------- handlinger
## Alle kjøp går gjennom disse, så pengebruken kan telles.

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
	if m.slumtomter(s).is_empty() or m.kroner < m.ryddepris() + m.byggepris(s, type):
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
	if _utelatt(id):
		return false
	if i.is_empty() or Innovasjon.status(m, id) != "mulig" or m.kroner < int(i["pris"]) + spar:
		return false
	if not Innovasjon.ta_i_bruk(m, id):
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
			if reg.velg(m, id, nr):
				_brukt["saker"] += for_ - m.kroner
				_handlinger += 1
				break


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
		_ when strategi.begins_with("kjede:"):
			var kj := _kjede(m, strategi.trim_prefix("kjede:"), [])
			kj.sort_custom(func(a, b): return int(Innovasjon.finn(m, a)["pris"]) < int(Innovasjon.finn(m, b)["pris"]))
			_forsk(m, kj, 0)
		_ when strategi.begins_with("kjede_uten:"):
			var x := strategi.trim_prefix("kjede_uten:")
			var kj := _kjede(m, x, [])
			kj.erase(x)
			kj.sort_custom(func(a, b): return int(Innovasjon.finn(m, a)["pris"]) < int(Innovasjon.finn(m, b)["pris"]))
			_forsk(m, kj, 0)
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
