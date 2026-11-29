class_name Kartlag
extends Node2D
## Tegner den stillestående delen av byen. Tegnes inn i en SubViewport, og bare
## på nytt når utsnittet eller byen endres. Byggelag arver tegnefunksjonene.

const KLEM := 0.68
const BLEKK := Color("2b2118")
const LAND := Color("cbc690")
const VANN := Color("86aab0")
const VANNKANT := Color("4d6f76")
const GATE := Color("c4b593")
const VEI := Color("e6d9b6")

var modell: Bymodell
var skala := 2.0
var flytt := Vector2.ZERO
var flate_storrelse := Vector2(1260, 836)
## Fylles under tegning. Brukes av røyken.
var skorsteiner: Array[Dictionary] = []
## Alt som står oppreist, sortert bakfra og frem. Byggelag trenger det.
var staaende: Array = []
var _oppskrifter := {}


## Fra kartkoordinat og høyde til piksler.
func skjerm(p: Vector2, h := 0.0) -> Vector2:
	return Vector2(p.x * skala, (p.y * KLEM - h) * skala) + flytt


func til_kart(p: Vector2) -> Vector2:
	var q := (p - flytt) / skala
	return Vector2(q.x, q.y / KLEM)


func flate(punkter: PackedVector2Array, h := 0.0) -> PackedVector2Array:
	var ut := PackedVector2Array()
	for p in punkter:
		ut.append(skjerm(p, h))
	return ut


func synlig(p: Vector2, rom := 24.0) -> bool:
	return Rect2(Vector2.ZERO, flate_storrelse).grow(rom * skala).has_point(skjerm(p))


func _draw() -> void:
	if modell == null:
		return
	skorsteiner.clear()
	staaende.clear()
	_terreng()
	for s in modell.strok:
		for i in s["tomter"].size():
			var tomt: Dictionary = s["tomter"][i]
			if tomt["under_bygging"]:
				_tomtegrunn(tomt, Color("a98d66"), 0.45)
			elif synlig(tomt["midt"]):
				var type := modell.innhold(s, i)
				var oppskrift := oppskrift_for(tomt, type)
				_tomtegrunn(tomt, oppskrift["grunn"], 0.47 if type == "lokke" else 0.45)
				staaende.append_array(ting_paa(tomt, type, skorsteiner))
	for merke in modell.data["landemerker"]:
		_landemerke(merke)
	staaende.sort_custom(func(a, b): return a["dybde"] < b["dybde"])
	for ting in staaende:
		if synlig(ting["midt"], 40.0):
			tegn_ting(ting)


func oppskrift_for(tomt: Dictionary, type: String) -> Dictionary:
	var nokkel := "%s%d" % [type, tomt["fro"]]
	if not _oppskrifter.has(nokkel):
		_oppskrifter[nokkel] = Kvartal.lag(type, tomt["fro"])
	return _oppskrifter[nokkel]


func _tomtegrunn(tomt: Dictionary, farge: Color, halv: float) -> void:
	draw_colored_polygon(flate(Bymodell.firkant(tomt["midt"], tomt["vinkel"], halv * Bymodell.RUTE)), farge)


## Husene og småtingene på en tomt, plassert på kartet.
func ting_paa(tomt: Dictionary, type: String, piper: Array[Dictionary]) -> Array:
	var oppskrift := oppskrift_for(tomt, type)
	var ut: Array = []
	var midt: Vector2 = tomt["midt"]
	var v: float = tomt["vinkel"]
	var side := Bymodell.RUTE * 0.94
	for hus in oppskrift["hus"]:
		var r: Rect2 = hus["rekt"]
		var hjorner := PackedVector2Array()
		for h in [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]:
			hjorner.append(midt + (h * side).rotated(v))
		var ting: Dictionary = hus.duplicate()
		ting["hva"] = "hus"
		ting["hjorner"] = hjorner
		ting["midt"] = (hjorner[0] + hjorner[2]) / 2.0
		ting["dybde"] = ting["midt"].y
		ut.append(ting)
		if ting["pipe"] and type != "lokke":
			piper.append({"pos": ting["midt"], "h": ting["hoyde"] + ting["mone"] + 0.8, "stor": false})
	for p in oppskrift["pynt"]:
		var ting: Dictionary = p.duplicate()
		ting["midt"] = midt + (p["pos"] * side).rotated(v)
		ting["vinkel"] = v
		ting["dybde"] = ting["midt"].y
		if ting.has("r"):
			ting["r"] = ting["r"] * side
		if ting["hva"] == "sti":
			ting["dybde"] = midt.y - Bymodell.RUTE
		ut.append(ting)
		if ting["hva"] == "pipe":
			piper.append({"pos": ting["midt"], "h": ting["h"] + 0.5, "stor": true})
	return ut


