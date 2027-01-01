# TrapFx – efekty pułapek w Piwnicy (25.12.2026): piorun łańcuchowy, wiązka, rozbryzg soli, fala dzwonu, duszek
# dobitego, klatka na trzymanym stworze, tarcze na osłoniętych Maszynach i znaki „osłabiony” / „spowolniony”
# nad głowami.
# Uderzenia ze zdarzenia `trap_effect` (cele stoją jeszcze na pierścieniach, także ci, których ten cios zabije), stany
# stworów (`weakened`, `slowed`, `held`) i Maszyn (`shielded`, `immune`) ze snapshotu. Pliki, klatki, tempo i kotwice:
# wpisy `fx_trap_*` manifestu (art/v3/roj_traps_wire.py), wylot – `muzzle` Maszyny. Filtr z wpisu: każda warstwa ma
# bliźniaka z filtrem liniowym (matowe podmiany).
# Maszyna z własnym atakiem (`strike` w data/machine_attack_fx/) nie dostaje stąd uderzenia – rysuje je
# scripts/ui/machine_attacks/_hub.gd; stany i znaki zostają tutaj.
# Warstwy: ten węzeł nad ścianą i stworami, `_back` za stworami i Maszynami, `_ground` pod Maszynami.
# „Ogranicz ruch” – każdy efekt stoi na klatce `still`. Nic nie liczy.
class_name TrapFx
extends Control

const LOOK := preload("res://scripts/ui/machine_attacks/_look.gd")
const ID := "fx_trap_%s"
const BOLT_REACH := 232.0  # px klatki od startu do celu łuku
const BOLT_THIN := Vector2(0.6, 1.0)  # granice grubości łuku
const BOLT_STEP_S := 0.07  # następny skok łańcucha
const HIT_LAG_S := 0.05  # trafienie razem z pełnym błyskiem łuku
const BEAM_EXTRA_S := 0.12  # wiązka trzyma się do następnego uderzenia
const CHEST := 0.55  # wysokość trafienia (część wzrostu)
const MARK_GAP := 13.0  # nad paskiem życia stwora
const SHIELD_UP := 10.0  # tarcza nad środkiem Maszyny – pasek życia zostaje odkryty
const TILE := 256.0
const AREA := Vector2(1700, 1200)  # świat Piwnicy z zapasem


class Shot:
	var kind := &""
	var at := Vector2.ZERO
	var to := Vector2.ZERO  # tylko łuk
	var t := 0.0  # < 0 – jeszcze czeka
	var life := 0.0
	var ground := false


var floor_view: FloorView
var wall: WallView
var _shots: Array[Shot] = []
var _beams: Dictionary = {}  # id Maszyny → {victim, to, left}
var _back := Control.new()
var _ground := Control.new()
var _smooth: Array[Control] = []  # bliźniaki warstw: ten węzeł, _back, _ground
var _t := 0.0
var _on := false  # trwa fala albo horda
var _victims: Array = []
var _machines: Array = []


static func attach(world: Control, p_floor: FloorView, p_wall: WallView) -> TrapFx:
	var fx := TrapFx.new()
	fx.floor_view = p_floor
	fx.wall = p_wall
	world.add_child(fx)
	p_floor.add_child(fx._back)
	p_floor.move_child(fx._back, p_floor.figure_layer().get_index())
	p_floor.add_child(fx._ground)
	p_floor.move_child(fx._ground, p_floor.decal_layer().get_index() + 1)
	return fx


func _init() -> void:
	name = "TrapFx"
	for c: Control in [self, _back, _ground]:
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		c.size = AREA  # węzeł bez rozmiaru wypada z rysowania pod FieldClip
	_back.name = "TrapFxBack"
	_ground.name = "TrapFxGround"
	var paint: Array[Callable] = [_draw_over, _draw_back, _draw_ground]
	for i in paint.size():
		var layer: Control = [self, _back, _ground][i]
		var twin := Control.new()
		twin.mouse_filter = Control.MOUSE_FILTER_IGNORE
		twin.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		twin.size = AREA
		layer.add_child(twin)
		_smooth.append(twin)
		for c: Control in [layer, twin]:
			c.draw.connect(paint[i].bind(c))


func _ready() -> void:
	EventBus.trap_effect.connect(_on_effect)
	for s: Signal in [EventBus.life_started, EventBus.life_ended, EventBus.run_loaded]:
		s.connect(func(_p: Dictionary) -> void: clear())


