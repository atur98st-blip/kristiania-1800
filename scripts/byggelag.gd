class_name Byggelag
extends Kartlag
## Viser byggeplassene mens det bygges. Ligger oppå det ferdige kartbildet og
## tegner om igjen husene foran, så nybygget ikke legger seg oppå dem.
## Laget følger alltid utsnittet spilleren ser akkurat nå.

signal ferdig(tomt: Dictionary)

var kartlag: Kartlag
var byggeplasser: Array[Dictionary] = []


func start(tomt: Dictionary) -> void:
	# Bygges det på en tomt som ennå rives, tar byggeplassen over.
	byggeplasser = byggeplasser.filter(func(b): return b["tomt"]["fro"] != tomt["fro"])
	var tid := "rivetid_sekunder" if tomt["rives"] != "" else "byggetid_sekunder"
	byggeplasser.append({"tomt": tomt, "tid": 0.0, "varighet": float(modell.oppsett[tid]), "meldt": false})
	queue_redraw()


## Fjerner byggeplassene som nå ligger i det ferdige kartbildet.
func rydd() -> void:
	byggeplasser = byggeplasser.filter(func(b): return b["tomt"]["under_bygging"])
	queue_redraw()


func fullfor_alle() -> void:
	for b in byggeplasser:
		b["tomt"]["under_bygging"] = false
		b["tomt"]["rives"] = ""
	rydd()


func fremdrift(b: Dictionary) -> float:
	return clampf(b["tid"] / float(b["varighet"]), 0.0, 1.0)


func _process(delta: float) -> void:
	if byggeplasser.is_empty():
		return
	for b in byggeplasser:
		b["tid"] += delta
		if fremdrift(b) >= 1.0 and not b["meldt"]:
			b["meldt"] = true
			b["tomt"]["under_bygging"] = false
			b["tomt"]["rives"] = ""
			b["rev"] = true
			ferdig.emit(b["tomt"])
	queue_redraw()


func _draw() -> void:
	if modell == null or byggeplasser.is_empty():
		return
	var ting: Array = []
	var ubrukt: Array[Dictionary] = []
	for b in byggeplasser:
		var tomt: Dictionary = b["tomt"]
		var f := fremdrift(b)
		var type: String = tomt["bygg"]
		if type == "lokke":
			_riving(tomt, f, ting)
			continue
		var grunn: Color = Color("9a7c56").lerp(oppskrift_for(tomt, type)["grunn"], smoothstep(0.75, 1.0, f))
		_tomtegrunn(tomt, grunn, 0.47)
		# Veggene reises først, så kommer taket.
		var vegg := smoothstep(0.12, 0.75, f)
		var tak := smoothstep(0.75, 0.92, f)
		var hoyest := 2.0
		for t in ting_paa(tomt, type, ubrukt):
			if t["hva"] == "hus":
				hoyest = maxf(hoyest, t["hoyde"])
				if vegg <= 0.0:
					continue
				t["hoyde"] = t["hoyde"] * vegg
				t["mone"] = t["mone"] * tak
				t["uten_tak"] = tak <= 0.0
				t["pipe"] = t["pipe"] and f >= 0.95
			elif t["hva"] == "tre":
				t["r"] = t["r"] * smoothstep(0.2, 1.0, f)
				if t["r"] < 0.15:
					continue
			elif t["hva"] == "pipe":
				t["h"] = t["h"] * smoothstep(0.35, 0.95, f)
			ting.append(t)
		if f < 0.92 and type != "park":
			var hoyde := hoyest * clampf(vegg + 0.18, 0.0, 1.0)
			ting.append({"hva": "stillas", "midt": tomt["midt"] + Vector2(0, 3.2), "vinkel": tomt["vinkel"], "h": hoyde, "dybde": tomt["midt"].y + 3.4})
		for dx in [-3.0, 3.2]:
			if f < 0.85:
				ting.append({"hva": "stabel", "midt": tomt["midt"] + Vector2(dx, 4.0), "dybde": tomt["midt"].y + 4.0})
	for annen in kartlag.staaende:
		for b in byggeplasser:
			var d: Vector2 = annen["midt"] - b["tomt"]["midt"]
			if absf(d.x) < 18.0 and d.y > 3.6 and d.y < 26.0:
				ting.append(annen)
				break
	ting.sort_custom(func(a, c): return a["dybde"] < c["dybde"])
	for t in ting:
		tegn_ting(t)


## Skurene synker sammen og tomta blir til jorde igjen.
func _riving(tomt: Dictionary, f: float, ting: Array) -> void:
	var fra: Color = oppskrift_for(tomt, "slum")["grunn"]
	var til: Color = oppskrift_for(tomt, "lokke")["grunn"]
	_tomtegrunn(tomt, fra.lerp(til, smoothstep(0.5, 1.0, f)), 0.47)
	var ubrukt: Array[Dictionary] = []
	for t in ting_paa(tomt, "slum", ubrukt):
		if t["hva"] != "hus":
			continue
		t["hoyde"] = t["hoyde"] * maxf(0.0, 1.0 - f * 1.15)
		t["mone"] = t["mone"] * maxf(0.0, 1.0 - f * 1.8)
		if t["hoyde"] > 0.12:
			ting.append(t)