func tegn_ting(ting: Dictionary) -> void:
	match ting["hva"]:
		"hus": _hus(ting)
		"tre": _tre(ting["midt"], ting["r"])
		"pipe": _pipe(ting["midt"], ting["h"])
		"stillas": stillas(ting["midt"], Vector2(5.0, 3.4), ting["vinkel"], ting["h"])
		"stabel": _stabel(ting["midt"])
		"sti": _sti(ting)
		"spir": _spir(ting)
		"flagg": _flagg(ting)
		"soyler": _soyler(ting)
		"snor": _snor(ting)
		"pumpe": _pumpe(ting["midt"])
		"trikk": _trikk(ting)


# Landskapet

func _terreng() -> void:
	draw_rect(Rect2(Vector2.ZERO, flate_storrelse), LAND)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	_jorder(rng)
	for s in modell.strok:
		var farge := Color(modell.data["bydeler"][s["bydel"]]["farge"])
		draw_colored_polygon(flate(s["omriss"]), GATE.lerp(farge, 0.4))
	for gate in modell.data["gater"]:
		var linje := flate(Bymodell.punkter(gate["linje"]))
		var bredde: float = gate["bredde"]
		draw_polyline(linje, Color("9c8a68"), (bredde + 0.7) * skala, true)
		draw_polyline(linje, VEI, bredde * skala, true)
	for torg in modell.data["torg"]:
		draw_colored_polygon(_ellipse(Bymodell.punkt(torg["pos"]), Bymodell.punkt(torg["radius"])), VEI)
	for park in modell.data["parker"]:
		_parkanlegg(rng, Bymodell.punkt(park["pos"]), Bymodell.punkt(park["radius"]))
	for merke in modell.data["landemerker"]:
		var r: float = merke["radius"]
		draw_colored_polygon(_ellipse(Bymodell.punkt(merke["pos"]), Vector2(r, r * 0.8)), Color("e3d7ae", 0.85))
	var elv := flate(Bymodell.punkter(modell.data["elv"]))
	draw_polyline(elv, VANNKANT, 5.6 * skala, true)
	draw_polyline(elv, VANN, 4.2 * skala, true)
	for gate in modell.data["gater"]:
		_broer(gate)
	_fjorden(rng)
	for bane in modell.data["jernbane"]:
		var l := flate(Bymodell.punkter(bane))
		draw_polyline(l, Color("77695a"), 3.4 * skala, true)
		draw_polyline(l, Color("2f2822"), 1.5 * skala, true)
		for i in l.size() - 1:
			draw_dashed_line(l[i], l[i + 1], Color("c9bb98"), 0.6 * skala, 2.2 * skala)
	for s in modell.strok:
		_tiltak_i(s)


## Tiltakene i et strøk skal synes på kartet.
func _tiltak_i(s: Dictionary) -> void:
	if s["tiltak"].has("sporvei"):
		var spor := Bymodell.punkter(modell.regler_lk["strok"][s["id"]]["spor"])
		var linje := flate(spor)
		draw_polyline(linje, Color("35291f"), 1.5 * skala, true)
		draw_polyline(linje, VEI, 0.7 * skala, true)
		var siste := spor.size() - 1
		_pynt({"hva": "trikk", "retning": (spor[siste] - spor[siste - 1]).normalized()}, spor[siste].lerp(spor[siste - 1], 0.4))
	if s["tiltak"].has("vann"):
		var tomter: Array = s["tomter"]
		var steg := maxi(1, int(tomter.size() / 6.0))
		for i in range(0, tomter.size(), steg):
			var t: Dictionary = tomter[i]
			_pynt({"hva": "pumpe"}, t["midt"] + Vector2(0.5, 0.5).rotated(t["vinkel"]) * Bymodell.RUTE)
	if s["tiltak"].has("lokale"):
		var p := Bymodell.punkt(s["kjerne"])
		_kloss(p, Vector2(6, 3.6), float(s["vinkel"]), 6.6, 2.0, "c9764a", "7a2a20")
		_pynt({"hva": "flagg", "fra": 8.4}, p + Vector2(0, 0.4))


