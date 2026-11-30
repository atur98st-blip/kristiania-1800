class_name Bytegner
extends RefCounted
## Former landskapet, husene og alt annet på kartet til trekanter. Koordinatene
## er kartets egne, klemt i høyden, så kameraet bare trenger å skalere og flytte.
##
## En "ting" er {"dybde": tall, "flate": Flate}. Ting med lav dybde ligger bakerst.

const KLEM := 0.68
const BLEKK := Color("2b2118")
const LAND := Color("cbc690")
const VANN := Color("86aab0")
const VANNKANT := Color("4d6f76")
const GATE := Color("c4b593")
const VEI := Color("e6d9b6")

var modell: Bymodell
## Flaten det tegnes på akkurat nå.
var f: Flate


static func skjerm(p: Vector2, h := 0.0) -> Vector2:
	return Vector2(p.x, p.y * KLEM - h)


func flate(punkter: PackedVector2Array, h := 0.0) -> PackedVector2Array:
	var ut := PackedVector2Array()
	for p in punkter:
		ut.append(skjerm(p, h))
	return ut


# Landskapet, som aldri endres

func terreng() -> Flate:
	f = Flate.new()
	f.firkant(Vector2(-400, -400), Vector2(1200, -400), Vector2(1200, 700), Vector2(-400, 700), LAND)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	_jorder(rng)
	for s in modell.strok:
		var farge := Color(modell.data["bydeler"][s["bydel"]]["farge"])
		f.mangekant(flate(s["omriss"]), GATE.lerp(farge, 0.4))
	for gate in modell.data["gater"]:
		var l := flate(Bymodell.punkter(gate["linje"]))
		var bredde: float = gate["bredde"]
		f.strek(l, bredde + 0.7, Color("9c8a68"))
		f.strek(l, bredde, VEI)
	for torg in modell.data["torg"]:
		f.vifte(_ellipse(Bymodell.punkt(torg["pos"]), Bymodell.punkt(torg["radius"])), VEI)
	for park in modell.data["parker"]:
		_parkanlegg(rng, Bymodell.punkt(park["pos"]), Bymodell.punkt(park["radius"]))
	for merke in modell.data["landemerker"]:
		var r: float = merke["radius"]
		f.vifte(_ellipse(Bymodell.punkt(merke["pos"]), Vector2(r, r * 0.8)), Color("e3d7ae", 0.85))
	var elv := flate(Bymodell.punkter(modell.data["elv"]))
	f.strek(elv, 5.6, VANNKANT)
	f.strek(elv, 4.2, VANN)
	for gate in modell.data["gater"]:
		_broer(gate)
	_fjorden(rng)
	for bane in modell.data["jernbane"]:
		var l := flate(Bymodell.punkter(bane))
		f.strek(l, 3.4, Color("77695a"))
		f.strek(l, 1.5, Color("2f2822"))
		for i in l.size() - 1:
			f.stiplet(l[i], l[i + 1], 0.6, Color("c9bb98"), 2.2)
	return f


## Jorder og skog utenfor strøkene, i et rutenett med litt uorden.
func _jorder(rng: RandomNumberGenerator) -> void:
	var toner := [Color("c5c286"), Color("d2c78e"), Color("b8bd80"), Color("cfbd85"), Color("bfc58c")]
	var y := -270.0
	while y < 760.0:
		var x := -190.0
		while x < 980.0:
			var p := Vector2(x + rng.randf_range(-6, 6), y + rng.randf_range(-5, 5))
			var mal := Vector2(rng.randf_range(20, 27), rng.randf_range(17, 22))
			var tone: Color = toner[rng.randi() % toner.size()]
			var skog := rng.randf() < (0.55 if y < 90.0 or x < 150.0 or x > 640.0 else 0.2)
			var vinkel := rng.randf_range(-0.25, 0.25)
			x += 24.0
			var traer: Array[Vector2] = []
			for j in rng.randi_range(8, 13):
				traer.append(p + Vector2(rng.randf_range(-11, 11), rng.randf_range(-9, 9)))
			var hjorner := PackedVector2Array()
			for h in [Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(0.5, 0.5), Vector2(-0.5, 0.5)]:
				hjorner.append(p + (h * mal).rotated(vinkel))
			f.vifte(flate(hjorner), tone)
			if not skog or not modell.strok_ved(p).is_empty():
				continue
			traer.sort_custom(func(a, b): return a.y < b.y)
			for q in traer:
				var fri := modell.strok_ved(q).is_empty()
				if fri and q.x > 100.0 and q.x < 680.0 and q.y > -20.0:
					for gate in modell.data["gater"]:
						if fri and Bymodell.avstand(q, gate["linje"]) < 4.0:
							fri = false
				if fri:
					_gran(q)
		y += 19.0


