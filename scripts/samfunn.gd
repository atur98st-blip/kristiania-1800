class_name Samfunn
extends RefCounted
## Samfunnsgruppene: hvor mange de er, hvordan de har det, hva de gjør når det
## går galt, og når borgermesteren må gå. Tallene ligger i data/samfunn.json.
##
## Lojalitet, politisk bevissthet og radikalisme følger tanken fra 1814-spillet.
## Radikalisme er kampvilje, og blir først motstand når lojaliteten er under 50.


static func ider(m: Bymodell) -> Array:
	return m.regler_samfunn["grupper"].keys()


static func info(m: Bymodell, id: String) -> Dictionary:
	var ut: Dictionary = m.regler_samfunn["grupper"][id].duplicate()
	ut["id"] = id
	ut["navn"] = m.gruppe(id)["navn"]
	return ut


## Gruppens andel av dem som bor i strøket. Endres når folk flytter, se Bosetting.
static func andel_i(m: Bymodell, s: Dictionary, id: String) -> float:
	if s.has("grupper") and float(s["folk"]) > 0.0:
		return float(s["grupper"][id]) / float(s["folk"])
	return float(m.regler_samfunn["fordeling"][s["bydel"]][id])


static func folk_i(m: Bymodell, s: Dictionary, id: String) -> float:
	return float(s["folk"]) * andel_i(m, s, id)


static func folk(m: Bymodell, id: String) -> float:
	var sum := 0.0
	for s in m.strok:
		sum += folk_i(m, s, id)
	return sum


static func folkeandel(m: Bymodell, id: String) -> float:
	return folk(m, id) / maxf(1.0, Befolkning.folk_totalt(m))


static func stemmeandel(m: Bymodell, id: String) -> float:
	var sum := 0.0
	for annen in ider(m):
		sum += folk(m, annen) * Politikk.stemmerett(m, annen)
	return folk(m, id) * Politikk.stemmerett(m, id) / maxf(1.0, sum)


## Livskvaliteten til gruppen, veid etter hvor de bor.
static func livskvalitet(m: Bymodell, id: String) -> float:
	var gruppe := m.gruppe(id)
	var sum := 0.0
	var vekt := 0.0
	for s in m.strok:
		var n := folk_i(m, s, id)
		sum += Livskvalitet.samlet(m, s["forhold"], gruppe) * n
		vekt += n
	return sum / maxf(1.0, vekt)


## For hvert forhold: verdien der gruppen bor, poengene det trekker ned, og
## strøket der det koster dem mest.
static func behov(m: Bymodell, id: String) -> Array:
	var gruppe := m.gruppe(id)
	var rader := {}
	for v in m.regler_lk["variabler"]:
		rader[v["id"]] = {"id": v["id"], "navn": v["navn"], "vekt": float(gruppe["vekter"][v["id"]]),
				"verdi": 0.0, "tap": 0.0, "verst": {}, "verst_tap": -1.0}
	var vekt := 0.0
	for s in m.strok:
		var n := folk_i(m, s, id)
		vekt += n
		var tap := Livskvalitet.tap(m, s["forhold"], gruppe)
		for navn in rader:
			rader[navn]["verdi"] += float(s["forhold"][navn]) * n
			rader[navn]["tap"] += tap[navn] * n
			if tap[navn] * n > rader[navn]["verst_tap"]:
				rader[navn]["verst_tap"] = tap[navn] * n
				rader[navn]["verst"] = s
	var ut: Array = rader.values()
	for r in ut:
		r["verdi"] /= maxf(1.0, vekt)
		r["tap"] /= maxf(1.0, vekt)
	ut.sort_custom(func(a, b): return a["tap"] > b["tap"])
	return ut


## Andelen av gruppen som bor i slum.
static func slumandel(m: Bymodell, id: String) -> float:
	var sum := 0.0
	for s in m.strok:
		sum += Befolkning.folk_i_slum(m, s) * andel_i(m, s, id)
	return sum / maxf(1.0, folk(m, id))


## Andelen av alle innbyggere som bor i slum.
static func _slum_i_byen(m: Bymodell) -> float:
	var sum := 0.0
	for s in m.strok:
		sum += Befolkning.folk_i_slum(m, s)
	return sum / maxf(1.0, Befolkning.folk_totalt(m))


static func motstand(st: Dictionary) -> float:
	return float(st["radikalisme"]) * clampf((50.0 - float(st["lojalitet"])) / 50.0, 0.0, 1.0)