func _snor(t: Dictionary) -> void:
	var p: Vector2 = t["midt"]
	var a := p + Vector2(-2.4, 0)
	var b := p + Vector2(2.4, 0.4)
	draw_line(skjerm(a), skjerm(a, 2.2), Color("40301f"), maxf(1.0, 0.2 * skala))
	draw_line(skjerm(b), skjerm(b, 2.2), Color("40301f"), maxf(1.0, 0.2 * skala))
	draw_line(skjerm(a, 2.0), skjerm(b, 2.0), Color("2b2118"), maxf(1.0, 0.1 * skala))
	var toy := [Color("e9e0c8"), Color("9db0b8"), Color("d9cfae"), Color("a8584a")]
	for i in 4:
		var q := a.lerp(b, 0.14 + i * 0.22)
		draw_colored_polygon(PackedVector2Array([skjerm(q, 2.0), skjerm(q + Vector2(0.7, 0.05), 2.0), skjerm(q + Vector2(0.7, 0.05), 1.1), skjerm(q, 1.1)]), toy[i])


func _pumpe(p: Vector2) -> void:
	draw_circle(skjerm(p), 1.3 * skala, Color("86aab0"))
	draw_line(skjerm(p), skjerm(p, 2.4), Color("2f4a52"), 0.9 * skala)
	draw_line(skjerm(p, 2.2), skjerm(p + Vector2(1.3, 0), 1.9), Color("2f4a52"), 0.4 * skala)


## En sporvogn som står ved enden av linjen.
func _trikk(t: Dictionary) -> void:
	var p: Vector2 = t["midt"]
	var r: Vector2 = t["retning"]
	var tvers := r.orthogonal()
	var hjorner := PackedVector2Array([p - r * 2.8 - tvers * 0.75, p + r * 2.8 - tvers * 0.75, p + r * 2.8 + tvers * 0.75, p - r * 2.8 + tvers * 0.75])
	_hus({"hjorner": hjorner, "midt": p, "hoyde": 1.9, "mone": 0.25, "vegg": Color("2f5a4a"), "tak": Color("efe3bd"), "pipe": false, "vinduer": false})
	# Vindusrekka og hjulene.
	var side := tvers * (0.8 if tvers.y > 0.0 else -0.8)
	for i in 4:
		var a := p + side + r * (-2.2 + i * 1.25)
		_firkant_trygt(PackedVector2Array([skjerm(a, 0.9), skjerm(a + r * 0.8, 0.9), skjerm(a + r * 0.8, 1.65), skjerm(a, 1.65)]), Color("f3dc8e"))
	for hjul in [-1.8, 1.8]:
		draw_circle(skjerm(p + side + r * hjul, 0.1), 0.45 * skala, BLEKK)


