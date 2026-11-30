extends Hendelsesregister
## QA-agent "saker": forslag til tempo. En periode dekker to år (1897 = 1897 og 1898),
## så en historisk sak kommer i perioden som inneholder året, ikke perioden etter.
## Ellers likt Hendelsesregister.oppdater.


func oppdater(m: Bymodell) -> void:
	var spenn := int(m.oppsett["aar_per_periode"]) - 1
	for id in saker:
		if journal.has(id) or ventende.has(id):
			continue
		var sak: Dictionary = saker[id]
		if sak["historisk"]:
			if m.aar() + spenn >= int(sak["aar"]) and _forlop_klart(m, sak):
				ventende.append(id)
		elif m.slutt.is_empty() and _utlost(m, sak):
			ventende.append(id)
	ventende.sort_custom(func(a: String, b: String) -> bool:
		return str(saker[a].get("dato", str(saker[a].get("aar", 9999)))) \
			< str(saker[b].get("dato", str(saker[b].get("aar", 9999)))))
