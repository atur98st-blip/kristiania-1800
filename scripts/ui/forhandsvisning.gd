class_name Forhandsvisning
extends RefCounted
## Tegner ett kvartal av en byggtype med de samme klossene som kartet, til
## bildet på byggeknappene. Bildet tegnes én gang i en egen SubViewport.


static func lag(forelder: Node, type: String, storrelse := Vector2i(240, 150)) -> Texture2D:
	var tegner := Bytegner.new()
	var fro := 1887 + absi(type.hash()) % 5000
	var tomt := {"midt": Vector2.ZERO, "vinkel": -0.42, "fro": fro, "type": type, "bygg": type}
	var samlet := Flate.new()
	tegner.tomtegrunn(samlet, tomt, Kvartal.lag(type, fro)["grunn"], 0.5)
	var ting := tegner.tomt_ting(tomt, type, [])
	ting.sort_custom(func(a, b): return a["dybde"] < b["dybde"])
	for t in ting:
		samlet.legg_til(t["flate"])
	var ramme := Rect2(samlet.punkter[0], Vector2.ZERO)
	for p in samlet.punkter:
		ramme = ramme.expand(p)
	var bilde := MeshInstance2D.new()
	bilde.mesh = samlet.nett()
	var skala := minf((storrelse.x - 14.0) / ramme.size.x, (storrelse.y - 12.0) / ramme.size.y)
	bilde.scale = Vector2(skala, skala)
	bilde.position = Vector2(storrelse) / 2.0 - ramme.get_center() * skala
	var flate := SubViewport.new()
	flate.size = storrelse
	flate.transparent_bg = true
	flate.disable_3d = true
	flate.add_child(bilde)
	forelder.add_child(flate)
	flate.render_target_update_mode = SubViewport.UPDATE_ONCE
	return flate.get_texture()