## Jorder og skog utenfor strøkene, i et rutenett med litt uorden.
func _jorder(rng: RandomNumberGenerator) -> void:
	var toner := [Color("c5c286"), Color("d2c78e"), Color("b8bd80"), Color("cfbd85"), Color("bfc58c")]
	var y := -80.0
	while y < 520.0:
		var x := -40.0
		while x < 860.0:
			var p := Vector2(x + rng.randf_range(-6, 6), y + rng.randf_range(-5, 5))
			var mal := Vector2(rng.randf_range(20, 27), rng.randf_range(17, 22))
			var tone: Color = toner[rng.randi() % toner.size()]
			var skog := rng.randf() < (0.55 if y < 90.0 or x < 150.0 or x > 640.0 else 0.2)
			var vinkel := rng.randf_range(-0.25, 0.25)
			x += 24.0
			var antall := rng.randi_range(9, 16)
			var traer: Array[Vector2] = []
			for j in antall:
				traer.append(p + Vector2(rng.randf_range(-11, 11), rng.randf_range(-9, 9)))
			if not synlig(p, 30.0):
				continue
			var hjorner := PackedVector2Array()
			for h in [Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(0.5, 0.5), Vector2(-0.5, 0.5)]:
				hjorner.append(p + (h * mal).rotated(vinkel))
			draw_colored_polygon(flate(hjorner), tone)
			if not skog or not modell.strok_ved(p).is_empty():
				continue
			traer.sort_custom(func(a, b): return a.y < b.y)
			for q in traer:
				var fri := modell.strok_ved(q).is_empty()
				for gate in modell.data["gater"]:
					if fri and Bymodell.avstand(q, gate["linje"]) < 4.0:
						fri = false
				if fri:
					_gran(q)
		y += 19.0


func _gran(p: Vector2) -> void:
	draw_colored_polygon(PackedVector2Array([skjerm(p + Vector2(-1.9, 0), 0.6), skjerm(p, 6.0), skjerm(p, 0.2)]), Color("6f8355"))
	draw_colored_polygon(PackedVector2Array([skjerm(p, 0.2), skjerm(p, 6.0), skjerm(p + Vector2(1.9, 0), 0.6)]), Color("52653f"))


func _ellipse(midt: Vector2, r: Vector2) -> PackedVector2Array:
	var ring := PackedVector2Array()
	for i in 24:
		ring.append(midt + Vector2(cos(TAU * i / 24.0), sin(TAU * i / 24.0)) * r)
	return flate(ring)


func _parkanlegg(rng: RandomNumberGenerator, midt: Vector2, r: Vector2) -> void:
	draw_colored_polygon(_ellipse(midt, r), Color("93a86b"))
	draw_line(skjerm(midt - Vector2(r.x, 0)), skjerm(midt + Vector2(r.x, 0)), VEI, 0.7 * skala)
	draw_line(skjerm(midt - Vector2(0, r.y)), skjerm(midt + Vector2(0, r.y)), VEI, 0.7 * skala)
	for i in int(r.x * r.y / 4.0):
		var q := midt + Vector2.from_angle(rng.randf() * TAU) * r * sqrt(rng.randf()) * 0.92
		var fri := true
		for merke in modell.data["landemerker"]:
			if q.distance_to(Bymodell.punkt(merke["pos"])) < float(merke["radius"]):
				fri = false
		if fri:
			_tre(q, rng.randf_range(0.9, 1.5))


## Der en gate krysser elva, legges det en bro.
func _broer(gate: Dictionary) -> void:
	var linje: Array = gate["linje"]
	var elv: Array = modell.data["elv"]
	for i in linje.size() - 1:
		for j in elv.size() - 1:
			var treff = Geometry2D.segment_intersects_segment(Bymodell.punkt(linje[i]), Bymodell.punkt(linje[i + 1]), Bymodell.punkt(elv[j]), Bymodell.punkt(elv[j + 1]))
			if treff == null:
				continue
			var retning := (Bymodell.punkt(linje[i + 1]) - Bymodell.punkt(linje[i])).normalized()
			var a: Vector2 = treff - retning * 4.2
			var b: Vector2 = treff + retning * 4.2
			draw_line(skjerm(a), skjerm(b), Color("6b5a44"), (float(gate["bredde"]) + 1.4) * skala)
			draw_line(skjerm(a, 0.5), skjerm(b, 0.5), VEI, float(gate["bredde"]) * skala)


