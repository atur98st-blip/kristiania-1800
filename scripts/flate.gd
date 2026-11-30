class_name Flate
extends RefCounted
## Samler fargede trekanter og lager ett nett som skjermkortet tegner i én
## operasjon. Kartet kan da flyttes og zoomes uten å tegnes på nytt.
## UV.x = 1 merker detaljer (vinduer) som tones bort når kartet er langt unna.

var punkter := PackedVector2Array()
var farger := PackedColorArray()
var merker := PackedVector2Array()


func trekant(a: Vector2, b: Vector2, c: Vector2, farge: Color, merke := 0.0) -> void:
	punkter.append(a)
	punkter.append(b)
	punkter.append(c)
	farger.append(farge)
	farger.append(farge)
	farger.append(farge)
	var m := Vector2(merke, 0.0)
	merker.append(m)
	merker.append(m)
	merker.append(m)


func firkant(a: Vector2, b: Vector2, c: Vector2, d: Vector2, farge: Color, merke := 0.0) -> void:
	trekant(a, b, c, farge, merke)
	trekant(a, c, d, farge, merke)


## En konveks mangekant.
func vifte(p: PackedVector2Array, farge: Color) -> void:
	for i in range(1, p.size() - 1):
		trekant(p[0], p[i], p[i + 1], farge)


## En vilkårlig mangekant uten hull.
func mangekant(p: PackedVector2Array, farge: Color) -> void:
	var deler := Geometry2D.triangulate_polygon(p)
	for i in range(0, deler.size(), 3):
		trekant(p[deler[i]], p[deler[i + 1]], p[deler[i + 2]], farge)


func linje(a: Vector2, b: Vector2, bredde: float, farge: Color) -> void:
	var n := (b - a).orthogonal().normalized() * bredde * 0.5
	firkant(a + n, b + n, b - n, a - n, farge)


## En brutt linje med runde skjøter.
func strek(p: PackedVector2Array, bredde: float, farge: Color) -> void:
	for i in p.size() - 1:
		linje(p[i], p[i + 1], bredde, farge)
	for i in range(1, p.size() - 1):
		sirkel(p[i], bredde * 0.5, farge, 8)


func stiplet(a: Vector2, b: Vector2, bredde: float, farge: Color, lengde: float) -> void:
	var total := a.distance_to(b)
	var retning := (b - a) / maxf(total, 0.001)
	var d := 0.0
	while d < total:
		linje(a + retning * d, a + retning * minf(total, d + lengde), bredde, farge)
		d += lengde * 2.0


func sirkel(midt: Vector2, r: float, farge: Color, deler := 9) -> void:
	var forrige := midt + Vector2(r, 0.0)
	for i in range(1, deler + 1):
		var neste := midt + Vector2.from_angle(TAU * i / deler) * r
		trekant(midt, forrige, neste, farge)
		forrige = neste


func legg_til(annen: Flate) -> void:
	punkter.append_array(annen.punkter)
	farger.append_array(annen.farger)
	merker.append_array(annen.merker)


func nett() -> ArrayMesh:
	if punkter.is_empty():
		return null
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = punkter
	data[Mesh.ARRAY_COLOR] = farger
	data[Mesh.ARRAY_TEX_UV] = merker
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
	return m
