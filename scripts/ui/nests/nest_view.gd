# Gniazda na posadzce Piwnicy (27.12.2026): żelazna obręcz `nest_pad` w każdym punkcie `floor.cells[i].base_x/base_y`,
# w warstwie pod Maszynami. Wolne widać dyskretnie (w walce ledwo), zajęte zasłania stojąca Maszyna. Przy stawianiu
# (place_mode.gd) wolne żarzą się (`nest_pad_lit`), wskazane ma obrys pędzlem (`nest_pad_ring`), a gniazda w zasięgu
# pułapki wspierającej – słabszy obrys. „Ogranicz ruch”: żar stoi. Tylko rysuje.
extends Control

const PAD := &"nest_pad"
const LIT := &"nest_pad_lit"
const RING := &"nest_pad_ring"
const SINK := 8.0  # podstawa Maszyny to przód bryły – środek obręczy leży o tyle wyżej
const REST_A := 0.72
const FIGHT_A := 0.34
const TAKEN_A := 0.9
const LIT_A := Vector2(0.75, 1.0)  # oddech żaru
const LIT_S := 1.7
const NEAR_A := 0.5
const FADE := 7.0  # 1/s

## Stan stawiania od place_mode: {on, over, near, from}; pusty – zwykła posadzka.
var mode: Dictionary = {}
var cells: Array = []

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
		var free := int(cells[i]["machine"]) < 0
		var p: Dictionary = _pads[i]
		var rest := FIGHT_A if fight else REST_A
		_ease(p["pad"], (1.0 if on else rest) if free else TAKEN_A, k)
		var wave := 0.5 if Settings.reduce_motion else 0.5 + 0.5 * sin(_t / LIT_S * TAU + i * 0.5)
		_ease(p["lit"], lerpf(LIT_A.x, LIT_A.y, wave) if on and (free or i == int(mode["from"])) else 0.0, k)
		var ring := p["ring"] as TextureRect
		var over := on and i == int(mode["over"])
		if over:
			ring.self_modulate = Color(Pal.BONE if free else Pal.ALARM, 1.0)
		else:
			_ease(ring, NEAR_A if on and (mode["near"] as Array).has(i) else 0.0, k)


## Punkt gniazda `i` w układzie posadzki.
func base(i: int) -> Vector2:
	return Vector2(float(cells[i]["base_x"]), float(cells[i]["base_y"]))


func is_free(i: int) -> bool:
	return int(cells[i]["machine"]) < 0


static func _ease(c: CanvasItem, to: float, k: float) -> void:
	c.self_modulate.a = lerpf(c.self_modulate.a, to, k)


func _build() -> void:
	UiBits.clear(self)
	_pads.clear()
	for i in cells.size():
		var at := base(i) - Vector2(0, SINK)
		var p := {"pad": _art(PAD, at), "lit": _art(LIT, at), "ring": _art(RING, at)}
		(p["lit"] as TextureRect).self_modulate = Color(Pal.GOLD, 0.0)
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
