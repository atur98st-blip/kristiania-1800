class_name Kvartal
extends RefCounted
## Oppskriftene på kvartalene. Et kvartal er en liste med hus og småting plassert
## innenfor en tomt. Koordinatene går fra -0.5 til 0.5 i tomtas egne akser.

const VEGG := {
	"mur": ["d7c3a0", "c9a87c", "b9745a", "cdb89a"],
	"leiegard": ["a8523a", "b4664a", "9a4a36", "b98a62", "c0a27c"],
	"trehus": ["d9c7a1", "9e7a55", "b9574a", "c9b27a", "8f9a86"],
	"villa": ["e8dcc0", "d9c08f", "c8cdb8", "e2cfae"],
	"fabrikk": ["8e4331", "7d3c2e"],
	"slum": ["6f5a45", "807060", "5f5348", "8a6a4c"],
	"arbeiderbolig": ["d6a95a", "c9964e", "e0b868"],
	"hageby": ["efe6cc", "b9584a", "d8c58e", "9fb0a2"],
}
const TAK := {
	"mur": ["5c5a58", "6a4b3c", "4f5258"],
	"leiegard": ["4a4644", "55504c", "6b3d30"],
	"trehus": ["7a3f2c", "5a4a3c", "8a5336"],
	"villa": ["4d5560", "7c4434"],
	"fabrikk": ["3f3a38"],
	"slum": ["38302b", "55402f", "423f3a"],
	"arbeiderbolig": ["4c5158", "5a4f48"],
	"hageby": ["8c4634", "7a3c30", "5a5e64"],
}


