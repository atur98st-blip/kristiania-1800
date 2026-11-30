extends SceneTree
## QA-agent "saker": tvinger fram de sjeldne kjedene for å se at de i det hele tatt kan nås.

func _velg(m: Bymodell, reg: Hendelsesregister, id: String, valg_id: String) -> String:
	if not reg.ventende.has(id):
		return "%s IKKE VENTENDE (aar %d)" % [id, m.aar()]
	var valg: Array = reg.saker[id]["valg"]
	for i in valg.size():
		if valg[i]["id"] == valg_id:
			var h := reg.hindring(m, id, valg[i])
			var ok := reg.velg(m, id, i)
			reg.oppdater(m)
			return "%s=%s ok=%s %s" % [id, valg_id, ok, h]
	return "%s: ukjent valg %s" % [id, valg_id]


func _til(m: Bymodell, reg: Hendelsesregister, aar: int) -> void:
	while m.aar() < aar:
		m.kroner = 5000
		m.neste_periode()
		m.slutt = ""
		reg.oppdater(m)


func _init() -> void:
	var m := Bymodell.new()
	m.last()
	var reg := Hendelsesregister.new()
	reg.last()
	reg.oppdater(m)
	m.kroner = 5000
	for id in ["vann_avlop", "hestesporvei", "motelokaler"]:
		Innovasjon.ta_i_bruk(m, id)
	print("1887 ventende: ", reg.ventende)
	_til(m, reg, 1889)
	print("1889 ventende: ", reg.ventende, " innovasjoner ", m.innovasjoner.keys(), " vann gronland ", m.strok_med_id("gronland")["forhold"]["vann"])
	print(_velg(m, reg, "avlop_befaring", "befaring"))
	_til(m, reg, 1891)
	print(_velg(m, reg, "avlop_bevilgning", "utbedre"))
	_til(m, reg, 1893)
	print("1893 ventende: ", reg.ventende)
	print(_velg(m, reg, "avlop_etterkontroll", "sporre"))
	for id in ["brolegging", "folkeskole"]:
		Innovasjon.ta_i_bruk(m, id)
	_til(m, reg, 1893)
	for id in ["hestesporvei", "motelokaler"]:
		print(id, " ", Innovasjon.ta_i_bruk(m, id))
	_til(m, reg, 1895)
	print("innovasjoner ", m.innovasjoner.keys())
	print(_velg(m, reg, "blaatrikken_1894", "ost"))
	print(_velg(m, reg, "sporvei_ost", "spor"))
	_til(m, reg, 1897)
	print("1897 ventende: ", reg.ventende)
	print(_velg(m, reg, "sporvei_bruk", "folk"))
	print("journal: ", reg.journal.size(), " av ", reg.saker.size())
	quit(0)