## Uroen i byen, 0 til 100. Dette er det sanne tallet.
static func uro(m: Bymodell) -> float:
	var sum := 0.0
	for id in ider(m):
		sum += folkeandel(m, id) * motstand(m.stemning[id])
	return clampf(sum * float(m.regler_samfunn["uro"]["skala"]) * Innovasjon.faktor(m, "uro"), 0.0, 100.0)


## Borgermesteren får bare uroen meldt som et intervall.
static func meldt_uro(m: Bymodell) -> Vector2:
	var sann := uro(m)
	var bredde := float(m.regler_samfunn["uro"]["usikkerhet"])
	var skjevhet := sin(m.periode * 2.7 + 1.1) * bredde * 0.6
	return Vector2(clampf(sann + skjevhet - bredde, 0.0, 100.0), clampf(sann + skjevhet + bredde, 0.0, 100.0))


## Bystyrets tillit: lojaliteten til dem som har stemmerett.
static func tillit(m: Bymodell) -> float:
	var sum := 0.0
	for id in ider(m):
		sum += stemmeandel(m, id) * float(m.stemning[id]["lojalitet"])
	return sum


static func start(m: Bymodell) -> void:
	var regler: Dictionary = m.regler_samfunn["stemning"]
	m.stemning = {}
	for id in ider(m):
		var lk := livskvalitet(m, id)
		m.stemning[id] = {"lojalitet": float(regler["start_lojalitet"]), "forventning": lk,
				"bevissthet": float(m.regler_samfunn["grupper"][id]["bevissthet"]), "radikalisme": 5.0}
	m.historie = []
	_noter(m, [])


static func _noter(m: Bymodell, hendelser: Array) -> void:
	var grupper := {}
	for id in ider(m):
		var st: Dictionary = m.stemning[id]
		grupper[id] = {"lojalitet": st["lojalitet"], "radikalisme": st["radikalisme"], "bevissthet": st["bevissthet"],
				"livskvalitet": livskvalitet(m, id), "folk": folk(m, id)}
	m.historie.append({"aar": m.aar(), "grupper": grupper, "uro": uro(m), "tillit": tillit(m),
			"slum": Befolkning.slumkvartaler(m), "hendelser": hendelser})


## Målet lojaliteten beveger seg mot, delt opp så det kan vises.
static func lojalitetsmaal(m: Bymodell, id: String) -> Dictionary:
	var regler: Dictionary = m.regler_samfunn["stemning"]
	var g: Dictionary = m.regler_samfunn["grupper"][id]
	var lk := livskvalitet(m, id)
	var ledige := maxf(0.0, 0.95 - Befolkning.sysselsetting(m))
	var deler := {
		"Utgangspunkt": 50.0,
		"Bedre eller verre enn de er vant til": float(regler["utslag"]) * (lk - float(m.stemning[id]["forventning"])),
		"Livskvaliteten mot det de godtar (%d)" % int(g["terskel"]): float(regler["niva"]) * (lk - float(g["terskel"])),
		"Arbeidsledighet": -float(regler["arbeidsledighet"]) * ledige * float(g["arbeidsutsatt"]) * Innovasjon.faktor(m, "ledighet"),
		"Folk i gruppen som bor i slum": -float(regler["slum"]) * slumandel(m, id),
		"Slum og smittefare i byen": -float(regler["slum_by"]) * _slum_i_byen(m),
		"Innovasjoner de merker direkte": Innovasjon.sum_i(m, "lojalitet", id),
		"Vedtakene dine i sakene": float(m.vedtaksminne.get(id, 0.0)),
		"Vedtak du tok med fullmakt": float(m.fullmaktsminne.get(id, 0.0)),
	}
	var sum := 0.0
	for d in deler.values():
		sum += d
	return {"deler": deler, "maal": clampf(sum, 0.0, 100.0)}