func clear() -> void:
	_shots.clear()
	_beams.clear()
	sync({})


## Ile efektów właśnie leci (testy, sondy).
func count(kind: StringName) -> int:
	return _shots.filter(func(s: Shot) -> bool: return s.kind == kind).size()


func beams() -> int:
	return _beams.size()


func _on_effect(p: Dictionary) -> void:
	var v := floor_view.view(int(p.get("machine", -1)))
	if v == null or LOOK.has_part(str(v.machine.get("def", "")), str(v.machine.get("family", "")), &"strike"):
		return
	var boxes: Array[Rect2] = []
	for id: Variant in p.get("victims", []):
		var r := wall.victim_box(int(id))
		if r.has_area():
			boxes.append(r)
	match str(p.get("effect", "")):
		"chain":
			_chain(v.muzzle_point(), boxes)
		"beam":
			if not boxes.is_empty():
				v.aim(boxes[0].get_center().x)
				_beams[v.machine_id] = {"victim": int(p["victims"][0]), "to": _chest(boxes[0]),
					"left": float(v.machine.get("interval_s", 0.0)) + BEAM_EXTRA_S}
		"splash":
			_add(&"salt", v.muzzle_point())
			for r in boxes:
				_add(&"salt", _chest(r), HIT_LAG_S)
		"weaken_all":
			_add(&"bell", v.muzzle_point()).ground = true
		"execute":
			for r in boxes:
				_add(&"soul", _feet(r))


func _chain(from: Vector2, boxes: Array[Rect2]) -> void:
	var a := from
	for i in boxes.size():
		var to := _chest(boxes[i])
		_add(&"bolt", a, BOLT_STEP_S * i).to = to
		_add(&"bolt_hit", to, BOLT_STEP_S * i + HIT_LAG_S)
		a = to


func _add(kind: StringName, at: Vector2, delay := 0.0) -> Shot:
	var s := Shot.new()
	s.kind = kind
	s.at = at
	s.t = -delay
	var e := UiAssets.entry(StringName(ID % kind))
	s.life = float(e.get("frames", 1)) / maxf(float(e.get("fps", 1.0)), 1.0)
	_shots.append(s)
	return s


static func _chest(r: Rect2) -> Vector2:
	return Vector2(r.get_center().x, r.end.y - r.size.y * CHEST).round()


static func _feet(r: Rect2) -> Vector2:
	return Vector2(r.get_center().x, r.end.y).round()


## Co klatkę z Piwnicy (cały snapshot): stany stworów i Maszyn; poza walką – nic.
func sync(snap: Dictionary) -> void:
	_on = not snap.is_empty() and Run.phase != null and Run.phase.is_fighting()
	_victims = (snap.get("chute", {}) as Dictionary).get("rings", []).filter(
		func(v: Variant) -> bool: return v != null) if _on else []
	_machines = snap.get("machines", []) if _on else []


func _process(delta: float) -> void:
	_t += delta
	for s in _shots:
		s.t += delta
	_shots = _shots.filter(func(s: Shot) -> bool: return s.t < s.life)
	for id: int in _beams.keys():
		var b: Dictionary = _beams[id]
		b["left"] = float(b["left"]) - delta
		var r := wall.victim_box(int(b["victim"]))
		if r.has_area():
			b["to"] = _chest(r)
		if float(b["left"]) <= 0.0 or not _on or floor_view.view(id) == null:
			_beams.erase(id)
	queue_redraw()
	_back.queue_redraw()
	_ground.queue_redraw()
	for c in _smooth:
		c.queue_redraw()


# --- rysunek -------------------------------------------------------------------------------------------------------

func _draw_over(ci: Control) -> void:
	_draw_shields(ci, &"immune")
	for d: Dictionary in _victims:
		_draw_marks(ci, d)
	for id: int in _beams:
		_draw_beam(ci, floor_view.view(id).muzzle_point(), _beams[id]["to"])
	_draw_shots(ci, false)


## Stała osłona Projektora świeci zza Maszyny (nie zasłania jej), krótka niewrażliwość – przed nią.
func _draw_shields(ci: Control, kind: StringName) -> void:
	for m: Dictionary in _machines:
		var v := floor_view.view(int(m["id"]))
		if v == null or bool(m.get("broken", false)) or bool(m.get("immune", false)) != (kind == &"immune"):
			continue
		if kind == &"immune" or bool(m.get("shielded", false)):
			_strip(ci, kind, v.position + MachineView.SIZE * 0.5 - Vector2(0, SHIELD_UP), _loop(kind))


