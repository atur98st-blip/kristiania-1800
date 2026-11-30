class_name Kartvisning
extends Control
## Kameraet over kartet. Zoom og flytting endrer bare hvor det ferdige kartet
## ligger på skjermen, så bildet følger musa uten opphold.

signal strok_valgt(strok: Dictionary)
signal tomt_valgt(tomt: Dictionary)
signal sak_valgt(id: String)
signal avbrutt

const KLEM := Bytegner.KLEM
const MAKS_SKALA := 16.0
const MYKHET := 14.0

var modell: Bymodell
var bykart := Bykart.new()
var levende := Levende.new()
var hendelsesmarkorer := Hendelsesmarkorer.new()
var skala := 2.0
var midt := Vector2(390, 230)
## Plass til høyre som holdes fri når et strøk vises, til lappen med opplysninger.
var hoyre_marg := 0.0

var _maal_skala := 2.0
var _maal_midt := Vector2(390, 230)
## Punktet under musepekeren holdes i ro mens det zoomes.
var _anker: Dictionary = {}
var _fart := Vector2.ZERO
var _trykk := Vector2.INF
var _drar := false
var _plassert := false


func start(bymodell: Bymodell) -> void:
	modell = bymodell
	clip_contents = true
	bykart.sett_opp(modell)
	add_child(bykart)
	levende.kart = self
	levende.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	levende.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(levende)
	hendelsesmarkorer.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(hendelsesmarkorer)
	hendelsesmarkorer.sak_valgt.connect(sak_valgt.emit)
	resized.connect(func():
		_plassert = false
		vis_hele())


## Fra kartkoordinat og høyde til piksler.
func skjerm(p: Vector2, h := 0.0) -> Vector2:
	return Vector2(p.x * skala, (p.y * KLEM - h) * skala) + _flytt()


func til_kart(pos: Vector2) -> Vector2:
	var q := (pos - _flytt()) / skala
	return Vector2(q.x, q.y / KLEM)


func flate(punkter: PackedVector2Array, h := 0.0) -> PackedVector2Array:
	var ut := PackedVector2Array()
	for p in punkter:
		ut.append(skjerm(p, h))
	return ut


func synlig(p: Vector2, rom := 0.0) -> bool:
	return Rect2(Vector2.ZERO, size).grow(rom).has_point(skjerm(p))


func _flytt() -> Vector2:
	return size / 2.0 - Vector2(midt.x, midt.y * KLEM) * skala


func vis_hele() -> void:
	var u: Array = modell.data["utsnitt"]
	hoyre_marg = 0.0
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
	_anker = {}
	_fart = Vector2.ZERO
	var bredde := maxf(200.0, size.x - hoyre_marg)
	_maal_skala = minf(MAKS_SKALA, minf(bredde / utsnitt.size.x, size.y / (utsnitt.size.y * KLEM)))
	_maal_midt = utsnitt.get_center() + Vector2(hoyre_marg / 2.0 / _maal_skala, 0.0)
	if not _plassert:
		_plassert = true
		hopp_til_maal()


## Flytter kameraet dit det skal uten å gli.
func hopp_til_maal() -> void:
	skala = _maal_skala
	midt = _maal_midt
	_anker = {}
	_oppdater_kamera()


func _minste_skala() -> float:
	var u: Array = modell.data["utsnitt"]
	return minf(size.x / u[2], size.y / (u[3] * KLEM)) * 0.9


func _klem_midt(p: Vector2) -> Vector2:
	return p.clamp(Vector2(160, 40), Vector2(630, 430))


func zoom(faktor: float, om: Vector2) -> void:
	_fart = Vector2.ZERO
	_anker = {"skjerm": om, "kart": til_kart(om)}
	_maal_skala = clampf(_maal_skala * faktor, _minste_skala(), MAKS_SKALA)


func _dra(avstand: Vector2) -> void:
	midt = _klem_midt(midt - Vector2(avstand.x, avstand.y / KLEM) / skala)
	_maal_midt = midt
	_maal_skala = skala
	_anker = {}