func _fjorden(rng: RandomNumberGenerator) -> void:
	var omriss := Bymodell.punkter(modell.data["fjord"])
	var strand := flate(omriss)
	draw_polyline(strand, Color("dccf9f"), 4.0 * skala, true)
	draw_colored_polygon(strand, VANN)
	# Havet fortsetter utover kartets kant.
	draw_colored_polygon(flate(PackedVector2Array([Vector2(-200, 345), Vector2(150, 352), Vector2(150, 480), Vector2(524, 480), Vector2(560, 700), Vector2(-200, 700)])), VANN)
	draw_polyline(strand.slice(0, strand.size() - 2), Color("a7c6c4"), 2.2 * skala, true)
	draw_polyline(strand.slice(0, strand.size() - 2), VANNKANT, maxf(1.0, 0.7 * skala), true)
	for i in 220:
		var p := Vector2(rng.randf_range(100, 520), rng.randf_range(355, 500))
		if Geometry2D.is_point_in_polygon(p, omriss):
			draw_line(skjerm(p), skjerm(p + Vector2(rng.randf_range(2.5, 6.0), 0)), Color("a2c1c3"), 0.45 * skala)
	for brygge in [[Vector2(430, 372), Vector2(443, 377)], [Vector2(433, 358), Vector2(447, 362)],
			[Vector2(468, 352), Vector2(472, 368)], [Vector2(481, 352), Vector2(486, 366)],
			[Vector2(336, 362), Vector2(339, 377)], [Vector2(322, 370), Vector2(327, 383)]]:
		draw_line(skjerm(brygge[0]), skjerm(brygge[1]), Color("75593f"), 2.2 * skala)
	for p in [Vector2(447, 392), Vector2(462, 412), Vector2(340, 388), Vector2(309, 403), Vector2(455, 368), Vector2(250, 428)]:
		var l := rng.randf_range(5.0, 8.0)
		var skrog := PackedVector2Array([p + Vector2(-l, 0), p + Vector2(-l * 0.6, 2.2), p + Vector2(l * 0.7, 2.2), p + Vector2(l, 0), p + Vector2(l * 0.5, -1.0), p + Vector2(-l * 0.7, -1.0)])
		draw_colored_polygon(flate(skrog), Color("4d3a2b"))
		for dx in [-l * 0.35, l * 0.3]:
			var fot: Vector2 = p + Vector2(dx, 0)
			draw_line(skjerm(fot), skjerm(fot, 9.0), BLEKK, 0.45 * skala)
			draw_colored_polygon(PackedVector2Array([skjerm(fot, 8.5), skjerm(fot + Vector2(3.2, 0), 3.5), skjerm(fot, 3.0)]), Color("ece2c6"))


# Bygninger og småting

## Et hus er en kloss med saltak. Bare veggene som vender mot betrakteren tegnes.
func _hus(h: Dictionary) -> void:
	var g: PackedVector2Array = h["hjorner"]
	var hoyde: float = h["hoyde"]
	var midt: Vector2 = h["midt"]
	var lang_x := g[0].distance_to(g[1]) >= g[1].distance_to(g[2])
	var forste := 0 if lang_x else 1
	var a := g[forste]
	var b := g[(forste + 1) % 4]
	var c := g[(forste + 2) % 4]
	var d := g[(forste + 3) % 4]
	var mone_a := (a + d) / 2.0
	var mone_b := (b + c) / 2.0
	var topp: float = hoyde + h["mone"]
	# Skyggen faller mot høyre.
	draw_colored_polygon(PackedVector2Array([skjerm(b), skjerm(c), skjerm(c + Vector2(hoyde * 0.35, 0.4)), skjerm(b + Vector2(hoyde * 0.35, 0.4))]), Color(0.16, 0.12, 0.06, 0.2))
	var sider := [[a, b], [b, c], [c, d], [d, a]]
	for i in 4:
		var p: Vector2 = sider[i][0]
		var q: Vector2 = sider[i][1]
		var ut := ((p + q) / 2.0 - midt).normalized()
		if ut.y <= 0.02:
			continue
		var farge: Color = h["vegg"]
		farge = farge.darkened(clampf(0.14 + ut.x * 0.24, 0.0, 0.42))
		_firkant_trygt(PackedVector2Array([skjerm(p), skjerm(q), skjerm(q, hoyde), skjerm(p, hoyde)]), farge)
		if skala >= 3.4 and hoyde > 0.8 and h.get("vinduer", true):
			_vinduer(p, q, hoyde)
		if i % 2 == 1 and h["mone"] > 0.05:
			var spiss := mone_b if i == 1 else mone_a
			_firkant_trygt(PackedVector2Array([skjerm(p, hoyde), skjerm(q, hoyde), skjerm(spiss, topp)]), farge)
	if h.get("uten_tak", false):
		return
	var tak: Color = h["tak"]
	var flater := [[a, b, mone_b, mone_a], [d, c, mone_b, mone_a]]
	if (a.y + b.y) > (c.y + d.y):
		flater.reverse()
	for i in 2:
		var f: Array = flater[i]
		var vendt: float = ((f[0] + f[1]) / 2.0 - midt).normalized().x
		_firkant_trygt(PackedVector2Array([skjerm(f[0], hoyde), skjerm(f[1], hoyde), skjerm(f[2], topp), skjerm(f[3], topp)]),
				tak.lightened(0.12) if vendt < 0.0 else tak.darkened(0.12))
	draw_line(skjerm(mone_a, topp), skjerm(mone_b, topp), tak.darkened(0.35), maxf(1.0, 0.12 * skala))
	draw_line(skjerm(c, hoyde), skjerm(d, hoyde), Color(0.95, 0.9, 0.75, 0.35), maxf(1.0, 0.12 * skala))
	if h["pipe"]:
		draw_line(skjerm(midt, topp - 0.3), skjerm(midt, topp + 0.8), Color("5a3328"), 0.6 * skala)


