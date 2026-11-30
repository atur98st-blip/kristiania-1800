class_name Befolkning
extends RefCounted
## Folk, plass, tilflytting, privat bygging og slum.
## Alle tallene ligger i data/befolkning.json.


static func er_tilflytterstrok(m: Bymodell, s: Dictionary) -> bool:
	return m.regler_folk["tilflytterstrok"].has(s["id"])


static func plass(m: Bymodell, type: String) -> int:
	return int(m.regler_folk["plass_per_kvartal"].get(type, 0)) + int(Innovasjon.sum_i(m, "plass", type))


static func kapasitet(m: Bymodell, s: Dictionary) -> int:
	var sum := 0
	for t in s["tomter"]:
		sum += plass(m, t["bygg"])
	return sum


## Plassen private byggherrer holder på å reise, og som står klar neste periode.
static func planlagt_plass(m: Bymodell, s: Dictionary) -> int:
	var sum := 0
	for t in s["tomter"]:
		if t["bygg"] == "byggetomt":
			sum += plass(m, t["type"])
	return sum


static func antall(s: Dictionary, type: String) -> int:
	var n := 0
	for t in s["tomter"]:
		if t["bygg"] == type:
			n += 1
	return n


static func folk_totalt(m: Bymodell) -> int:
	var sum := 0
	for s in m.strok:
		sum += int(s["folk"])
	return sum


static func slumkvartaler(m: Bymodell) -> int:
	var sum := 0
	for s in m.strok:
		sum += antall(s, "slum")
	return sum


static func folk_i_slum(m: Bymodell, s: Dictionary) -> int:
	return mini(int(s["folk"]), antall(s, "slum") * plass(m, "slum"))


## Andelen av arbeidssøkerne som har fått en jobb i arbeidsmodellen.
static func sysselsetting(m: Bymodell) -> float:
	var arbeid: Dictionary = m.arbeidsreiser
	return float(arbeid.get("sysselsatte", 0)) / maxf(1.0, float(arbeid.get("sokere", 0)))


## Fordeler et helt antall personer etter vekt. De største brøkrestene får de siste plassene.
static func fordel_helt(antall: int, vekter: Dictionary) -> Dictionary:
	var ut := {}
	var sum := 0.0
	for id in vekter:
		sum += float(vekter[id])
		ut[id] = 0
	if sum <= 0.0 or antall <= 0:
		return ut
	var rester: Array[Dictionary] = []
	var igjen := antall
	for id in vekter:
		var andel := antall * float(vekter[id]) / sum
		ut[id] = floori(andel)
		igjen -= int(ut[id])
		rester.append({"id": id, "rest": andel - floorf(andel)})
	rester.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return str(a["id"]) < str(b["id"]) if a["rest"] == b["rest"] else a["rest"] > b["rest"])
	for i in igjen:
		ut[rester[i]["id"]] += 1
	return ut


## Hvor stor del av tomtene i strøkene uten tilflytting som er bygget i en
## periode. Rask vekst til krakket, treg etterpå.
static func andel_bygget(m: Bymodell, s: Dictionary, p: int) -> float:
	var krakk := 6.0
	var fremdrift: float
	if p <= krakk:
		fremdrift = 0.78 * p / krakk
	else:
		fremdrift = 0.78 + 0.22 * (p - krakk) / (m.siste_periode - krakk)
	return lerpf(float(s["start"]), float(s["slutt"]), fremdrift)


static func start(m: Bymodell) -> void:
	var fyll: Dictionary = m.regler_folk["fylt_ved_start"]
	for s in m.strok:
		var bygget := roundi(float(s["start"]) * s["tomter"].size())
		for i in bygget:
			s["tomter"][i]["bygg"] = s["tomter"][i]["type"]
		var nokkel := "tilflytter" if er_tilflytterstrok(m, s) else "andre"
		s["folk"] = roundi(kapasitet(m, s) * float(fyll[nokkel]))
		s["rest"] = 0.0
	var arbeid: Dictionary = m.regler_folk["arbeid"]
	m.privat_arbeid = folk_totalt(m) * float(arbeid["andel_i_arbeid"]) * float(arbeid["dekning_ved_start"])


static func tilflytting_neste(m: Bymodell) -> int:
	if m.periode >= m.siste_periode:
		return 0
	return int(m.regler_folk["tilflytting"][m.periode])


