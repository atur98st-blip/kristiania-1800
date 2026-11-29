class_name Befolkning
extends RefCounted
## Folk, plass, tilflytting, privat bygging og slum.
## Alle tallene ligger i data/befolkning.json.


static func er_tilflytterstrok(m: Bymodell, s: Dictionary) -> bool:
	return m.regler_folk["tilflytterstrok"].has(s["id"])


static func plass(m: Bymodell, type: String) -> int:
	return int(m.regler_folk["plass_per_kvartal"].get(type, 0))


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


## Arbeidsplasser delt på arbeidssøkere i hele byen. 1 betyr arbeid til alle.
static func sysselsetting(m: Bymodell) -> float:
	var arbeid: Dictionary = m.regler_folk["arbeid"]
	var jobber: float = m.privat_arbeid + m.antall_spillerbygg("fabrikk") * float(arbeid["jobber_per_fabrikk"])
	var sokere := folk_totalt(m) * float(arbeid["andel_i_arbeid"])
	return jobber / maxf(1.0, sokere)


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


## Tilflytterne fordeles mykt: store strøk, arbeid i nærheten og ledig plass trekker.
static func fordeling(m: Bymodell, nye: int) -> Dictionary:
	var drag := {}
	var sum := 0.0
	for s in m.strok:
		if not er_tilflytterstrok(m, s):
			continue
		var kap := float(kapasitet(m, s) + planlagt_plass(m, s))
		var ledig := clampf((kap - float(s["folk"])) / maxf(1.0, kap), 0.0, 0.3)
		var arbeid := float(s.get("forhold", {}).get("arbeid", 50.0))
		var d: float = s["tomter"].size() * (0.4 + 0.6 * arbeid / 100.0) * (1.0 + 1.5 * ledig)
		drag[s["id"]] = d
		sum += d
	var ut := {}
	for id in drag:
		ut[id] = roundi(nye * drag[id] / maxf(0.001, sum))
	return ut


## Hvor mange det ikke blir plass til i strøket etter neste periode.
static func mangler(m: Bymodell, s: Dictionary, fordelt: Dictionary) -> int:
	if m.periode >= m.siste_periode or not er_tilflytterstrok(m, s):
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
	var fyll_andre := float(m.regler_folk["fylt_ved_start"]["andre"])
	for s in m.strok:
		if er_tilflytterstrok(m, s):
			s["folk"] += int(fordelt.get(s["id"], 0))
		else:
			s["folk"] = maxi(int(s["folk"]), roundi(kapasitet(m, s) * fyll_andre))
	var arbeid: Dictionary = m.regler_folk["arbeid"]
	m.privat_arbeid += (folk_totalt(m) - for_totalt) * float(arbeid["andel_i_arbeid"]) * float(arbeid["privat_dekning_av_nye"])
	if m.periode == int(arbeid["krakk_periode"]):
		m.privat_arbeid *= 1.0 - float(arbeid["krakk_tap"])
	var slum := {}
	for s in m.strok:
		if er_tilflytterstrok(m, s):
			var antall_nye := _dann_slum(m, s)
			if antall_nye > 0:
				slum[s["navn"]] = antall_nye
	Livskvalitet.beregn_alle(m)
	planlegg(m)
	return {"tilflyttere": nye, "privat": privat, "slum": slum}


## Bor det for mange i strøket, tar folk til seg de ytterste ledige tomtene.
## Er alt bygget ut, forfaller trehuskvartalene.
static func _dann_slum(m: Bymodell, s: Dictionary) -> int:
	var toleranse := float(m.regler_folk["slum_toleranse"])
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