## Ett periodeskifte for alle gruppene.
static func oppdater(m: Bymodell) -> void:
	var regler: Dictionary = m.regler_samfunn["stemning"]
	var maal := {}
	for id in ider(m):
		maal[id] = lojalitetsmaal(m, id)["maal"]
	for id in ider(m):
		var st: Dictionary = m.stemning[id]
		var lk := livskvalitet(m, id)
		st["lojalitet"] += float(regler["tempo"]) * (maal[id] - st["lojalitet"])
		st["forventning"] += float(regler["forventning_tilpasses"]) * (lk - st["forventning"])
		var moter := 0.0
		for s in m.strok:
			if s["tiltak"].has("lokale"):
				moter += folk_i(m, s, id)
		st["bevissthet"] = minf(100.0, st["bevissthet"] + float(regler["bevissthet_per_periode"])
				+ float(regler["bevissthet_slum"]) * slumandel(m, id) + 4.0 * moter / maxf(1.0, folk(m, id))
				+ Innovasjon.sum(m, "bevissthet"))
		if st["lojalitet"] < 50.0:
			var gap := maxf(0.0, folkeandel(m, id) - stemmeandel(m, id)) / maxf(0.001, folkeandel(m, id))
			st["radikalisme"] += float(regler["radikal_vekst"]) * (50.0 - st["lojalitet"]) * (0.4 + st["bevissthet"] / 100.0) * (0.5 + gap) * Innovasjon.faktor(m, "radikal")
		else:
			st["radikalisme"] -= float(regler["radikal_fall"]) * (st["lojalitet"] - 50.0) + 2.0
		st["radikalisme"] = clampf(st["radikalisme"], 0.0, 100.0)
	var blekner := float(regler.get("vedtak_blekner", 0.6))
	for id in m.vedtaksminne.keys():
		m.vedtaksminne[id] = float(m.vedtaksminne[id]) * blekner
	for id in m.fullmaktsminne.keys():
		m.fullmaktsminne[id] = float(m.fullmaktsminne[id]) * blekner


## Det som skjer når tilstandene blir ille nok. Returnerer meldingene.
static func hendelser(m: Bymodell) -> Array:
	var regler: Dictionary = m.regler_samfunn["hendelser"]
	var ut: Array = []
	m.streik = false
	m.skatteflukt = false

	var arbeidere: Dictionary = m.stemning["arbeidere"]
	if arbeidere["radikalisme"] >= float(regler["streik"]["radikalisme"]) and arbeidere["lojalitet"] < float(regler["streik"]["lojalitet"]):
		m.streik = true
		m.privat_arbeid *= 0.97
		m.stemning["kjopmenn"]["lojalitet"] = maxf(0.0, m.stemning["kjopmenn"]["lojalitet"] - 7.0)
		arbeidere["bevissthet"] = minf(100.0, arbeidere["bevissthet"] + 4.0)
		ut.append({"id": "streik", "tittel": "Streik i fabrikkene",
				"tekst": "Arbeiderne har lagt ned arbeidet. Fabrikkene dine gir ingen inntekt denne perioden, og eierne mister tålmodigheten."})

	var verst: Dictionary = {}
	if m.periode - m.sist_utbrudd >= int(regler["sykdom"]["perioder_mellom"]):
		for s in m.strok:
			if s["forhold"]["vann"] > float(regler["sykdom"]["vann"]):
				continue
			if Befolkning.antall(s, "slum") == 0 and s["detaljer"]["utnyttelse"] < 1.05:
				continue
			if verst.is_empty() or s["forhold"]["vann"] < verst["forhold"]["vann"]:
				verst = s
	if not verst.is_empty():
		m.sist_utbrudd = m.periode
		var demping := Innovasjon.faktor(m, "sykdom")
		var dode := roundi(float(verst["folk"]) * float(regler["sykdom"]["andel_dode"]) * demping)
		verst["folk"] = int(verst["folk"]) - dode
		for id in ider(m):
			var andel := folk_i(m, verst, id) / maxf(1.0, folk(m, id))
			m.stemning[id]["lojalitet"] = maxf(0.0, m.stemning[id]["lojalitet"] - float(regler["sykdom"]["lojalitetstap"]) * minf(1.0, andel * 5.0) * demping)
		ut.append({"id": "sykdom", "tittel": "Sykdom i %s" % verst["navn"],
				"tekst": "Dårlig vann og trange rom har gitt et utbrudd. %s mennesker er døde eller har måttet reise." % Bymodell.tusen(dode)})

	var brann := _bybrann(m, regler)
	if not brann.is_empty():
		ut.append(brann)

	if m.stemning["kjopmenn"]["lojalitet"] < float(regler["skatteflukt"]["lojalitet"]):
		m.skatteflukt = true
		ut.append({"id": "skatteflukt", "tittel": "Formuene flytter",
				"tekst": "Flere handelsfolk og fabrikkeiere flytter ut av byen. Skatteinntekten faller så lenge de er misfornøyde."})

	var grense := float(regler["utreise"]["lojalitet"])
	if Befolkning.sysselsetting(m) < float(regler["utreise"]["sysselsetting"]) \
			and (arbeidere["lojalitet"] < grense or m.stemning["dagarbeidere"]["lojalitet"] < grense):
		var reist := 0
		for s in m.strok:
			if Befolkning.er_tilflytterstrok(m, s):
				var n := roundi(float(s["folk"]) * float(regler["utreise"]["andel"]))
				s["folk"] = int(s["folk"]) - n
				reist += n
		ut.append({"id": "utreise", "tittel": "Billett til Amerika",
				"tekst": "Uten arbeid og med lite håp har %s mennesker reist fra byen." % Bymodell.tusen(reist)})
	return ut