## En flate som er nesten flat på skjermen kan ikke fylles, og hoppes over.
func _firkant_trygt(p: PackedVector2Array, farge: Color) -> void:
	if not Geometry2D.triangulate_polygon(p).is_empty():
		draw_colored_polygon(p, farge)


func _vinduer(p: Vector2, q: Vector2, hoyde: float) -> void:
	var etasjer := maxi(1, int(hoyde / 1.25))
	var antall := maxi(1, int(p.distance_to(q) / 1.15))
	for e in etasjer:
		var h := (e + 0.35) * hoyde / etasjer
		for n in antall:
			var t := (n + 0.32) / antall
			var u := t + 0.36 / antall
			_firkant_trygt(PackedVector2Array([
				skjerm(p.lerp(q, t), h), skjerm(p.lerp(q, u), h),
				skjerm(p.lerp(q, u), h + hoyde / etasjer * 0.45), skjerm(p.lerp(q, t), h + hoyde / etasjer * 0.45)]),
				Color("3a2f2a", 0.85))


func _tre(p: Vector2, r: float) -> void:
	draw_circle(skjerm(p + Vector2(r * 0.5, 0.2)), r * 0.8 * skala, Color(0.2, 0.18, 0.1, 0.25))
	draw_circle(skjerm(p, r), r * skala, Color("55693d"))
	draw_circle(skjerm(p + Vector2(-r * 0.25, 0), r * 1.3), r * 0.65 * skala, Color("7d9355"))


func _pipe(p: Vector2, h: float) -> void:
	if h < 0.3:
		return
	draw_colored_polygon(PackedVector2Array([skjerm(p + Vector2(-0.9, 0)), skjerm(p + Vector2(0.9, 0)), skjerm(p + Vector2(0.55, 0), h), skjerm(p + Vector2(-0.55, 0), h)]), Color("8a3f2e"))
	draw_colored_polygon(PackedVector2Array([skjerm(p + Vector2(0.1, 0)), skjerm(p + Vector2(0.9, 0)), skjerm(p + Vector2(0.55, 0), h), skjerm(p + Vector2(0.05, 0), h)]), Color("6a2f24"))
	draw_line(skjerm(p + Vector2(-0.75, 0), h), skjerm(p + Vector2(0.75, 0), h), BLEKK, 0.5 * skala)


func stillas(p: Vector2, mal: Vector2, vinkel: float, h: float) -> void:
	var fot: Array[Vector2] = []
	for k in [Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(0.5, 0.5), Vector2(-0.5, 0.5)]:
		fot.append(p + (k * mal).rotated(vinkel))
	var treverk := Color("5d452c")
	for q in fot:
		draw_line(skjerm(q), skjerm(q, h + 1.0), treverk, 0.3 * skala)
	var niva := 1.4
	while niva <= h + 0.01:
		for i in 4:
			draw_line(skjerm(fot[i], niva), skjerm(fot[(i + 1) % 4], niva), treverk, 0.22 * skala)
		niva += 1.4


