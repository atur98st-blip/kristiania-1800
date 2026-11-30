class_name Bykart
extends Node2D
## Byen som ferdige nett: landskap, grunnflater og husene delt i smale belter
## bakfra og frem. Når noe endres, bygges bare beltene det berører på nytt.

signal ferdig(tomt: Dictionary)

const BELTE := 5.0
const FORSTE := -80.0
const BELTER := 130
const SKYGGEKODE := """
shader_type canvas_item;
uniform float detaljer : hint_range(0.0, 1.0) = 0.0;
void fragment() {
	if (UV.x > 0.5) {
		COLOR.a *= detaljer;
	}
}
"""

var modell: Bymodell
var tegner := Bytegner.new()
var byggeplasser: Array[Dictionary] = []
## Piper som ryker. Settes sammen på nytt når byen endres.
var skorsteiner: Array = []
## Økes hver gang noe endres, så røyken kan velge piper på nytt.
var utgave := 0
## Tiden siste ombygging tok, i millisekunder.
var byggtid := 0.0

var _grunn := MeshInstance2D.new()
var _byggegrunn := MeshInstance2D.new()
var _belter: Array[MeshInstance2D] = []
var _innhold: Array[Dictionary] = []
var _skitne := {}
## For hver kilde (en tomt, et tiltak): hva den sist viste, hvilke belter den
## ligger i, og pipene dens.
var _kilder := {}
var _materiale := ShaderMaterial.new()
var _siden_sist := 0.0


func sett_opp(bymodell: Bymodell) -> void:
	modell = bymodell
	tegner.modell = modell
	var skygger := Shader.new()
	skygger.code = SKYGGEKODE
	_materiale.shader = skygger
	var landskap := MeshInstance2D.new()
	landskap.mesh = tegner.terreng().nett()
	add_child(landskap)
	add_child(_grunn)
	add_child(_byggegrunn)
	for i in BELTER:
		var belte := MeshInstance2D.new()
		belte.material = _materiale
		add_child(belte)
		_belter.append(belte)
		_innhold.append({})
	_sett_kilde("landemerker", "fast", tegner.landemerke_ting(), [])
	oppdater()


## Vinduene tones inn når kartet er nært nok til at de kan ses.
func sett_detaljer(mengde: float) -> void:
	_materiale.set_shader_parameter("detaljer", mengde)


## Henter inn alt som er endret i modellen siden sist.
func oppdater() -> void:
	var start := Time.get_ticks_usec()
	var grunn := Flate.new()
	for s in modell.strok:
		if s["tiltak"].has("sporvei"):
			tegner.spor(grunn, s)
	for s in modell.strok:
		for t in s["tomter"]:
			if t["under_bygging"]:
				continue
			var type: String = t["bygg"]
			var navn := str(t["fro"])
			if not _kilder.has(navn) or _kilder[navn]["vist"] != type:
				var piper: Array = []
				_sett_kilde(navn, type, tegner.tomt_ting(t, type, piper), piper)
			tegner.tomtegrunn(grunn, t, Kvartal.lag(type, t["fro"])["grunn"], 0.47 if type == "lokke" else 0.45)
			if type == "slum":
				tegner.slumramme(grunn, t)
		var tiltak := ",".join(s["tiltak"].keys())
		var navn: String = "tiltak:" + str(s["id"])
		if tiltak != "" and (not _kilder.has(navn) or _kilder[navn]["vist"] != tiltak):
			_sett_kilde(navn, tiltak, tegner.tiltak_ting(s), [])
	_grunn.mesh = grunn.nett()
	_bygg_skitne()
	byggtid = (Time.get_ticks_usec() - start) / 1000.0


func start_bygging(tomt: Dictionary) -> void:
	byggeplasser = byggeplasser.filter(func(b): return b["tomt"]["fro"] != tomt["fro"])
	var tid := "rivetid_sekunder" if tomt["rives"] != "" else "byggetid_sekunder"
	byggeplasser.append({"tomt": tomt, "tid": 0.0, "varighet": float(modell.oppsett[tid])})
	oppdater()
	_vis_byggeplasser()


func fullfor_alle() -> void:
	for b in byggeplasser:
		_avslutt(b["tomt"])
	byggeplasser.clear()
	_byggegrunn.mesh = null


func fremdrift(b: Dictionary) -> float:
	return clampf(b["tid"] / float(b["varighet"]), 0.0, 1.0)


func _process(delta: float) -> void:
	if byggeplasser.is_empty():
		return
	for b in byggeplasser:
		b["tid"] += delta
	var ferdige := byggeplasser.filter(func(b): return fremdrift(b) >= 1.0)
	if not ferdige.is_empty():
		byggeplasser = byggeplasser.filter(func(b): return fremdrift(b) < 1.0)
		for b in ferdige:
			_avslutt(b["tomt"])
		oppdater()
		_vis_byggeplasser()
		for b in ferdige:
			ferdig.emit(b["tomt"])
		return
	_siden_sist += delta
	if _siden_sist >= 1.0 / 20.0:
		_siden_sist = 0.0
		_vis_byggeplasser()


func _avslutt(tomt: Dictionary) -> void:
	tomt["under_bygging"] = false
	tomt["rives"] = ""
	# Tving tomta til å tegnes på nytt.
	_kilder.get(str(tomt["fro"]), {})["vist"] = ""


func _vis_byggeplasser() -> void:
	var grunn := Flate.new()
	for b in byggeplasser:
		var tomt: Dictionary = b["tomt"]
		var f := fremdrift(b)
		var slutt: Color = Kvartal.lag(tomt["bygg"], tomt["fro"])["grunn"]
		var fra := Color("9a7c56") if tomt["rives"] == "" else Color("75604a")
		tegner.tomtegrunn(grunn, tomt, fra.lerp(slutt, smoothstep(0.7, 1.0, f)), 0.47)
		_sett_kilde(str(tomt["fro"]), "bygger", tegner.byggeplass_ting(tomt, f, []), [])
	_byggegrunn.mesh = grunn.nett()
	_bygg_skitne()


func _sett_kilde(navn: String, vist: String, ting: Array, piper: Array) -> void:
	if _kilder.has(navn):
		for i in _kilder[navn]["belter"]:
			_innhold[i].erase(navn)
			_skitne[i] = true
		if not _kilder[navn]["piper"].is_empty() or not piper.is_empty():
			utgave += 1
	elif not piper.is_empty():
		utgave += 1
	var belter := {}
	for t in ting:
		var i := clampi(int((float(t["dybde"]) - FORSTE) / BELTE), 0, BELTER - 1)
		if not belter.has(i):
			belter[i] = true
			_innhold[i][navn] = []
		_innhold[i][navn].append(t)
		_skitne[i] = true
	_kilder[navn] = {"vist": vist, "belter": belter.keys(), "piper": piper}


func _bygg_skitne() -> void:
	for i in _skitne:
		var ting: Array = []
		for liste in _innhold[i].values():
			ting.append_array(liste)
		ting.sort_custom(func(a, b): return a["dybde"] < b["dybde"])
		var samlet := Flate.new()
		for t in ting:
			samlet.legg_til(t["flate"])
		_belter[i].mesh = samlet.nett()
	_skitne.clear()
	skorsteiner.clear()
	for kilde in _kilder.values():
		skorsteiner.append_array(kilde["piper"])