## Uten brannvesen brenner det av og til der trehusene og skurene står tettest.
static func _bybrann(m: Bymodell, regler: Dictionary) -> Dictionary:
	var r: Dictionary = regler["brann"]
	if Innovasjon.sum(m, "brannvern") > 0.0 or m.periode < int(r["tidligst"]):
		return {}
	if m.sist_brann >= 0 and m.periode - m.sist_brann < int(r["perioder_mellom"]):
		return {}
	var verst: Dictionary = {}
	var mest := int(r["minste_antall"]) - 1
	for s in m.strok:
		var antall := Befolkning.antall(s, "trehus") + Befolkning.antall(s, "slum")
		if antall > mest:
			verst = s
			mest = antall
	if verst.is_empty():
		return {}
	m.sist_brann = m.periode
	var brent := 0
	for type in ["slum", "trehus"]:
		for t in verst["tomter"]:
			if brent < int(r["kvartaler"]) and t["bygg"] == type:
				t["bygg"] = "lokke"
				t["spiller"] = false
				t["under_bygging"] = false
				t["rives"] = ""
				brent += 1
	for id in ider(m):
		var andel := folk_i(m, verst, id) / maxf(1.0, folk(m, id))
		m.stemning[id]["lojalitet"] = maxf(0.0, m.stemning[id]["lojalitet"] - float(r["lojalitetstap"]) * minf(1.0, andel * 5.0))
	return {"id": "brann", "tittel": "Brann i %s" % verst["navn"],
			"tekst": "Ilden har tatt %d kvartaler med trehus og skur. Folkene står uten tak over hodet. Et brannvesen kunne ha stanset den." % brent}


## Sjekker om borgermesteren må gå. Hver fare gir ett varsel før det er slutt.
static func sjekk_tap(m: Bymodell) -> Array:
	var regler: Dictionary = m.regler_samfunn["tap"]
	var ut: Array = []
	var farer := {
		"opprør": uro(m) >= float(regler["uro_grense"]),
		"mistillit": tillit(m) < float(regler["tillit_grense"]),
	}
	var tekster := {
		"opprør": ["Byen er på randen av opprør",
			"Får du ikke uroen under %d innen neste periode, er tiden din over. Uroen kommer fra grupper som er både sinte og radikale, nå mest %s. Boliger, arbeid og rydding av slum demper den. Politi demper uroen, men gjør arbeiderne sintere." % [
				int(regler["uro_grense"]), _mest_motstand(m)]],
		"mistillit": ["Bystyret truer med mistillit",
			"Får du ikke tilliten over %d innen neste periode, er tiden din over. Tilliten er lojaliteten til dem som har stemmerett. Minst fornøyd er %s. Under Se gruppene står det hva de klager på." % [
				int(regler["tillit_grense"]), _minst_fornoyd_velgere(m)]],
	}
	# Den som har holdt ut til 1911, mister ikke stolen på siste dag. Sluttsiden
	# sier i stedet at byen var på randen.
	if m.periode >= m.siste_periode:
		m.paa_randen = farer.values().has(true)
		m.slutt = "fullført"
		return []
	# Ett felles varsel: er byen i fare to periodeskifter på rad, er det slutt,
	# også om faren har byttet fra mistillit til opprør eller omvendt.
	var varslet := not m.varsler.is_empty()
	var i_fare := false
	for fare in farer:
		if not farer[fare]:
			continue
		i_fare = true
		if varslet:
			if m.slutt == "":
				m.slutt = fare
		else:
			m.varsler[fare] = m.periode
			ut.append({"id": "varsel_" + fare, "tittel": tekster[fare][0], "tekst": tekster[fare][1], "varsel": true})
	if not i_fare:
		m.varsler.clear()
		# Forvarsel: gir eleven en periode ekstra til å snu før det blir alvor.
		var u := uro(m)
		var t := tillit(m)
		var forvarsel: Dictionary = m.regler_samfunn.get("forvarsel", {"uro": 35, "tillit": 39})
		if u >= float(forvarsel["uro"]):
			ut.append({"id": "forvarsel_uro", "tittel": "Uroen vokser",
					"tekst": "Uroen nærmer seg det byen tåler (%d). Mest misnøye er det blant %s. Se gruppene for å finne ut hva de mangler." % [int(regler["uro_grense"]), _mest_motstand(m)]})
		if t < float(forvarsel["tillit"]):
			ut.append({"id": "forvarsel_tillit", "tittel": "Bystyret blir utålmodig",
					"tekst": "Tilliten nærmer seg grensen (%d). Minst fornøyd av dem som har stemmerett er %s." % [int(regler["tillit_grense"]), _minst_fornoyd_velgere(m)]})
	if m.slutt != "":
		# Nye varsler hører ikke hjemme på sluttsiden.
		return []
	return ut