## Returnerer {"grunn": farge, "hus": [...], "pynt": [...]}.
static func lag(type: String, fro: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = fro
	var hus: Array = []
	var pynt: Array = []
	var grunn := Color("b7a789")
	match type:
		"mur":
			# Sammenhengende bygårder rundt et lite gårdsrom.
			var h := rng.randf_range(4.2, 5.6)
			hus.append(_hus(rng, type, Rect2(-0.42, -0.42, 0.84, 0.25), h, 1.0))
			hus.append(_hus(rng, type, Rect2(-0.42, -0.17, 0.25, 0.36), h * rng.randf_range(0.85, 1.05), 1.0))
			hus.append(_hus(rng, type, Rect2(0.17, -0.17, 0.25, 0.36), h * rng.randf_range(0.85, 1.05), 1.0))
			hus.append(_hus(rng, type, Rect2(-0.42, 0.19, 0.84, 0.23), h * rng.randf_range(0.8, 1.0), 1.0))
		"leiegard":
			var h := rng.randf_range(4.6, 5.8)
			hus.append(_hus(rng, type, Rect2(-0.42, -0.40, 0.84, 0.27), h, 0.9))
			hus.append(_hus(rng, type, Rect2(-0.42, 0.14, 0.84, 0.27), h * rng.randf_range(0.85, 1.0), 0.9))
			if rng.randf() < 0.6:
				var uthus := _hus(rng, "trehus", Rect2(rng.randf_range(-0.3, 0.05), -0.08, 0.22, 0.14), 1.6, 0.8)
				hus.append(uthus)
		"trehus":
			grunn = Color("bda883")
			for rad in 2:
				for kol in 3:
					if rng.randf() < 0.12:
						continue
					var r := Rect2(-0.43 + kol * 0.30 + rng.randf_range(-0.02, 0.02),
							-0.38 + rad * 0.46 + rng.randf_range(-0.04, 0.04),
							rng.randf_range(0.21, 0.26), rng.randf_range(0.2, 0.28))
					hus.append(_hus(rng, type, r, rng.randf_range(1.9, 2.9), 1.6))
		"villa":
			grunn = Color("aeb583")
			var r := Rect2(rng.randf_range(-0.28, -0.1), rng.randf_range(-0.25, -0.1), 0.42, 0.36)
			hus.append(_hus(rng, type, r, rng.randf_range(2.8, 3.6), 1.8))
			for i in rng.randi_range(2, 4):
				pynt.append({"hva": "tre", "pos": _kant(rng), "r": rng.randf_range(0.07, 0.11)})
		"fabrikk":
			grunn = Color("97876f")
			hus.append(_hus(rng, type, Rect2(-0.42, -0.20, 0.66, 0.40), 3.8, 0.7))
			hus.append(_hus(rng, type, Rect2(-0.30, 0.24, 0.40, 0.18), 2.4, 0.6))
			pynt.append({"hva": "pipe", "pos": Vector2(0.34, rng.randf_range(-0.15, 0.2)), "h": rng.randf_range(11.0, 14.0)})
		"arbeiderbolig":
			# Lyse, lave gårder rundt et grønt tun.
			grunn = Color("a9ac7c")
			hus.append(_hus(rng, type, Rect2(-0.43, -0.42, 0.86, 0.24), 4.2, 1.5))
			hus.append(_hus(rng, type, Rect2(-0.43, -0.12, 0.22, 0.52), 3.8, 1.3))
			hus.append(_hus(rng, type, Rect2(0.21, -0.12, 0.22, 0.52), 3.8, 1.3))
			pynt.append({"hva": "tre", "pos": Vector2(0.0, 0.14), "r": 0.1})
			pynt.append({"hva": "tre", "pos": Vector2(0.04, 0.34), "r": 0.08})
		"hageby":
			grunn = Color("9cb06e")
			for plass in [Vector2(-0.34, -0.34), Vector2(0.1, -0.32), Vector2(-0.14, 0.12), Vector2(0.18, 0.18)]:
				var r := Rect2(plass + Vector2(rng.randf_range(-0.03, 0.03), rng.randf_range(-0.03, 0.03)), Vector2(0.2, 0.2))
				hus.append(_hus(rng, type, r, rng.randf_range(2.0, 2.4), 1.7))
			for i in 4:
				pynt.append({"hva": "tre", "pos": _kant(rng), "r": rng.randf_range(0.07, 0.1)})
		"slum":
			# Skur og påbygg uten orden, gjørme og klesvask mellom dem.
			grunn = Color("75604a")
			for i in 14:
				var r := Rect2(-0.45 + (i % 4) * 0.23 + rng.randf_range(-0.04, 0.04),
						-0.45 + floorf(i / 4.0) * 0.23 + rng.randf_range(-0.04, 0.04),
						rng.randf_range(0.13, 0.22), rng.randf_range(0.12, 0.2))
				if rng.randf() < 0.12:
					continue
				var skur := _hus(rng, type, r, rng.randf_range(0.8, 1.9), rng.randf_range(0.15, 0.7))
				skur["vinduer"] = false
				skur["pipe"] = false
				hus.append(skur)
			for i in 2:
				pynt.append({"hva": "snor", "pos": Vector2(rng.randf_range(-0.2, 0.2), rng.randf_range(-0.05, 0.42))})
		"park":
			grunn = Color("8fa764")
			pynt.append({"hva": "sti", "pos": Vector2.ZERO})
			for plass in [Vector2(-0.28, -0.28), Vector2(0.27, -0.26), Vector2(-0.26, 0.27), Vector2(0.29, 0.28), Vector2(0.0, -0.31), Vector2(-0.32, 0.02)]:
				pynt.append({"hva": "tre", "pos": plass, "r": rng.randf_range(0.11, 0.15)})
		"byggetomt":
			grunn = Color("a98d66")
			pynt.append({"hva": "stillas", "pos": Vector2(-0.05, -0.05), "h": rng.randf_range(1.6, 3.6)})
			for i in 3:
				pynt.append({"hva": "stabel", "pos": _kant(rng)})
		_:
			grunn = Color("b9bd84") if rng.randf() < 0.6 else Color("c8bb80")
			if rng.randf() < 0.45:
				for i in rng.randi_range(1, 3):
					pynt.append({"hva": "tre", "pos": _kant(rng), "r": rng.randf_range(0.06, 0.1)})
			if rng.randf() < 0.07:
				hus.append(_hus(rng, "trehus", Rect2(-0.12, -0.1, 0.24, 0.2), 1.7, 1.4))
	return {"grunn": grunn, "hus": hus, "pynt": pynt}


static func _hus(rng: RandomNumberGenerator, type: String, rekt: Rect2, hoyde: float, mone: float) -> Dictionary:
	var vegger: Array = VEGG[type]
	var tak: Array = TAK[type]
	return {
		"rekt": rekt,
		"hoyde": hoyde,
		"mone": mone,
		"vegg": Color(vegger[rng.randi() % vegger.size()]),
		"tak": Color(tak[rng.randi() % tak.size()]),
		"pipe": rng.randf() < 0.18,
	}


static func _kant(rng: RandomNumberGenerator) -> Vector2:
	return Vector2(rng.randf_range(0.16, 0.38) * (1.0 if rng.randf() < 0.5 else -1.0),
			rng.randf_range(0.14, 0.38) * (1.0 if rng.randf() < 0.5 else -1.0))
