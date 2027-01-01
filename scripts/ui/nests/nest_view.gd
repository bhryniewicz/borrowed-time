# Gniazda na posadzce Piwnicy (27.12.2026): żelazna obręcz `nest_pad` w każdym punkcie `floor.cells[i].base_x/base_y`,
# w warstwie pod Maszynami. Wolne widać dyskretnie (w walce ledwo), zajęte zasłania stojąca Maszyna. Przy stawianiu
# (place_mode.gd) wolne mają pulsującą białą poświatę (nest_glow.gd, `nest_pad_lit`), wskazane świeci mocniej i ma obrys
# pędzlem (`nest_pad_ring`), a gniazda w zasięgu pułapki wspierającej – słabszy obrys. „Ogranicz ruch”: światło stoi.
# 01.01.2027: puste gniazdo da się kliknąć (`nest_pressed`); `hot` – pod kursorem, `picked` – wybrane, czeka na Maszynę
# z panelu. O tym, czy wolno, decyduje _hub.gd. Tylko rysuje i zgłasza mysz.
extends Control

signal nest_pressed(i: int)
signal nest_pointed(i: int, on: bool)

const GLOW := preload("res://scripts/ui/nests/nest_glow.gd")
const PAD := &"nest_pad"
const LIT := &"nest_pad_lit"
const RING := &"nest_pad_ring"
const SINK := 8.0  # podstawa Maszyny to przód bryły – środek obręczy leży o tyle wyżej
const REST_A := 0.72
const FIGHT_A := 0.34
const TAKEN_A := 0.9
const LIT_A := Vector2(0.45, 0.8)  # oddech żaru
const LIT_S := 1.7
const NEAR_A := 0.5
const FADE := 7.0  # 1/s
const HOT_A := 0.5  # poświata pustego gniazda pod kursorem, poza stawianiem
const HIT := Rect2(-70, -48, 140, 78)  # pole kliknięcia względem punktu gniazda

## Stan stawiania od place_mode: {on, over, near, from}; pusty – zwykła posadzka.
var mode: Dictionary = {}
var cells: Array = []
var hot := -1
var picked := -1

var _pads: Array[Dictionary] = []
var _points: Array = []
var _t := 0.0


func _init() -> void:
	name = "Nests"
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Co klatkę: `floor.cells` ze snapshotu; bez gniazd (dawna siatka) nic nie rysuje.
func sync(list: Array, fight: bool, delta: float) -> void:
	cells = list if not list.is_empty() and (list[0] as Dictionary).has("nest") else []
	var points := cells.map(func(c: Dictionary) -> Vector2: return Vector2(c["base_x"], c["base_y"]))
	if points != _points:  # nowe piętro ma inny układ gniazd
		_points = points
		_build()
	_t += delta
	var k := 1.0 if Settings.reduce_motion else minf(1.0, delta * FADE)
	var on := not mode.is_empty()
	for i in cells.size():
		var free := is_free(i)
		var p: Dictionary = _pads[i]
		var rest := FIGHT_A if fight else REST_A
		(p["hit"] as Control).visible = free and not on
		_ease(p["pad"], (1.0 if on or i == hot or i == picked else rest) if not is_taken(i) else TAKEN_A, k)
		var wave := 0.5 if Settings.reduce_motion else 0.5 + 0.5 * sin(_t / LIT_S * TAU + i * 0.5)
		_ease(p["lit"], lerpf(LIT_A.x, LIT_A.y, wave) if on and (free or i == int(mode["from"])) else 0.0, k)
		var ring := p["ring"] as TextureRect
		var over := on and i == int(mode["over"])
		var lit := on and (free or i == int(mode["from"])) or i == picked
		(p["glow"] as GLOW).ease_to(1.0 if lit else (HOT_A if i == hot and free else 0.0), over or i == picked, k, delta,
			i * 0.5)
		if over or i == picked:
			ring.self_modulate = Color(Pal.BONE if free else Pal.ALARM, 1.0)
		else:
			_ease(ring, NEAR_A if on and (mode["near"] as Array).has(i) else 0.0, k)


## Punkt gniazda `i` w układzie posadzki.
func base(i: int) -> Vector2:
	return Vector2(float(cells[i]["base_x"]), float(cells[i]["base_y"]))


## Można tu postawić: puste i niezablokowane przez bossa.
func is_free(i: int) -> bool:
	return not is_taken(i) and not bool(cells[i].get("blocked", false))


func is_taken(i: int) -> bool:
	return int(cells[i]["machine"]) >= 0


static func _ease(c: CanvasItem, to: float, k: float) -> void:
	c.self_modulate.a = lerpf(c.self_modulate.a, to, k)


func _build() -> void:
	UiBits.clear(self)
	_pads.clear()
	hot = -1
	picked = -1
	for i in cells.size():
		var at := base(i) - Vector2(0, SINK)
		var p := {"pad": _art(PAD, at), "glow": GLOW.new(), "lit": _art(LIT, at), "ring": _art(RING, at),
			"hit": _hit(i)}
		(p["glow"] as GLOW).put(at)
		add_child(p["glow"])
		move_child(p["glow"], (p["lit"] as Control).get_index())
		(p["lit"] as TextureRect).self_modulate = Color(Pal.BONE, 0.0)
		(p["ring"] as TextureRect).self_modulate = Color(Pal.BONE, 0.0)
		(p["pad"] as TextureRect).self_modulate.a = 0.0
		var add := CanvasItemMaterial.new()
		add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		(p["lit"] as TextureRect).material = add
		_pads.append(p)


func _art(id: StringName, at: Vector2) -> TextureRect:
	var r := UiAssets.sprite(id)
	r.position = (at - r.size * 0.5).round()
	add_child(r)
	return r


## Pole kliknięcia leży pod Maszynami i stworami; klik idzie dalej do Piwnicy (odznacza Maszynę).
func _hit(i: int) -> Control:
	var h := Control.new()
	h.name = "Hit%d" % i
	h.mouse_filter = Control.MOUSE_FILTER_PASS
	h.position = (base(i) + HIT.position).round()
	h.size = HIT.size
	h.mouse_entered.connect(func() -> void: nest_pointed.emit(i, true))
	h.mouse_exited.connect(func() -> void: nest_pointed.emit(i, false))
	h.gui_input.connect(func(e: InputEvent) -> void:
		var b := e as InputEventMouseButton
		if b != null and b.pressed and b.button_index == MOUSE_BUTTON_LEFT:
			nest_pressed.emit(i))
	add_child(h)
	return h


## Kursor nad pustym gniazdem: rączka tylko, gdy wolno tu teraz kupić.
func set_hot(i: int, ok: bool) -> void:
	hot = i if ok else -1
	if i >= 0 and i < _pads.size():
		(_pads[i]["hit"] as Control).mouse_default_cursor_shape = \
			Control.CURSOR_POINTING_HAND if ok else Control.CURSOR_ARROW


## Obręcze jako obrazy (wycinek sali na ekranie kupna).
func pads() -> Array:
	return _pads.map(func(p: Dictionary) -> Dictionary:
		var r := p["pad"] as TextureRect
		return {"tex": r.texture, "rect": Rect2(r.position, r.size), "filter": r.texture_filter})