func _stabel(p: Vector2) -> void:
	draw_colored_polygon(PackedVector2Array([skjerm(p + Vector2(-0.8, 0)), skjerm(p + Vector2(0.8, 0)), skjerm(p + Vector2(0.6, 0), 0.8), skjerm(p + Vector2(-0.6, 0), 0.8)]), Color("7b5c3a"))


func _sti(t: Dictionary) -> void:
	var p: Vector2 = t["midt"]
	for akse in [Vector2(3.6, 0), Vector2(0, 3.6)]:
		var a: Vector2 = akse.rotated(t["vinkel"])
		draw_line(skjerm(p - a), skjerm(p + a), VEI, 0.9 * skala)
	draw_circle(skjerm(p), 1.1 * skala, VEI)


func _spir(t: Dictionary) -> void:
	var p: Vector2 = t["midt"]
	var b: float = t["bredde"]
	var fra: float = t["fra"]
	var til: float = t["til"]
	var v := skjerm(p + Vector2(-b / 2.0, 0), fra)
	var f := skjerm(p + Vector2(0, b / 2.0), fra)
	var h := skjerm(p + Vector2(b / 2.0, 0), fra)
	var spiss := skjerm(p, til)
	draw_colored_polygon(PackedVector2Array([v, f, spiss]), Color(t["farge"]).lightened(0.12))
	draw_colored_polygon(PackedVector2Array([f, h, spiss]), Color(t["farge"]).darkened(0.15))
	draw_line(spiss, skjerm(p, til + 1.6), Color("c9a24a"), maxf(1.0, 0.25 * skala))


func _flagg(t: Dictionary) -> void:
	var p: Vector2 = t["midt"]
	var fot: float = t["fra"]
	draw_line(skjerm(p, fot), skjerm(p, fot + 5.0), BLEKK, maxf(1.0, 0.25 * skala))
	draw_colored_polygon(PackedVector2Array([skjerm(p, fot + 5.0), skjerm(p + Vector2(3.2, 0), fot + 4.6), skjerm(p + Vector2(3.2, 0), fot + 3.0), skjerm(p, fot + 3.3)]), Color("a8332a"))


func _soyler(t: Dictionary) -> void:
	var a: Vector2 = t["fra_punkt"]
	var b: Vector2 = t["til_punkt"]
	var h: float = t["h"]
	for i in 7:
		var p := a.lerp(b, i / 6.0)
		draw_line(skjerm(p), skjerm(p, h), Color("f4ecd2"), 0.55 * skala)
	draw_colored_polygon(PackedVector2Array([skjerm(a, h), skjerm(b, h), skjerm(a.lerp(b, 0.5), h + 1.7)]), Color("efe4c4"))


# Landemerker, satt sammen av de samme klossene som husene.

