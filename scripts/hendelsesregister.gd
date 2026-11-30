class_name Hendelsesregister
extends RefCounted
## Innholdet kommer fra to lister. Kø og journal tilhører den aktive runden.

const HISTORISKE := "res://data/hendelser_historiske.json"
const SPILLHENDELSER := "res://data/hendelser_spill.json"
const BILDER := "res://data/hendelsesbilder.json"
const INNOVASJONSBILDER := "res://data/innovasjonsbilder.json"
const MAANEDER := ["januar", "februar", "mars", "april", "mai", "juni", "juli",
	"august", "september", "oktober", "november", "desember"]

var saker: Dictionary = {}
var ventende: Array[String] = []
var journal: Dictionary = {}
var bilder: Dictionary = {}


func last() -> void:
	_les(HISTORISKE, true)
	_les(SPILLHENDELSER, false)
	var innhold = JSON.parse_string(FileAccess.get_file_as_string(BILDER))
	if innhold is Dictionary:
		bilder = innhold
	var gjenbruk = JSON.parse_string(FileAccess.get_file_as_string(INNOVASJONSBILDER))
	if gjenbruk is Dictionary:
		for id in gjenbruk:
			var bilde: Dictionary = gjenbruk[id].duplicate()
			if bilde["lisens"] == "CC0":
				bilde["lisens_url"] = "https://creativecommons.org/publicdomain/zero/1.0/"
			elif bilde["lisens"] == "CC BY-SA 3.0":
				bilde["lisens_url"] = "https://creativecommons.org/licenses/by-sa/3.0/"
			bilder["res://art/innovasjoner/%s.jpg" % id] = bilde


func _les(sti: String, historisk: bool) -> void:
	var innhold = JSON.parse_string(FileAccess.get_file_as_string(sti))
	if not innhold is Array:
		push_error("Kunne ikke lese hendelser fra " + sti)
		return
	for sak in innhold:
		if not sak is Dictionary or not sak.get("id") is String or sak["id"].is_empty() or saker.has(sak["id"]) \
				or not sak.get("valg") is Array or sak["valg"].is_empty():
			push_error("Ugyldig eller duplisert hendelse i " + sti)
			continue
		sak["historisk"] = historisk
		saker[sak["id"]] = sak


func oppdater(m: Bymodell) -> void:
	for id in saker:
		if journal.has(id) or ventende.has(id):
			continue
		var sak: Dictionary = saker[id]
		if sak["historisk"]:
			# En periode er to år. Saken kommer i perioden året hører til.
			if m.aar() + int(m.oppsett["aar_per_periode"]) - 1 >= int(sak["aar"]) and _forlop_klart(m, sak):
				ventende.append(id)
		elif m.slutt.is_empty() and _utlost(m, sak):
			ventende.append(id)
	ventende.sort_custom(func(a: String, b: String) -> bool:
		return str(saker[a].get("dato", str(saker[a].get("aar", 9999)))) \
			< str(saker[b].get("dato", str(saker[b].get("aar", 9999)))))


func _utlost(m: Bymodell, sak: Dictionary) -> bool:
	if m.periode < int(sak.get("fra_periode", 0)) or m.aar() < int(sak.get("aar", 0)):
		return false
	if not _forlop_klart(m, sak):
		return false
	var vilkar: Dictionary = sak.get("vilkar", {})
	var strok := m.strok_med_id(sak.get("strok", ""))
	var forhold: String = vilkar.get("forhold", "")
	var tiltak: String = vilkar.get("uten_tiltak", "")
	if strok.is_empty():
		return forhold == "" and tiltak == ""
	if tiltak != "" and strok["tiltak"].has(tiltak):
		return false
	return forhold == "" or float(strok["forhold"][forhold]) < float(vilkar["under"])


func _forlop_klart(m: Bymodell, sak: Dictionary) -> bool:
	var vilkar: Dictionary = sak.get("vilkar", {})
	var etter_vedtak: String = vilkar.get("etter_vedtak", "")
	if etter_vedtak != "" and not journal.get(etter_vedtak, {}).get("signert", false):
		return false
	var etter: String = vilkar.get("etter", "")
	if etter.is_empty():
		return true
	var innslag: Dictionary = journal.get(etter, {})
	if innslag.is_empty() or m.periode < int(innslag["periode"]) + int(vilkar.get("vent_perioder", 0)):
		return false
	var valg: String = vilkar.get("valg", "")
	return valg.is_empty() or innslag["valg"].get("id", "") == valg


static func dato(sak: Dictionary) -> String:
	var deler := str(sak.get("dato", "")).split("-")
	if deler.size() == 3 and int(deler[1]) >= 1 and int(deler[1]) <= 12:
		return "%d. %s %s" % [int(deler[2]), MAANEDER[int(deler[1]) - 1], deler[0]]
	return str(int(sak["aar"])) if sak.has("aar") else ""


