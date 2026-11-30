class_name Bosetting
extends RefCounted
## Hvem som bor hvor. Hvert strøk har et antall av hver samfunnsgruppe, og hver
## periode flytter en del av dem etter hvor de har råd til å bo og hvor de har det
## best. Husleien stiger med god standard, ren luft, grønt, sporvei og rike naboer.
## Tallene ligger i data/bosetting.json.
##
## Fordelingen regnes som en tabell med strøk som rader og grupper som kolonner.
## Radene er folketallet i strøket (fra Befolkning), kolonnene er hvor mange som
## er i hver gruppe. Ønsket bosetting tilpasses begge summene (iterativ
## proporsjonal tilpasning), så ingen forsvinner eller dukker opp av flyttingen.


static func start(m: Bymodell) -> void:
	for s in m.strok:
		var grupper := {}
		for id in Samfunn.ider(m):
			grupper[id] = float(s["folk"]) * float(m.regler_samfunn["fordeling"][s["bydel"]][id])
		s["grupper"] = grupper
		s["grupper_for"] = grupper.duplicate()
		s["baand"] = {}


## Setter båndene til hjemstedet slik at ønsket bosetting i 1887 er lik
## startfordelingen. Flyttingen svarer da bare på det som endrer seg etterpå.
static func kalibrer(m: Bymodell) -> void:
	for s in m.strok:
		var a := _onsker(m, s, false)
		var sum := 0.0
		for id in a:
			sum += a[id]
		for id in a:
			var andel := float(m.regler_samfunn["fordeling"][s["bydel"]][id])
			s["baand"][id] = andel / maxf(0.000001, a[id] / maxf(0.000001, sum))


## Retter gruppetallene etter folketallet når folk er døde, har reist eller
## er kommet til uten at gruppene er fordelt.
static func synk(m: Bymodell) -> void:
	for s in m.strok:
		if not s.has("grupper"):
			continue
		var sum := 0.0
		for id in s["grupper"]:
			sum += float(s["grupper"][id])
		var folk := float(s["folk"])
		for id in s["grupper"]:
			if sum > 0.0:
				s["grupper"][id] = float(s["grupper"][id]) * folk / sum
			else:
				s["grupper"][id] = folk * float(m.regler_samfunn["fordeling"][s["bydel"]][id])


## Nye innbyggere i strøket. De fleste er arbeidsfolk, og de som kommer til et
## dyrt strøk, er oftere folk med penger.
static func tilflytt(m: Bymodell, s: Dictionary, antall: int) -> void:
	if antall <= 0 or not s.has("grupper"):
		return
	var r := m.regler_bosetting
	var leie := husleie(m, s)
	var vekter := {}
	var sum := 0.0
	for id in Samfunn.ider(m):
		vekter[id] = float(r["tilflyttere"][id]) * _har_raad(m, id, leie)
		sum += vekter[id]
	for id in vekter:
		s["grupper"][id] = float(s["grupper"][id]) + antall * vekter[id] / maxf(0.000001, sum)


## Husleien i strøket, 0 til 1. Delt opp så den kan vises.
static func husleie_deler(m: Bymodell, s: Dictionary) -> Dictionary:
	var r: Dictionary = m.regler_bosetting["husleie"]
	var f: Dictionary = s.get("forhold", {})
	var folk := maxf(1.0, float(s["folk"]))
	var rike := 0.0
	if s.has("grupper"):
		rike = (float(s["grupper"]["kjopmenn"]) + float(s["grupper"]["embetsmenn"])) / folk
	return {
		"Standarden på husene": float(r["standard"]) * leiestandard(m, s) / 100.0,
		"Ren luft": float(r["luft"]) * float(f.get("luft", 50.0)) / 100.0,
		"Grøntareal": float(r["gront"]) * float(f.get("gront", 30.0)) / 100.0,
		"Transport": float(r["transport"]) * float(f.get("transport", 40.0)) / 100.0,
		"Rike naboer": float(r["rike"]) * rike,
	}


static func husleie(m: Bymodell, s: Dictionary) -> float:
	var sum := 0.0
	for v in husleie_deler(m, s).values():
		sum += v
	return clampf(sum, 0.0, 1.0)


