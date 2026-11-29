class_name Kartvisning
extends Control
## Kartet som spilleren ser: det ferdige kartbildet, byggeplassene og det
## levende laget. Tar seg av zoom, flytting og klikk.

signal strok_valgt(strok: Dictionary)
signal tomt_valgt(tomt: Dictionary)
signal slum_i_veien(tomt: Dictionary)
signal avbrutt

const MAKS_SKALA := 16.0

var modell: Bymodell
var kartlag := Kartlag.new()
var byggelag := Byggelag.new()
var levende := Levende.new()
var bilde := SubViewport.new()
var flate := TextureRect.new()
var tegnetid := 0.0

var _skala := 2.0
var _midt := Vector2(390, 230)
var _tegnet_skala := 2.0
var _tegnet_flytt := Vector2.ZERO
var _tegner := false
var _tegn_igjen := false
var _vent := 0.0
var _trykk := Vector2.INF
var _drar := false


func start(bymodell: Bymodell) -> void:
	modell = bymodell
	clip_contents = true
	bilde.disable_3d = true
	bilde.render_target_update_mode = SubViewport.UPDATE_ONCE
	kartlag.modell = modell
	bilde.add_child(kartlag)
	add_child(bilde)
	flate.texture = bilde.get_texture()
	flate.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	flate.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(flate)
	byggelag.modell = modell
	byggelag.kartlag = kartlag
	byggelag.ferdig.connect(func(_t): tegn_paa_nytt())
	add_child(byggelag)
	levende.lag = byggelag
	levende.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	levende.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(levende)
	resized.connect(vis_hele)


func vis_hele() -> void:
	var u: Array = modell.data["utsnitt"]
	_vis_utsnitt(Rect2(u[0], u[1], u[2], u[3]))


func vis_strok(s: Dictionary) -> void:
	var omriss: PackedVector2Array = s["omriss"]
	var utsnitt := Rect2(omriss[0], Vector2.ZERO)
	for p in omriss:
		utsnitt = utsnitt.expand(p)
	_vis_utsnitt(utsnitt.grow(8.0))


func _vis_utsnitt(utsnitt: Rect2) -> void:
	if size.x < 10:
		return
	_skala = minf(MAKS_SKALA, minf(size.x / utsnitt.size.x, size.y / (utsnitt.size.y * Kartlag.KLEM)))
	_midt = utsnitt.get_center()
	_oppdater_utsnitt()
	tegn_paa_nytt()


func _minste_skala() -> float:
	var u: Array = modell.data["utsnitt"]
	return minf(size.x / u[2], size.y / (u[3] * Kartlag.KLEM)) * 0.9


## Flytter lagene til dagens utsnitt. Kartbildet strekkes til det er tegnet på nytt.
func _oppdater_utsnitt() -> void:
	var flytt := size / 2.0 - Vector2(_midt.x, _midt.y * Kartlag.KLEM) * _skala
	byggelag.skala = _skala
	byggelag.flytt = flytt
	byggelag.flate_storrelse = size
	byggelag.queue_redraw()
	var forhold := _skala / _tegnet_skala
	flate.position = flytt - _tegnet_flytt * forhold
	flate.size = kartlag.flate_storrelse * forhold


func tegn_paa_nytt() -> void:
	if size.x < 10:
		return
	if _tegner:
		_tegn_igjen = true
		return
	_tegner = true
	var tetthet := maxf(0.25, get_viewport().get_final_transform().get_scale().x)
	bilde.size = Vector2i((size * tetthet).ceil())
	bilde.size_2d_override = Vector2i(size.ceil())
	bilde.size_2d_override_stretch = true
	kartlag.skala = byggelag.skala
	kartlag.flytt = byggelag.flytt
	kartlag.flate_storrelse = size
	var start_tid := Time.get_ticks_usec()
	kartlag.queue_redraw()
	bilde.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	tegnetid = (Time.get_ticks_usec() - start_tid) / 1000.0
	_tegnet_skala = kartlag.skala
	_tegnet_flytt = kartlag.flytt
	_tegner = false
	_oppdater_utsnitt()
	byggelag.rydd()
	levende.velg_piper()
	if _tegn_igjen:
		_tegn_igjen = false
		tegn_paa_nytt()


func zoom(faktor: float, om: Vector2) -> void:
	var kartpunkt := byggelag.til_kart(om)
	_skala = clampf(_skala * faktor, _minste_skala(), MAKS_SKALA)
	var avvik := (om - size / 2.0) / _skala
	_midt = kartpunkt - Vector2(avvik.x, avvik.y / Kartlag.KLEM)
	_midt = _midt.clamp(Vector2(160, 40), Vector2(630, 430))
	_oppdater_utsnitt()
	_vent = 0.25


func _process(delta: float) -> void:
	if _vent > 0.0 and not _drar:
		_vent -= delta
		if _vent <= 0.0:
			tegn_paa_nytt()


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton:
		if e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_UP:
			zoom(1.18, e.position)
		elif e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			zoom(1.0 / 1.18, e.position)
		elif e.pressed and e.button_index == MOUSE_BUTTON_RIGHT:
			avbrutt.emit()
		elif e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed:
				_trykk = e.position
				if e.double_click and levende.byggtype == "":
					var s := modell.strok_ved(byggelag.til_kart(e.position))
					if not s.is_empty():
						_trykk = Vector2.INF
						vis_strok(s)
			else:
				if _drar:
					_vent = 0.05
				elif _trykk != Vector2.INF:
					_klikk(e.position)
				_drar = false
				_trykk = Vector2.INF
	elif e is InputEventMouseMotion:
		if _trykk != Vector2.INF and (_drar or e.position.distance_to(_trykk) > 7.0):
			_drar = true
			_midt -= Vector2(e.relative.x, e.relative.y / Kartlag.KLEM) / _skala
			_midt = _midt.clamp(Vector2(160, 40), Vector2(630, 430))
			_oppdater_utsnitt()
			mouse_default_cursor_shape = CURSOR_DRAG
		else:
			_pek(e.position)


func _pek(pos: Vector2) -> void:
	var kartpunkt := byggelag.til_kart(pos)
	if levende.byggtype != "":
		levende.over_tomt = _ledig_tomt_ved(kartpunkt)
		levende.over = {}
		mouse_default_cursor_shape = CURSOR_ARROW if levende.over_tomt.is_empty() else CURSOR_POINTING_HAND
	else:
		levende.over = modell.strok_ved(kartpunkt)
		mouse_default_cursor_shape = CURSOR_ARROW if levende.over.is_empty() else CURSOR_POINTING_HAND


func _ledig_tomt_ved(p: Vector2) -> Dictionary:
	return _tomt_blant(levende.ledige, p)


func _tomt_blant(tomter: Array, p: Vector2) -> Dictionary:
	for tomt in tomter:
		if Geometry2D.is_point_in_polygon(p, Bymodell.firkant(tomt["midt"], tomt["vinkel"], Bymodell.RUTE * 0.5)):
			return tomt
	return {}


func _klikk(pos: Vector2) -> void:
	var kartpunkt := byggelag.til_kart(pos)
	if levende.byggtype != "":
		var tomt := _ledig_tomt_ved(kartpunkt)
		if not tomt.is_empty():
			tomt_valgt.emit(tomt)
		elif levende.byggtype != "rydd" and not levende.valgt.is_empty():
			var slum := _tomt_blant(modell.slumtomter(levende.valgt), kartpunkt)
			if not slum.is_empty():
				slum_i_veien.emit(slum)
	else:
		strok_valgt.emit(modell.strok_ved(kartpunkt))