func _process(delta: float) -> void:
	if not _plassert:
		return
	var t := 1.0 - exp(-delta * MYKHET)
	if not _anker.is_empty():
		skala = exp(lerpf(log(skala), log(_maal_skala), t))
		var avvik: Vector2 = (_anker["skjerm"] - size / 2.0) / skala
		midt = _klem_midt(_anker["kart"] - Vector2(avvik.x, avvik.y / KLEM))
		_maal_midt = midt
		if absf(skala / _maal_skala - 1.0) < 0.002:
			_anker = {}
	elif not _drar:
		if _fart.length() > 8.0:
			# Kartet glir litt videre etter at musa er sluppet.
			_dra(_fart * delta)
			_fart *= exp(-delta * 6.0)
		else:
			skala = exp(lerpf(log(skala), log(_maal_skala), t))
			midt = midt.lerp(_maal_midt, t)
	_oppdater_kamera()


func _oppdater_kamera() -> void:
	bykart.transform = Transform2D(Vector2(skala, 0), Vector2(0, skala), _flytt())
	bykart.sett_detaljer(smoothstep(2.9, 4.2, skala))
	hendelsesmarkorer.plasser(self, levende.byggtype == "")


func sett_hendelser(saker: Array[Dictionary]) -> void:
	hendelsesmarkorer.sett_saker(saker)
	hendelsesmarkorer.plasser(self, levende.byggtype == "")


func _get_tooltip(pos: Vector2) -> String:
	var saker := hendelsesmarkorer.ved(pos)
	if saker.size() == 1:
		return saker[0]["tittel"]
	return "%d saker til behandling" % saker.size() if not saker.is_empty() else ""


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton:
		var hjul: float = e.factor if e.factor > 0.0 else 1.0
		if e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_UP:
			zoom(pow(1.2, hjul), e.position)
		elif e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			zoom(pow(1.2, -hjul), e.position)
		elif e.pressed and e.button_index == MOUSE_BUTTON_RIGHT:
			avbrutt.emit()
		elif e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed:
				_trykk = e.position
				_fart = Vector2.ZERO
				if e.double_click and levende.byggtype == "" and hendelsesmarkorer.ved(e.position).is_empty():
					var s := modell.strok_ved(til_kart(e.position))
					if not s.is_empty():
						_trykk = Vector2.INF
						vis_strok(s)
			else:
				if not _drar and _trykk != Vector2.INF:
					_klikk(e.position)
				_drar = false
				_trykk = Vector2.INF
	elif e is InputEventPanGesture:
		_dra(-e.delta * 18.0)
	elif e is InputEventMagnifyGesture:
		zoom(e.factor, e.position)
	elif e is InputEventMouseMotion:
		if _trykk != Vector2.INF and (_drar or e.position.distance_to(_trykk) > 6.0):
			_drar = true
			_dra(e.relative)
			_fart = e.velocity if e.velocity.length() < 4000.0 else Vector2.ZERO
			mouse_default_cursor_shape = CURSOR_DRAG
		else:
			_pek(e.position)


func _pek(pos: Vector2) -> void:
	var kartpunkt := til_kart(pos)
	if levende.byggtype != "":
		levende.over_tomt = _tomt_blant(levende.ledige, kartpunkt)
		levende.over = {}
		mouse_default_cursor_shape = CURSOR_ARROW if levende.over_tomt.is_empty() else CURSOR_POINTING_HAND
	else:
		levende.over = modell.strok_ved(kartpunkt)
		mouse_default_cursor_shape = CURSOR_ARROW if levende.over.is_empty() \
				and hendelsesmarkorer.ved(pos).is_empty() else CURSOR_POINTING_HAND


func _tomt_blant(tomter: Array, p: Vector2) -> Dictionary:
	for tomt in tomter:
		if Geometry2D.is_point_in_polygon(p, Bymodell.firkant(tomt["midt"], tomt["vinkel"], Bymodell.RUTE * 0.5)):
			return tomt
	return {}


func _klikk(pos: Vector2) -> void:
	var kartpunkt := til_kart(pos)
	if levende.byggtype != "":
		var tomt := _tomt_blant(levende.ledige, kartpunkt)
		if not tomt.is_empty():
			tomt_valgt.emit(tomt)
	else:
		var saker := hendelsesmarkorer.ved(pos)
		if not saker.is_empty():
			hendelsesmarkorer.aapne(saker, pos)
			return
		strok_valgt.emit(modell.strok_ved(kartpunkt))