func _gran(p: Vector2) -> void:
	f.trekant(skjerm(p + Vector2(-1.9, 0), 0.6), skjerm(p, 6.0), skjerm(p, 0.2), Color("6f8355"))
	f.trekant(skjerm(p, 0.2), skjerm(p, 6.0), skjerm(p + Vector2(1.9, 0), 0.6), Color("52653f"))


func _ellipse(midt: Vector2, r: Vector2) -> PackedVector2Array:
	var ring := PackedVector2Array()
	for i in 24:
		ring.append(midt + Vector2(cos(TAU * i / 24.0), sin(TAU * i / 24.0)) * r)
	return flate(ring)


func _parkanlegg(rng: RandomNumberGenerator, midt: Vector2, r: Vector2) -> void:
	f.vifte(_ellipse(midt, r), Color("93a86b"))
	f.linje(skjerm(midt - Vector2(r.x, 0)), skjerm(midt + Vector2(r.x, 0)), 0.7, VEI)
	f.linje(skjerm(midt - Vector2(0, r.y)), skjerm(midt + Vector2(0, r.y)), 0.7, VEI)
	var traer: Array[Vector2] = []
	for i in int(r.x * r.y / 4.0):
		var q := midt + Vector2.from_angle(rng.randf() * TAU) * r * sqrt(rng.randf()) * 0.92
		var fri := true
		for merke in modell.data["landemerker"]:
			if q.distance_to(Bymodell.punkt(merke["pos"])) < float(merke["radius"]):
				fri = false
		if fri:
			traer.append(q)
	traer.sort_custom(func(a, b): return a.y < b.y)
	for q in traer:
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
			f.linje(skjerm(a), skjerm(b), float(gate["bredde"]) + 1.4, Color("6b5a44"))
			f.linje(skjerm(a, 0.5), skjerm(b, 0.5), float(gate["bredde"]), VEI)


func _fjorden(rng: RandomNumberGenerator) -> void:
	var omriss := Bymodell.punkter(modell.data["fjord"])
	var strand := flate(omriss)
	f.strek(strand, 4.0, Color("dccf9f"))
	f.mangekant(strand, VANN)
	# Havet fortsetter utover kartets kant.
	f.mangekant(flate(PackedVector2Array([Vector2(-600, 345), Vector2(150, 352), Vector2(150, 479), Vector2(524, 479), Vector2(640, 1100), Vector2(-600, 1100)])), VANN)
	var kyst := strand.slice(0, strand.size() - 2)
	f.strek(kyst, 2.2, Color("a7c6c4"))
	f.strek(kyst, 0.7, VANNKANT)
	for i in 700:
		var p := Vector2(rng.randf_range(-150, 560), rng.randf_range(355, 720))
		if p.y > 480.0 and p.x < 500.0 or Geometry2D.is_point_in_polygon(p, omriss):
			f.linje(skjerm(p), skjerm(p + Vector2(rng.randf_range(2.5, 6.0), 0)), 0.45, Color("a2c1c3"))
	for brygge in [[Vector2(430, 372), Vector2(443, 377)], [Vector2(433, 358), Vector2(447, 362)],
			[Vector2(468, 352), Vector2(472, 368)], [Vector2(481, 352), Vector2(486, 366)],
			[Vector2(336, 362), Vector2(339, 377)], [Vector2(322, 370), Vector2(327, 383)]]:
		f.linje(skjerm(brygge[0]), skjerm(brygge[1]), 2.2, Color("75593f"))
	for p in [Vector2(447, 392), Vector2(462, 412), Vector2(340, 388), Vector2(309, 403), Vector2(455, 368), Vector2(250, 428)]:
		var l := rng.randf_range(5.0, 8.0)
		var skrog := PackedVector2Array([p + Vector2(-l, 0), p + Vector2(-l * 0.6, 2.2), p + Vector2(l * 0.7, 2.2), p + Vector2(l, 0), p + Vector2(l * 0.5, -1.0), p + Vector2(-l * 0.7, -1.0)])
		f.vifte(flate(skrog), Color("4d3a2b"))
		for dx in [-l * 0.35, l * 0.3]:
			var fot: Vector2 = p + Vector2(dx, 0)
			f.linje(skjerm(fot), skjerm(fot, 9.0), 0.45, BLEKK)
			f.trekant(skjerm(fot, 8.5), skjerm(fot + Vector2(3.2, 0), 3.5), skjerm(fot, 3.0), Color("ece2c6"))


