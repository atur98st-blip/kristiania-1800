class_name Innovasjon
extends RefCounted
## Innovasjonene: hva som kreves, hva som er tatt i bruk, og hva de virker på.
## Alt ligger i data/innovasjoner.json.


static func finn(m: Bymodell, id: String) -> Dictionary:
	for i in m.regler_inno["innovasjoner"]:
		if i["id"] == id:
			return i
	return {}


## "tatt", "paa_vei", "mulig", "for_tidlig" eller "sperret".
static func status(m: Bymodell, id: String) -> String:
	if m.innovasjoner.has(id):
		return "tatt"
	if m.under_arbeid.has(id):
		return "paa_vei"
	if not mangler(m, id).is_empty():
		return "sperret"
	return "for_tidlig" if m.aar() < tidligst(m, id) else "mulig"


## Året teknologien tidligst fantes. 0 betyr at den fantes fra start.
static func tidligst(m: Bymodell, id: String) -> int:
	return int(finn(m, id).get("tidligst", 0))


## Kravene som ikke er oppfylt ennå.
static func mangler(m: Bymodell, id: String) -> Array:
	return finn(m, id)["krever"].filter(func(k): return not m.innovasjoner.has(k))


static func navn(m: Bymodell, id: String) -> String:
	return finn(m, id).get("navn", id)


## Betaler for innovasjonen. De fleste virker først fra neste periode.
static func ta_i_bruk(m: Bymodell, id: String) -> bool:
	var i := finn(m, id)
	if i.is_empty() or m.slutt != "" or status(m, id) != "mulig" or m.kroner < int(i["pris"]):
		return false
	m.kroner -= int(i["pris"])
	Politikk.betal(m, "innovasjon:" + id)
	if int(i["perioder"]) <= 0:
		m.innovasjoner[id] = true
		m.beregn()
	else:
		m.under_arbeid[id] = m.periode + int(i["perioder"])
	return true


## Gjør ferdig det som er klart. Returnerer navnene.
static func fullfor(m: Bymodell) -> Array:
	var ut: Array = []
	for id in m.under_arbeid.keys():
		if m.under_arbeid[id] <= m.periode:
			m.under_arbeid.erase(id)
			m.innovasjoner[id] = true
			ut.append(navn(m, id))
	return ut


static func klar_aar(m: Bymodell, id: String) -> int:
	return int(m.oppsett["start_aar"]) + int(m.under_arbeid[id]) * int(m.oppsett["aar_per_periode"])


## Summen av en virkning fra alt som er tatt i bruk.
static func sum(m: Bymodell, nokkel: String) -> float:
	var ut := 0.0
	for id in m.innovasjoner:
		ut += float(finn(m, id)["virkning"].get(nokkel, 0.0))
	return ut


## Summen av en virkning som er delt opp, for eksempel forhold og så "vann".
static func sum_i(m: Bymodell, nokkel: String, del: String) -> float:
	var ut := 0.0
	for id in m.innovasjoner:
		ut += float(finn(m, id)["virkning"].get(nokkel, {}).get(del, 0.0))
	return ut


## Virkninger som ganges sammen, som demping av sykdom.
static func faktor(m: Bymodell, nokkel: String) -> float:
	var ut := 1.0
	for id in m.innovasjoner:
		ut *= float(finn(m, id)["virkning"].get(nokkel, 1.0))
	return ut


## Hva tiltakene i strøkene får i tillegg av nyere innovasjoner.
static func tiltakstillegg(m: Bymodell, tiltak: String, forhold: String) -> float:
	var ut := 0.0
	for id in m.innovasjoner:
		ut += float(finn(m, id)["virkning"].get("tiltak", {}).get(tiltak, {}).get(forhold, 0.0))
	return ut


## Endringen i livskvalitet for hver gruppe om innovasjonen tas i bruk nå.
static func merkes(m: Bymodell, id: String) -> Dictionary:
	if m.innovasjoner.has(id):
		return {}
	var for_ := {}
	for g in Samfunn.ider(m):
		for_[g] = Samfunn.livskvalitet(m, g)
	m.innovasjoner[id] = true
	m.beregn()
	var ut := {}
	for g in Samfunn.ider(m):
		ut[g] = Samfunn.livskvalitet(m, g) - for_[g]
	m.innovasjoner.erase(id)
	m.beregn()
	return ut


## Virkningene skrevet ut for spilleren.
static func virkninger(m: Bymodell, id: String) -> Array:
	var v: Dictionary = finn(m, id)["virkning"]
	var navn_paa := {}
	for variabel in m.regler_lk["variabler"]:
		navn_paa[variabel["id"]] = str(variabel["navn"])
	var ut: Array = []
	for opp in v.get("laaser_opp", []):
		var valg := m.byggvalg(opp)
		if valg.is_empty():
			ut.append("Gjør at du kan velge tiltaket %s i et strøk." % m.tiltaksvalg(opp)["navn"])
		else:
			ut.append("Gjør at du kan bygge %s." % str(valg["navn"]).to_lower())
	for f in v.get("forhold", {}):
		ut.append("%s %+d i strøk der kommunen har bygget eller innført tiltak, mindre i de andre." % [navn_paa[f], int(v["forhold"][f])])
	for t in v.get("tiltak", {}):
		for f in v["tiltak"][t]:
			ut.append("%s: %s %+d ekstra." % [m.tiltaksvalg(t)["navn"], str(navn_paa[f]).to_lower(), int(v["tiltak"][t][f])])
	for type in v.get("plass", {}):
		ut.append("Hver leiegård rommer %d flere, også de som står fra før." % int(v["plass"][type]))
	for type in v.get("boligstandard", {}):
		ut.append("Standarden i alle leiegårdene %+d." % int(v["boligstandard"][type]))
	if v.has("slum_toleranse"):
		ut.append("Slum oppstår først ved større trangboddhet.")
	if v.has("inntekt"):
		ut.append("%+d kr i inntekt hver periode." % int(v["inntekt"]))
	if v.has("brannvern"):
		ut.append("Hindrer bybranner.")
	if v.has("sykdom"):
		ut.append("Sykdomsutbrudd tar %d prosent færre." % roundi((1.0 - float(v["sykdom"])) * 100.0))
	if v.has("uro"):
		ut.append("Uroen blir %d prosent lavere." % roundi((1.0 - float(v["uro"])) * 100.0))
	if v.has("radikal"):
		ut.append("Radikalismen vokser %d prosent saktere." % roundi((1.0 - float(v["radikal"])) * 100.0))
	if v.has("ledighet"):
		ut.append("Arbeidsledighet tærer %d prosent mindre på lojaliteten." % roundi((1.0 - float(v["ledighet"])) * 100.0))
	if v.has("bevissthet"):
		ut.append("Den politiske bevisstheten vokser raskere hos alle grupper, og radikalismen kan vokse raskere med den.")
	var lojalitet: Dictionary = v.get("lojalitet", {})
	var bedre: Array = []
	var verre: Array = []
	for g in lojalitet:
		var navn := "%s %+d" % [str(Samfunn.info(m, g)["kort"]).to_lower(), int(lojalitet[g])]
		if float(lojalitet[g]) >= 0.0:
			bedre.append(navn)
		else:
			verre.append(navn)
	if not bedre.is_empty():
		ut.append("Varig mer fornøyd: %s." % ", ".join(bedre))
	if not verre.is_empty():
		ut.append("Varig mindre fornøyd: %s." % ", ".join(verre))
	return ut