func _landemerke(m: Dictionary) -> void:
	var p := Bymodell.punkt(m["pos"])
	match m["id"]:
		"slottet":
			_kloss(p + Vector2(0, -1), Vector2(15, 4.4), -8, 6.2, 1.5, "efe0b2", "56606a")
			_kloss(p + Vector2(-6.8, 2.4), Vector2(3.8, 7), -8, 5.6, 1.3, "efe0b2", "56606a")
			_kloss(p + Vector2(7.0, 0.5), Vector2(3.8, 7), -8, 5.6, 1.3, "efe0b2", "56606a")
			_pynt({"hva": "soyler", "fra_punkt": p + Vector2(-3.6, 2.2), "til_punkt": p + Vector2(3.4, 1.2), "h": 5.0}, p + Vector2(0, 2.4))
			_pynt({"hva": "flagg", "fra": 7.6}, p + Vector2(0, 2.6))
		"universitetet":
			_kloss(p + Vector2(0, -2.5), Vector2(9, 3.4), -10, 5.0, 2.0, "e8dab6", "50555c")
			_kloss(p + Vector2(-6, 1.6), Vector2(3.4, 6), -10, 4.2, 1.4, "e8dab6", "50555c")
			_kloss(p + Vector2(6, -0.4), Vector2(3.4, 6), -10, 4.2, 1.4, "e8dab6", "50555c")
			_pynt({"hva": "soyler", "fra_punkt": p + Vector2(-2.4, -0.4), "til_punkt": p + Vector2(2.4, -1.2), "h": 4.0}, p + Vector2(0, -0.2))
		"stortinget":
			_kloss(p + Vector2(0, -1), Vector2(11, 4.4), -6, 5.6, 1.5, "e0a84e", "5c5a58")
			for k in [[-2.4, 1.8], [0.0, 2.9], [2.4, 1.5]]:
				_kloss(p + Vector2(k[0], k[1]), Vector2(2.8, 3.2), -6 + k[0] * 9, 6.4, 1.2, "eab65c", "6a625a")
			_pynt({"hva": "flagg", "fra": 7.4}, p + Vector2(0, 3.2))
		"akershus":
			_kloss(p + Vector2(-1, -6), Vector2(14, 4.2), 28, 5.6, 3.0, "93867a", "4c6468")
			_kloss(p + Vector2(-7, 1), Vector2(4.6, 4.6), 28, 9.5, 0.4, "a39584", "4c6468")
			_pynt({"hva": "spir", "bredde": 4.6, "fra": 9.8, "til": 17.0, "farge": "5b8478"}, p + Vector2(-7, 1.1))
			_kloss(p + Vector2(6, -1), Vector2(4.4, 4.4), 28, 7.6, 0.4, "9c8e7e", "4c6468")
			_pynt({"hva": "spir", "bredde": 4.4, "fra": 7.9, "til": 12.5, "farge": "5b8478"}, p + Vector2(6, -0.9))
			_kloss(p + Vector2(3, 6), Vector2(12, 3.2), -14, 4.0, 2.0, "877a6e", "6b4034")
			_kloss(p + Vector2(-5, 8), Vector2(9, 1.4), 20, 2.4, 0.1, "7a6e62", "7a6e62")
		"ostbanen":
			_kloss(p + Vector2(0.5, -3.8), Vector2(15, 4.0), 3, 4.4, 2.6, "d3ac78", "454a52")
			_kloss(p + Vector2(-7, -0.4), Vector2(3.8, 9), 3, 5.8, 1.8, "dcb988", "454a52")
		"vestbanen":
			_kloss(p, Vector2(10, 4), 12, 4.4, 2.2, "d3ac78", "454a52")
			_kloss(p + Vector2(0, 1), Vector2(3, 4.4), 12, 6.0, 1.4, "dcb988", "454a52")
		"gronland_kirke":
			_kirke(p, "a8523a", "4f5a60")
		"sofienberg_kirke":
			_kirke(p, "b1603f", "454a52")
		"var_frelsers":
			_kirke(p, "9e4c37", "5b8478")


func _kirke(p: Vector2, vegg: String, tak: String) -> void:
	_kloss(p + Vector2(1.6, -0.6), Vector2(8, 4), -14, 4.8, 3.2, vegg, tak)
	_kloss(p + Vector2(-3.4, 0.8), Vector2(3.2, 3.2), -14, 9.0, 0.3, vegg, tak)
	_pynt({"hva": "spir", "bredde": 3.2, "fra": 9.2, "til": 16.0, "farge": tak}, p + Vector2(-3.4, 0.9))


func _kloss(midt: Vector2, mal: Vector2, grader: float, hoyde: float, mone: float, vegg: String, tak: String) -> void:
	var v := deg_to_rad(grader)
	var hjorner := PackedVector2Array()
	for h in [Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(0.5, 0.5), Vector2(-0.5, 0.5)]:
		hjorner.append(midt + (h * mal).rotated(v))
	staaende.append({"hva": "hus", "hjorner": hjorner, "midt": midt, "hoyde": hoyde, "mone": mone, "vegg": Color(vegg), "tak": Color(tak), "pipe": false, "dybde": midt.y})


func _pynt(ting: Dictionary, midt: Vector2) -> void:
	ting["midt"] = midt
	ting["dybde"] = midt.y + 0.05
	staaende.append(ting)