# Flatene under husene

func tomtegrunn(flate_: Flate, tomt: Dictionary, farge: Color, halv := 0.45) -> void:
	var p := flate(Bymodell.firkant(tomt["midt"], tomt["vinkel"], halv * Bymodell.RUTE))
	flate_.vifte(p, farge)


## Rød ramme rundt slumkvartalene, så de er til å finne på hele bykartet.
func slumramme(flate_: Flate, tomt: Dictionary) -> void:
	var p := flate(Bymodell.firkant(tomt["midt"], tomt["vinkel"], Bymodell.RUTE * 0.52))
	for i in 4:
		flate_.linje(p[i], p[(i + 1) % 4], 0.55, Color("b0281a"))


## Sporveien ligger på bakken, under husene.
func spor(flate_: Flate, s: Dictionary) -> void:
	var linje := flate(Bymodell.punkter(modell.regler_lk["strok"][s["id"]]["spor"]))
	flate_.strek(linje, 1.5, Color("35291f"))
	flate_.strek(linje, 0.7, VEI)


# Ting på tomtene

## Husene og småtingene på en tomt. Piper som skal ryke, legges i `piper`.
## `reisning` går fra 0 til 1 mens et bygg reises, `tak` mens taket legges.
func tomt_ting(tomt: Dictionary, type: String, piper: Array, reisning := 1.0, tak := 1.0) -> Array:
	var oppskrift := Kvartal.lag(type, tomt["fro"])
	var ut: Array = []
	var midt: Vector2 = tomt["midt"]
	var v: float = tomt["vinkel"]
	var side := Bymodell.RUTE * 0.94
	for hus in oppskrift["hus"]:
		if reisning <= 0.0:
			continue
		var r: Rect2 = hus["rekt"]
		var hjorner := PackedVector2Array()
		for h in [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]:
			hjorner.append(midt + (h * side).rotated(v))
		var h: Dictionary = hus.duplicate()
		h["hjorner"] = hjorner
		h["midt"] = (hjorner[0] + hjorner[2]) / 2.0
		h["hoyde"] = h["hoyde"] * reisning
		h["mone"] = h["mone"] * tak
		h["uten_tak"] = tak <= 0.0
		h["pipe"] = h["pipe"] and tak >= 1.0
		ut.append(_ny_ting(h["midt"].y, func(): _hus(h)))
		if h["pipe"] and type != "lokke":
			piper.append({"pos": h["midt"], "h": h["hoyde"] + h["mone"] + 0.8, "stor": false})
	for p in oppskrift["pynt"]:
		var pos: Vector2 = midt + (p["pos"] * side).rotated(v)
		match p["hva"]:
			"tre":
				var r: float = p["r"] * side * smoothstep(0.2, 1.0, reisning)
				if r > 0.15:
					ut.append(_ny_ting(pos.y, func(): _tre(pos, r)))
			"pipe":
				var h: float = p["h"] * smoothstep(0.3, 1.0, reisning)
				if h > 0.3:
					ut.append(_ny_ting(pos.y, func(): _pipe(pos, h)))
					if reisning >= 1.0:
						piper.append({"pos": pos, "h": h + 0.5, "stor": true})
			"stillas":
				ut.append(_ny_ting(pos.y, func(): stillas(pos, Vector2(5.0, 3.4), v, p["h"])))
			"stabel":
				ut.append(_ny_ting(pos.y, func(): _stabel(pos)))
			"sti":
				ut.append(_ny_ting(midt.y - Bymodell.RUTE, func(): _sti(pos, v)))
			"snor":
				ut.append(_ny_ting(pos.y, func(): _snor(pos)))
	return ut