## Ledig boligplass teller mest. Tomter med utbyggingsrom og tilgang på arbeid trekker også.
static func fordeling(m: Bymodell, nye: int) -> Dictionary:
	var vekter := {}
	for s in m.strok:
		var tomter: int = s["tomter"].size()
		if tomter == 0:
			continue
		var kap := kapasitet(m, s) + planlagt_plass(m, s)
		var ledig_bolig := clampf((kap - float(s["folk"])) / maxf(1.0, kap), 0.0, 1.0)
		var ledig_tomt := float(antall(s, "lokke")) / tomter
		var arbeid := float(s.get("forhold", {}).get("arbeid", 50.0)) / 100.0
		var grunn := 1.0 if er_tilflytterstrok(m, s) else float(m.regler_folk.get("tiltrekning_ovrige_strok", 0.55))
		vekter[s["id"]] = grunn * sqrt(tomter) * (0.15 + 0.60 * sqrt(ledig_bolig) + 0.25 * ledig_tomt + 0.15 * arbeid)
	return fordel_helt(nye, vekter)


## Hvor mange det ikke blir plass til i strøket etter neste periode.
static func mangler(m: Bymodell, s: Dictionary, fordelt: Dictionary) -> int:
	if m.periode >= m.siste_periode or m.slutt != "":
		return 0
	return maxi(0, int(s["folk"]) + int(fordelt.get(s["id"], 0)) - kapasitet(m, s) - planlagt_plass(m, s))


## Går ett periodeskifte fram. m.periode er allerede økt.
static func neste(m: Bymodell) -> Dictionary:
	var nye := int(m.regler_folk["tilflytting"][m.periode - 1])
	var fordelt := fordeling(m, nye)
	var for_totalt := folk_totalt(m)
	var privat := 0
	for s in m.strok:
		for t in s["tomter"]:
			if t["bygg"] == "byggetomt":
				t["bygg"] = t["type"]
				privat += 1
	for s in m.strok:
		s["folk"] += int(fordelt.get(s["id"], 0))
		Bosetting.tilflytt(m, s, int(fordelt.get(s["id"], 0)))
	var arbeid: Dictionary = m.regler_folk["arbeid"]
	m.privat_arbeid += (folk_totalt(m) - for_totalt) * float(arbeid["andel_i_arbeid"]) * float(arbeid["privat_dekning_av_nye"])
	if m.periode == int(arbeid["krakk_periode"]):
		m.privat_arbeid *= 1.0 - float(arbeid["krakk_tap"])
	var slum := {}
	for s in m.strok:
		var antall_nye := _dann_slum(m, s)
		if antall_nye > 0:
			slum[s["navn"]] = antall_nye
	m.beregn()
	planlegg(m)
	return {"tilflyttere": nye, "privat": privat, "slum": slum}


## Bor det for mange i strøket, tar folk til seg de ytterste ledige tomtene.
## Er alt bygget ut, forfaller trehuskvartalene.
static func _dann_slum(m: Bymodell, s: Dictionary) -> int:
	var toleranse := float(m.regler_folk["slum_toleranse"]) + Innovasjon.sum(m, "slum_toleranse")
	var nye := 0
	while float(s["folk"]) > kapasitet(m, s) * toleranse:
		var tomt := _slumtomt(s)
		if tomt.is_empty():
			break
		tomt["bygg"] = "slum"
		tomt["spiller"] = false
		tomt["under_bygging"] = false
		tomt["rives"] = ""
		nye += 1
	return nye


static func _slumtomt(s: Dictionary) -> Dictionary:
	var tomter: Array = s["tomter"]
	for i in range(tomter.size() - 1, -1, -1):
		if tomter[i]["bygg"] == "lokke":
			return tomter[i]
	for spillerens in [false, true]:
		for i in range(tomter.size() - 1, -1, -1):
			if tomter[i]["bygg"] == "trehus" and tomter[i]["spiller"] == spillerens:
				return tomter[i]
	return {}


## Merker tomtene private byggherrer bygger på fram til neste periode.
static func planlegg(m: Bymodell) -> void:
	if m.periode >= m.siste_periode:
		return
	var fordelt := fordeling(m, tilflytting_neste(m))
	var privat_andel := float(m.regler_folk["privat_andel"][m.periode])
	for s in m.strok:
		if er_tilflytterstrok(m, s):
			s["rest"] += int(fordelt.get(s["id"], 0)) * privat_andel
			for t in s["tomter"]:
				if s["rest"] <= 0.0:
					break
				if t["bygg"] != "lokke":
					continue
				var kap := plass(m, t["type"])
				if kap > 0 and s["rest"] < kap * 0.5:
					break
				t["bygg"] = "byggetomt"
				t["spiller"] = false
				s["rest"] -= kap
			if antall(s, "lokke") == 0:
				s["rest"] = 0.0
		else:
			var n: int = s["tomter"].size()
			var igjen := roundi(andel_bygget(m, s, m.periode + 1) * n) - (n - antall(s, "lokke"))
			for t in s["tomter"]:
				if igjen <= 0:
					break
				if t["bygg"] == "lokke":
					t["bygg"] = "byggetomt"
					t["spiller"] = false
					igjen -= 1