func _draw_ground(ci: Control) -> void:
	_draw_shields(ci, &"shield")
	_draw_shots(ci, true)


func _draw_back(ci: Control) -> void:
	for d: Dictionary in _victims:
		var r := wall.victim_box(int(d["id"]))
		if bool(d.get("held", false)) and r.has_area():
			_strip(ci, &"cage_back", _feet(r), _loop(&"cage_back"))


func _draw_marks(ci: Control, d: Dictionary) -> void:
	var r := wall.victim_box(int(d["id"]))
	if not r.has_area():
		return
	if bool(d.get("held", false)):
		_strip(ci, &"cage_front", _feet(r), _loop(&"cage_front"))
	var marks: Array[StringName] = []
	if bool(d.get("weakened", false)):
		marks.append(&"weak")
	if bool(d.get("slowed", false)):
		marks.append(&"slow")
	var w := float(UiAssets.entry(&"fx_trap_weak")["size"][0]) + MARK_GAP
	for i in marks.size():
		var x := r.get_center().x + (i - (marks.size() - 1) * 0.5) * w
		_strip(ci, marks[i], Vector2(x, r.position.y - MARK_GAP), 0)


func _draw_shots(ci: Control, ground: bool) -> void:
	for s in _shots:
		if s.ground != ground or s.t < 0.0:
			continue
		var i := int(s.t / s.life * float(_entry(s.kind)["frames"]))
		if Settings.reduce_motion:
			i = int(_entry(s.kind)["still"])
		if s.kind == &"bolt":
			_draw_bolt(ci, s, i)
		else:
			_strip(ci, s.kind, s.at, i)


func _draw_bolt(ci: Control, s: Shot, i: int) -> void:
	var d := s.to - s.at
	var k := d.length() / BOLT_REACH
	ci.draw_set_transform(s.at, d.angle(), Vector2(k, clampf(k, BOLT_THIN.x, BOLT_THIN.y)))
	_strip(ci, &"bolt", Vector2.ZERO, i)
	ci.draw_set_transform(Vector2.ZERO)


## Wiązka: kafel powtarzany wzdłuż drogi, ostatni przycięty, na końcu trafienie.
func _draw_beam(ci: Control, from: Vector2, to: Vector2) -> void:
	var tex := UiAssets.texture(&"fx_trap_beam")
	var h := float(_entry(&"beam")["size"][1])
	var i := _loop(&"beam")
	var left := from.distance_to(to) if _mine(ci, &"beam") else 0.0
	ci.draw_set_transform(from, (to - from).angle())
	var x := 0.0
	while left > 0.0:
		var w := minf(TILE, left)
		ci.draw_texture_rect_region(tex, Rect2(x, -h * 0.5, w, h), Rect2(TILE * i, 0, w, h))
		x += w
		left -= w
	ci.draw_set_transform(Vector2.ZERO)
	_strip(ci, &"beam_hit", to, _loop(&"beam_hit"))


func _strip(ci: Control, kind: StringName, at: Vector2, i: int) -> void:
	if not _mine(ci, kind):
		return
	var e := _entry(kind)
	var sz := Vector2(float(e["size"][0]), float(e["size"][1]))
	var k := float(e["scale"])
	var f := clampi(i, 0, int(e["frames"]) - 1)
	var pos := (at - Vector2(float(e["anchor"][0]), float(e["anchor"][1])) * k).round()
	ci.draw_texture_rect_region(UiAssets.texture(StringName(ID % kind)), Rect2(pos, sz * k),
		Rect2(Vector2(sz.x * f, 0), sz))


## Grafikę o filtrze liniowym rysuje bliźniak warstwy, resztę – sama warstwa.
static func _mine(ci: Control, kind: StringName) -> bool:
	return (str(_entry(kind).get("filter", "")) == "linear") == (ci.texture_filter == CanvasItem.TEXTURE_FILTER_LINEAR)


func _loop(kind: StringName) -> int:
	var e := _entry(kind)
	return int(e["still"]) if Settings.reduce_motion else int(_t * float(e["fps"])) % int(e["frames"])


static func _entry(kind: StringName) -> Dictionary:
	return UiAssets.entry(StringName(ID % kind))