## En byggeplass: grunnen ryddes, veggene reises i stillas, så kommer taket.
func byggeplass_ting(tomt: Dictionary, fremdrift: float, piper: Array) -> Array:
	var type: String = tomt["bygg"]
	var ut: Array = []
	if type == "lokke":
		# Riving: skurene synker sammen.
		var igjen := maxf(0.0, 1.0 - fremdrift * 1.15)
		return tomt_ting(tomt, "slum", piper, igjen, maxf(0.0, 1.0 - fremdrift * 1.8))
	var reisning := smoothstep(0.12, 0.75, fremdrift)
	ut = tomt_ting(tomt, type, piper, reisning, smoothstep(0.75, 0.92, fremdrift))
	var midt: Vector2 = tomt["midt"]
	if fremdrift < 0.92 and type != "park":
		var hoyde := 5.4 * clampf(reisning + 0.18, 0.0, 1.0) * (0.55 if type == "trehus" else 1.0)
		ut.append(_ny_ting(midt.y + 3.4, func(): stillas(midt + Vector2(0, 3.2), Vector2(5.0, 3.4), tomt["vinkel"], hoyde)))
	if fremdrift < 0.85:
		for dx in [-3.0, 3.2]:
			ut.append(_ny_ting(midt.y + 4.0, func(): _stabel(midt + Vector2(dx, 4.0))))
	return ut


## Pumper, møtelokale og sporvogn i et strøk med tiltak.
func tiltak_ting(s: Dictionary) -> Array:
	var ut: Array = []
	if s["tiltak"].has("vann"):
		var tomter: Array = s["tomter"]
		var steg := maxi(1, int(tomter.size() / 6.0))
		for i in range(0, tomter.size(), steg):
			var t: Dictionary = tomter[i]
			var p: Vector2 = t["midt"] + Vector2(0.5, 0.5).rotated(t["vinkel"]) * Bymodell.RUTE
			ut.append(_ny_ting(p.y, func(): _pumpe(p)))
	if s["tiltak"].has("lokale"):
		var p := Bymodell.punkt(s["kjerne"])
		ut.append_array(_kloss(p, Vector2(6, 3.6), float(s["vinkel"]), 6.6, 2.0, "c9764a", "7a2a20"))
		ut.append(_ny_ting(p.y + 0.5, func(): _flagg(p + Vector2(0, 0.4), 8.4)))
	if s["tiltak"].has("sporvei"):
		var linje := Bymodell.punkter(modell.regler_lk["strok"][s["id"]]["spor"])
		var siste := linje.size() - 1
		var retning := (linje[siste] - linje[siste - 1]).normalized()
		var p := linje[siste].lerp(linje[siste - 1], 0.4)
		ut.append(_ny_ting(p.y, func(): _trikk(p, retning)))
	return ut


func _ny_ting(dybde: float, tegn: Callable) -> Dictionary:
	f = Flate.new()
	tegn.call()
	return {"dybde": dybde, "flate": f}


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
	f.firkant(skjerm(b), skjerm(c), skjerm(c + Vector2(hoyde * 0.35, 0.4)), skjerm(b + Vector2(hoyde * 0.35, 0.4)), Color(0.16, 0.12, 0.06, 0.2))
	var sider := [[a, b], [b, c], [c, d], [d, a]]
	for i in 4:
		var p: Vector2 = sider[i][0]
		var q: Vector2 = sider[i][1]
		var ut := ((p + q) / 2.0 - midt).normalized()
		if ut.y <= 0.02:
			continue
		var farge: Color = h["vegg"]
		farge = farge.darkened(clampf(0.14 + ut.x * 0.24, 0.0, 0.42))
		f.firkant(skjerm(p), skjerm(q), skjerm(q, hoyde), skjerm(p, hoyde), farge)
		if hoyde > 0.8 and h.get("vinduer", true):
			_vinduer(p, q, hoyde)
		if i % 2 == 1 and h["mone"] > 0.05:
			var spiss := mone_b if i == 1 else mone_a
			f.trekant(skjerm(p, hoyde), skjerm(q, hoyde), skjerm(spiss, topp), farge)
	if h.get("uten_tak", false):
		return
	var tak: Color = h["tak"]
	var flater := [[a, b, mone_b, mone_a], [d, c, mone_b, mone_a]]
	if (a.y + b.y) > (c.y + d.y):
		flater.reverse()
	for i in 2:
		var fl: Array = flater[i]
		var vendt: float = ((fl[0] + fl[1]) / 2.0 - midt).normalized().x
		f.firkant(skjerm(fl[0], hoyde), skjerm(fl[1], hoyde), skjerm(fl[2], topp), skjerm(fl[3], topp),
				tak.lightened(0.12) if vendt < 0.0 else tak.darkened(0.12))
	f.linje(skjerm(mone_a, topp), skjerm(mone_b, topp), 0.16, tak.darkened(0.35))
	f.linje(skjerm(c, hoyde), skjerm(d, hoyde), 0.14, Color(0.95, 0.9, 0.75, 0.35))
	if h["pipe"]:
		f.linje(skjerm(midt, topp - 0.3), skjerm(midt, topp + 0.8), 0.6, Color("5a3328"))