## Boligstandarden slik den slår ut i husleien. Kommunale arbeiderboliger har
## lav leie selv om standarden er god.
static func leiestandard(m: Bymodell, s: Dictionary) -> float:
	var unntak: Dictionary = m.regler_bosetting["leiestandard"]
	var sum := 0.0
	var vekt := 0.0
	for t in s["tomter"]:
		var type: String = t["bygg"]
		var plass := Befolkning.plass(m, type)
		if plass <= 0:
			continue
		var std := float(unntak[type]) if unntak.has(type) else float(m.regler_lk["boligstandard"][type]) + Innovasjon.sum_i(m, "boligstandard", type)
		sum += plass * std
		vekt += plass
	return sum / vekt if vekt > 0.0 else 50.0


static func leieord(leie: float) -> String:
	if leie < 0.40:
		return "lav"
	if leie < 0.50:
		return "middels"
	if leie < 0.64:
		return "høy"
	return "svært høy"


## 1 når gruppen har råd, mindre jo mer husleien går over det de kan betale.
static func _har_raad(m: Bymodell, id: String, leie: float) -> float:
	var r := m.regler_bosetting
	return exp(-float(r["pris_skarphet"]) * maxf(0.0, leie - float(r["betalingsevne"][id])))


## Hvor gjerne hver gruppe vil bo i strøket.
static func _onsker(m: Bymodell, s: Dictionary, med_baand := true) -> Dictionary:
	var r := m.regler_bosetting
	var leie := husleie(m, s)
	var ut := {}
	for id in Samfunn.ider(m):
		var lk := Livskvalitet.samlet(m, s["forhold"], m.gruppe(id))
		var a := pow(maxf(1.0, lk) / 50.0, float(r["livskvalitet_vekt"])) * _har_raad(m, id, leie) \
				* (1.0 + float(r["statusvekt"][id]) * leie)
		if med_baand:
			a *= float(s["baand"].get(id, 1.0))
		ut[id] = a
	return ut


## Ett periodeskifte. Returnerer strøkene der arbeidsfolk er presset ut.
static func flytt(m: Bymodell) -> Array:
	synk(m)
	var mob := float(m.regler_bosetting["mobilitet"])
	var totalt := {}
	for id in Samfunn.ider(m):
		totalt[id] = 0.0
	var maal := {}
	var for_flytting := {}
	for s in m.strok:
		for_flytting[s["id"]] = s["grupper"].duplicate()
		var onsker := _onsker(m, s)
		var rad := {}
		for id in onsker:
			rad[id] = float(s["folk"]) * onsker[id]
			totalt[id] += float(s["grupper"][id])
		maal[s["id"]] = rad
	# Tilpass ønskene til folketallet i hvert strøk og størrelsen på hver gruppe.
	for runde in 25:
		var kolonner := {}
		for id in totalt:
			kolonner[id] = 0.0
		for s in m.strok:
			for id in totalt:
				kolonner[id] += maal[s["id"]][id]
		for s in m.strok:
			for id in totalt:
				maal[s["id"]][id] *= totalt[id] / maxf(0.000001, kolonner[id])
		for s in m.strok:
			var sum := 0.0
			for id in totalt:
				sum += maal[s["id"]][id]
			for id in totalt:
				maal[s["id"]][id] *= float(s["folk"]) / maxf(0.000001, sum)
	var fortrengt: Array = []
	var grense := float(m.regler_bosetting["fortrengt_melding"])
	for s in m.strok:
		for id in totalt:
			s["grupper"][id] = (1.0 - mob) * float(s["grupper"][id]) + mob * float(maal[s["id"]][id])
		var ut := 0.0
		for id in ["arbeidere", "dagarbeidere"]:
			ut += float(for_flytting[s["id"]][id]) - float(s["grupper"][id])
		if ut >= grense:
			fortrengt.append({"strok": s["navn"], "antall": roundi(ut / 100.0) * 100, "leie": leieord(husleie(m, s))})
	fortrengt.sort_custom(func(a, b): return a["antall"] > b["antall"])
	return fortrengt