static func _navn_smaa(m: Bymodell, id: String) -> String:
	return str(info(m, id)["kort"]).to_lower()


## Gruppen som bidrar mest til uroen.
static func _mest_motstand(m: Bymodell) -> String:
	var best := ""
	var mest := -1.0
	for id in ider(m):
		var bidrag := folkeandel(m, id) * motstand(m.stemning[id])
		if bidrag > mest:
			mest = bidrag
			best = id
	return _navn_smaa(m, best)


## Den av de store velgergruppene som er minst lojal.
static func _minst_fornoyd_velgere(m: Bymodell) -> String:
	var best := ""
	var minst := INF
	for id in ider(m):
		if stemmeandel(m, id) < 0.15:
			continue
		if float(m.stemning[id]["lojalitet"]) < minst:
			minst = float(m.stemning[id]["lojalitet"])
			best = id
	return _navn_smaa(m, best)


static func periodeskifte(m: Bymodell) -> Array:
	oppdater(m)
	var meldinger := hendelser(m)
	m.beregn()
	meldinger.append_array(sjekk_tap(m))
	_noter(m, meldinger.map(func(x): return x["tittel"]))
	return meldinger


static func stemningsord(lojalitet: float) -> String:
	if lojalitet < 35.0:
		return "sinte"
	if lojalitet < 45.0:
		return "urolige"
	if lojalitet <= 58.0:
		return "rolige"
	return "fornøyde"


## Hva gruppen kan finne på, med grensene og hvor langt det er igjen.
static func trusler(m: Bymodell, id: String) -> Array:
	var r: Dictionary = m.regler_samfunn["hendelser"]
	var st: Dictionary = m.stemning[id]
	var ut: Array = []
	if id == "arbeidere":
		ut.append({"navn": "Streik", "aktiv": m.streik,
				"vilkar": "Når radikalismen er minst %d og lojaliteten under %d. Nå %d og %d." % [r["streik"]["radikalisme"], r["streik"]["lojalitet"], roundi(st["radikalisme"]), roundi(st["lojalitet"])],
				"naer": st["radikalisme"] >= float(r["streik"]["radikalisme"]) * 0.7 or st["lojalitet"] < float(r["streik"]["lojalitet"]) + 5.0})
	if id == "kjopmenn":
		ut.append({"navn": "Formuene flytter", "aktiv": m.skatteflukt,
				"vilkar": "Når lojaliteten er under %d. Nå %d. Skatten faller med %d prosent." % [r["skatteflukt"]["lojalitet"], roundi(st["lojalitet"]), roundi(float(r["skatteflukt"]["skattetap"]) * 100.0)],
				"naer": st["lojalitet"] < float(r["skatteflukt"]["lojalitet"]) + 8.0})
	if id == "arbeidere" or id == "dagarbeidere":
		var syss := Befolkning.sysselsetting(m)
		ut.append({"navn": "Utreise til Amerika", "aktiv": false,
				"vilkar": "Når lojaliteten er under %d og færre enn %d av 100 har arbeid. Nå %d og %d." % [r["utreise"]["lojalitet"], roundi(float(r["utreise"]["sysselsetting"]) * 100.0), roundi(st["lojalitet"]), mini(100, roundi(syss * 100.0))],
				"naer": st["lojalitet"] < float(r["utreise"]["lojalitet"]) + 8.0 and syss < float(r["utreise"]["sysselsetting"]) + 0.03})
	var stemmer := stemmeandel(m, id)
	if stemmer > 0.15:
		ut.append({"navn": "Mistillit i bystyret", "aktiv": m.varsler.has("mistillit"),
				"vilkar": "Gruppen har %d prosent av stemmene. Faller bystyrets tillit under %d, kan du bli avsatt." % [roundi(stemmer * 100.0), m.regler_samfunn["tap"]["tillit_grense"]],
				"naer": st["lojalitet"] < float(m.regler_samfunn["tap"]["tillit_grense"]) + 8.0})
	if folkeandel(m, id) > 0.12:
		ut.append({"navn": "Opprør", "aktiv": m.varsler.has("opprør"),
				"vilkar": "Gruppen er %d prosent av byen. Motstanden deres er %d av 100 og teller med i uroen." % [roundi(folkeandel(m, id) * 100.0), roundi(motstand(st))],
				"naer": motstand(st) >= 12.0})
	return ut