func _vinduer(p: Vector2, q: Vector2, hoyde: float) -> void:
	var etasjer := maxi(1, int(hoyde / 1.25))
	var antall := maxi(1, int(p.distance_to(q) / 1.15))
	for e in etasjer:
		var h := (e + 0.35) * hoyde / etasjer
		var hh := h + hoyde / etasjer * 0.45
		for n in antall:
			var t := (n + 0.32) / antall
			var u := t + 0.36 / antall
			f.firkant(skjerm(p.lerp(q, t), h), skjerm(p.lerp(q, u), h), skjerm(p.lerp(q, u), hh), skjerm(p.lerp(q, t), hh),
					Color("3a2f2a", 0.85), 1.0)


func _tre(p: Vector2, r: float) -> void:
	f.sirkel(skjerm(p + Vector2(r * 0.5, 0.2)), r * 0.8, Color(0.2, 0.18, 0.1, 0.25), 8)
	f.sirkel(skjerm(p, r), r, Color("55693d"), 10)
	f.sirkel(skjerm(p + Vector2(-r * 0.25, 0), r * 1.3), r * 0.65, Color("7d9355"), 8)


func _pipe(p: Vector2, h: float) -> void:
	f.firkant(skjerm(p + Vector2(-0.9, 0)), skjerm(p + Vector2(0.9, 0)), skjerm(p + Vector2(0.55, 0), h), skjerm(p + Vector2(-0.55, 0), h), Color("8a3f2e"))
	f.firkant(skjerm(p + Vector2(0.1, 0)), skjerm(p + Vector2(0.9, 0)), skjerm(p + Vector2(0.55, 0), h), skjerm(p + Vector2(0.05, 0), h), Color("6a2f24"))
	f.linje(skjerm(p + Vector2(-0.75, 0), h), skjerm(p + Vector2(0.75, 0), h), 0.5, BLEKK)


func stillas(p: Vector2, mal: Vector2, vinkel: float, h: float) -> void:
	var fot: Array[Vector2] = []
	for k in [Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(0.5, 0.5), Vector2(-0.5, 0.5)]:
		fot.append(p + (k * mal).rotated(vinkel))
	var treverk := Color("5d452c")
	for q in fot:
		f.linje(skjerm(q), skjerm(q, h + 1.0), 0.3, treverk)
	var niva := 1.4
	while niva <= h + 0.01:
		for i in 4:
			f.linje(skjerm(fot[i], niva), skjerm(fot[(i + 1) % 4], niva), 0.22, treverk)
		niva += 1.4


func _stabel(p: Vector2) -> void:
	f.firkant(skjerm(p + Vector2(-0.8, 0)), skjerm(p + Vector2(0.8, 0)), skjerm(p + Vector2(0.6, 0), 0.8), skjerm(p + Vector2(-0.6, 0), 0.8), Color("7b5c3a"))


func _sti(p: Vector2, vinkel: float) -> void:
	for akse in [Vector2(3.6, 0), Vector2(0, 3.6)]:
		var a: Vector2 = akse.rotated(vinkel)
		f.linje(skjerm(p - a), skjerm(p + a), 0.9, VEI)
	f.sirkel(skjerm(p), 1.1, VEI)


func _snor(p: Vector2) -> void:
	var a := p + Vector2(-2.4, 0)
	var b := p + Vector2(2.4, 0.4)
	f.linje(skjerm(a), skjerm(a, 2.2), 0.2, Color("40301f"))
	f.linje(skjerm(b), skjerm(b, 2.2), 0.2, Color("40301f"))
	f.linje(skjerm(a, 2.0), skjerm(b, 2.0), 0.1, BLEKK)
	var toy := [Color("e9e0c8"), Color("9db0b8"), Color("d9cfae"), Color("a8584a")]
	for i in 4:
		var q := a.lerp(b, 0.14 + i * 0.22)
		f.firkant(skjerm(q, 2.0), skjerm(q + Vector2(0.7, 0.05), 2.0), skjerm(q + Vector2(0.7, 0.05), 1.1), skjerm(q, 1.1), toy[i])