func kartmarkorer(m: Bymodell) -> Array[Dictionary]:
	var steder: Dictionary = {}
	for merke in m.data["landemerker"]:
		steder[merke["id"]] = Bymodell.punkt(merke["pos"])
	var markorer: Array[Dictionary] = []
	for id in ventende:
		var sak: Dictionary = saker[id]
		var sted: String = sak.get("kartsted", sak.get("strok", ""))
		var strok := m.strok_med_id(sted)
		if not steder.has(sted) and strok.is_empty():
			continue
		var dato_tekst := dato(sak) if sak["historisk"] else ""
		markorer.append({
			"id": id, "sted": sted,
			"pos": steder.get(sted, strok.get("midt", Vector2.ZERO)),
			"tittel": sak["tittel"] if dato_tekst.is_empty() else "%s, %s" % [sak["tittel"], dato_tekst],
			"type": sak.get("markor", "melding"),
		})
	return markorer


func i_strok(id: String) -> String:
	for sak_id in ventende:
		if saker[sak_id].get("strok", "") == id:
			return sak_id
	return ""


func pris(m: Bymodell, alternativ: Dictionary) -> int:
	return int(m.tiltaksvalg(alternativ.get("tiltak", "")).get("pris", 0)) + ekstrapris(alternativ)


## Det valget koster i tillegg til et tiltak. "kroner" i effekt er negativt for en utgift.
static func ekstrapris(alternativ: Dictionary) -> int:
	return maxi(0, -int(alternativ.get("effekt", {}).get("kroner", 0)))


## Gruppene som får det bedre og verre av valget, med ord.
static func folger_for_grupper(m: Bymodell, alternativ: Dictionary) -> String:
	var lojalitet: Dictionary = alternativ.get("effekt", {}).get("lojalitet", {})
	var bedre: Array = []
	var verre: Array = []
	for id in lojalitet:
		var navn := str(Samfunn.info(m, id)["kort"]).to_lower()
		if float(lojalitet[id]) > 0.0:
			bedre.append(navn)
		elif float(lojalitet[id]) < 0.0:
			verre.append(navn)
	var deler: Array = []
	if not bedre.is_empty():
		deler.append("Blir mer fornøyd: %s." % _liste(bedre))
	if not verre.is_empty():
		deler.append("Blir mindre fornøyd: %s." % _liste(verre))
	return " ".join(deler)


static func _liste(navn: Array) -> String:
	if navn.size() == 1:
		return str(navn[0])
	return ", ".join(navn.slice(0, -1)) + " og " + str(navn[-1])


func hindring(m: Bymodell, id: String, alternativ: Dictionary) -> String:
	var tiltak: String = alternativ.get("tiltak", "")
	if alternativ.get("signeres", false) and m.slutt != "":
		return "Spillet er avsluttet."
	var ekstra := ekstrapris(alternativ)
	if tiltak.is_empty():
		if m.slutt != "" and ekstra > 0:
			return "Spillet er avsluttet."
		return "" if m.kroner >= ekstra else "Kommunen mangler %s kr." % Bymodell.tusen(ekstra - m.kroner)
	var strok := m.strok_med_id(saker[id].get("strok", ""))
	var plan := m.tiltaksvalg(tiltak)
	if strok.is_empty() or plan.is_empty():
		return "Tiltaket mangler i spilloppsettet."
	if strok["tiltak"].has(tiltak):
		return "Tiltaket er allerede gjennomført i strøket."
	if not m.er_laast_opp(plan):
		return "Krever %s." % Innovasjon.navn(m, plan["krever"])
	if m.kroner < int(plan["pris"]) + ekstra:
		return "Kommunen mangler %s kr." % Bymodell.tusen(int(plan["pris"]) + ekstra - m.kroner)
	return ""


func velg(m: Bymodell, id: String, nr: int) -> bool:
	if not ventende.has(id) or nr < 0 or nr >= saker[id]["valg"].size():
		return false
	var alternativ: Dictionary = saker[id]["valg"][nr]
	if hindring(m, id, alternativ) != "":
		return false
	var tiltak: String = alternativ.get("tiltak", "")
	if tiltak != "" and not m.innfor_tiltak(m.strok_med_id(saker[id]["strok"]), tiltak):
		return false
	_virk(m, alternativ.get("effekt", {}))
	journal[id] = {
		"sak": saker[id].duplicate(true),
		"valg": alternativ.duplicate(true),
		"aar": m.aar(),
		"periode": m.periode,
		"signert": alternativ.get("signeres", false),
	}
	ventende.erase(id)
	return true


## Valgets følger for kassa og gruppene. Lojaliteten går via vedtaksminnet i
## Samfunn.lojalitetsmaal og blekner med årene. Bevisstheten blir.
static func _virk(m: Bymodell, effekt: Dictionary) -> void:
	m.kroner -= ekstrapris({"effekt": effekt})
	var lojalitet: Dictionary = effekt.get("lojalitet", {})
	for gruppe in lojalitet:
		m.vedtaksminne[gruppe] = float(m.vedtaksminne.get(gruppe, 0.0)) + float(lojalitet[gruppe])
	var bevissthet: Dictionary = effekt.get("bevissthet", {})
	for gruppe in bevissthet:
		if m.stemning.has(gruppe):
			m.stemning[gruppe]["bevissthet"] = clampf(float(m.stemning[gruppe]["bevissthet"]) + float(bevissthet[gruppe]), 0.0, 100.0)