func _pumpe(p: Vector2) -> void:
	f.sirkel(skjerm(p), 1.3, Color("86aab0"))
	f.linje(skjerm(p), skjerm(p, 2.4), 0.9, Color("2f4a52"))
	f.linje(skjerm(p, 2.2), skjerm(p + Vector2(1.3, 0), 1.9), 0.4, Color("2f4a52"))


## En sporvogn som står ved enden av linjen.
func _trikk(p: Vector2, r: Vector2) -> void:
	var tvers := r.orthogonal()
	var hjorner := PackedVector2Array([p - r * 2.8 - tvers * 0.75, p + r * 2.8 - tvers * 0.75, p + r * 2.8 + tvers * 0.75, p - r * 2.8 + tvers * 0.75])
	_hus({"hjorner": hjorner, "midt": p, "hoyde": 1.9, "mone": 0.25, "vegg": Color("2f5a4a"), "tak": Color("efe3bd"), "pipe": false, "vinduer": false})
	var side := tvers * (0.8 if tvers.y > 0.0 else -0.8)
	for i in 4:
		var a := p + side + r * (-2.2 + i * 1.25)
		f.firkant(skjerm(a, 0.9), skjerm(a + r * 0.8, 0.9), skjerm(a + r * 0.8, 1.65), skjerm(a, 1.65), Color("f3dc8e"))
	for hjul in [-1.8, 1.8]:
		f.sirkel(skjerm(p + side + r * hjul, 0.1), 0.45, BLEKK)


func _flagg(p: Vector2, fot: float) -> void:
	f.linje(skjerm(p, fot), skjerm(p, fot + 5.0), 0.25, BLEKK)
	f.firkant(skjerm(p, fot + 5.0), skjerm(p + Vector2(3.2, 0), fot + 4.6), skjerm(p + Vector2(3.2, 0), fot + 3.0), skjerm(p, fot + 3.3), Color("a8332a"))


func _soyler(a: Vector2, b: Vector2, h: float) -> void:
	for i in 7:
		var p := a.lerp(b, i / 6.0)
		f.linje(skjerm(p), skjerm(p, h), 0.55, Color("f4ecd2"))
	f.trekant(skjerm(a, h), skjerm(b, h), skjerm(a.lerp(b, 0.5), h + 1.7), Color("efe4c4"))


func _spir(p: Vector2, b: float, fra: float, til: float, farge: Color) -> void:
	var v := skjerm(p + Vector2(-b / 2.0, 0), fra)
	var front := skjerm(p + Vector2(0, b / 2.0), fra)
	var h := skjerm(p + Vector2(b / 2.0, 0), fra)
	var spiss := skjerm(p, til)
	f.trekant(v, front, spiss, farge.lightened(0.12))
	f.trekant(front, h, spiss, farge.darkened(0.15))
	f.linje(spiss, skjerm(p, til + 1.6), 0.25, Color("c9a24a"))


# Landemerker, satt sammen av de samme klossene som husene.

func landemerke_ting() -> Array:
	var ut: Array = []
	for m in modell.data["landemerker"]:
		var p := Bymodell.punkt(m["pos"])
		match m["id"]:
			"slottet":
				ut.append_array(_kloss(p + Vector2(0, -1), Vector2(15, 4.4), -8, 6.2, 1.5, "efe0b2", "56606a"))
				ut.append_array(_kloss(p + Vector2(-6.8, 2.4), Vector2(3.8, 7), -8, 5.6, 1.3, "efe0b2", "56606a"))
				ut.append_array(_kloss(p + Vector2(7.0, 0.5), Vector2(3.8, 7), -8, 5.6, 1.3, "efe0b2", "56606a"))
				ut.append(_ny_ting(p.y + 2.45, func(): _soyler(p + Vector2(-3.6, 2.2), p + Vector2(3.4, 1.2), 5.0)))
				ut.append(_ny_ting(p.y + 2.65, func(): _flagg(p + Vector2(0, 2.6), 7.6)))
			"universitetet":
				ut.append_array(_kloss(p + Vector2(0, -2.5), Vector2(9, 3.4), -10, 5.0, 2.0, "e8dab6", "50555c"))
				ut.append_array(_kloss(p + Vector2(-6, 1.6), Vector2(3.4, 6), -10, 4.2, 1.4, "e8dab6", "50555c"))
				ut.append_array(_kloss(p + Vector2(6, -0.4), Vector2(3.4, 6), -10, 4.2, 1.4, "e8dab6", "50555c"))
				ut.append(_ny_ting(p.y - 0.15, func(): _soyler(p + Vector2(-2.4, -0.4), p + Vector2(2.4, -1.2), 4.0)))
			"stortinget":
				ut.append_array(_kloss(p + Vector2(0, -1), Vector2(11, 4.4), -6, 5.6, 1.5, "e0a84e", "5c5a58"))
				for k in [[-2.4, 1.8], [0.0, 2.9], [2.4, 1.5]]:
					ut.append_array(_kloss(p + Vector2(k[0], k[1]), Vector2(2.8, 3.2), -6 + k[0] * 9, 6.4, 1.2, "eab65c", "6a625a"))
				ut.append(_ny_ting(p.y + 3.25, func(): _flagg(p + Vector2(0, 3.2), 7.4)))
			"akershus":
				ut.append_array(_kloss(p + Vector2(-1, -6), Vector2(14, 4.2), 28, 5.6, 3.0, "93867a", "4c6468"))
				ut.append_array(_kloss(p + Vector2(-7, 1), Vector2(4.6, 4.6), 28, 9.5, 0.4, "a39584", "4c6468"))
				ut.append(_ny_ting(p.y + 1.15, func(): _spir(p + Vector2(-7, 1.1), 4.6, 9.8, 17.0, Color("5b8478"))))
				ut.append_array(_kloss(p + Vector2(6, -1), Vector2(4.4, 4.4), 28, 7.6, 0.4, "9c8e7e", "4c6468"))
				ut.append(_ny_ting(p.y - 0.85, func(): _spir(p + Vector2(6, -0.9), 4.4, 7.9, 12.5, Color("5b8478"))))
				ut.append_array(_kloss(p + Vector2(3, 6), Vector2(12, 3.2), -14, 4.0, 2.0, "877a6e", "6b4034"))
				ut.append_array(_kloss(p + Vector2(-5, 8), Vector2(9, 1.4), 20, 2.4, 0.1, "7a6e62", "7a6e62"))
			"ostbanen":
				ut.append_array(_kloss(p + Vector2(0.5, -3.8), Vector2(15, 4.0), 3, 4.4, 2.6, "d3ac78", "454a52"))
				ut.append_array(_kloss(p + Vector2(-7, -0.4), Vector2(3.8, 9), 3, 5.8, 1.8, "dcb988", "454a52"))
			"vestbanen":
				ut.append_array(_kloss(p, Vector2(10, 4), 12, 4.4, 2.2, "d3ac78", "454a52"))
				ut.append_array(_kloss(p + Vector2(0, 1), Vector2(3, 4.4), 12, 6.0, 1.4, "dcb988", "454a52"))
			"gronland_kirke":
				ut.append_array(_kirke(p, "a8523a", "4f5a60"))
			"sofienberg_kirke":
				ut.append_array(_kirke(p, "b1603f", "454a52"))
			"var_frelsers":
				ut.append_array(_kirke(p, "9e4c37", "5b8478"))
	return ut


func _kirke(p: Vector2, vegg: String, tak: String) -> Array:
	var ut := _kloss(p + Vector2(1.6, -0.6), Vector2(8, 4), -14, 4.8, 3.2, vegg, tak)
	ut.append_array(_kloss(p + Vector2(-3.4, 0.8), Vector2(3.2, 3.2), -14, 9.0, 0.3, vegg, tak))
	ut.append(_ny_ting(p.y + 0.95, func(): _spir(p + Vector2(-3.4, 0.9), 3.2, 9.2, 16.0, Color(tak))))
	return ut


func _kloss(midt: Vector2, mal: Vector2, grader: float, hoyde: float, mone: float, vegg: String, tak: String) -> Array:
	var v := deg_to_rad(grader)
	var hjorner := PackedVector2Array()
	for h in [Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(0.5, 0.5), Vector2(-0.5, 0.5)]:
		hjorner.append(midt + (h * mal).rotated(v))
	var kloss := {"hjorner": hjorner, "midt": midt, "hoyde": hoyde, "mone": mone, "vegg": Color(vegg), "tak": Color(tak), "pipe": false}
	return [_ny_ting(midt.y, func(): _hus(kloss))]
