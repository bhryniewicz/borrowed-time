# Ataki Maszyn wg klasy (01.01.2027): teslowe, średniowieczne, widmowe i z pieczęciami – każda Maszyna ma własny
# ruch zamiast wspólnego pioruna. Wybór i kroki: data/machine_attack_fx/ (_look.gd), element na ekranie: _piece.gd.
# strike – po `trap_effect` (Maszyna bez `strike` zostaje przy TrapFx), kill – po śmierci stwora (Archiwum grzechów),
# aura – co every_s, póki Maszyna działająca stale pracuje w walce. Tylko czyta zdarzenia i snapshot.
# Warstwy: `ground` pod Maszynami, `back` za stworami i Maszynami, `over` (ten węzeł) nad wszystkim.
extends Control

const LOOK := preload("res://scripts/ui/machine_attacks/_look.gd")
const PIECE := preload("res://scripts/ui/machine_attacks/_piece.gd")
const CAUSE_SPELL := "spell"

var floor_view: FloorView
var wall: WallView
var _back := Control.new()
var _ground := Control.new()
var _beams: Dictionary = {}  # klucz promienia → węzeł
var _wait: Dictionary = {}  # id Maszyny → s do następnego tchnienia aury
var _late: Array[Dictionary] = []  # uderzenia, których cel nie ma jeszcze figury: {machine, victims, left}
var _machines: Array = []
var _on := false
var _n := 0  # numer uderzenia: kolejne warianty taśm


static func attach(world: Control, p_floor: FloorView, p_wall: WallView) -> Control:
	var h: Control = (load("res://scripts/ui/machine_attacks/_hub.gd") as GDScript).new()
	h.floor_view = p_floor
	h.wall = p_wall
	world.add_child(h)
	p_floor.add_child(h._back)
	p_floor.move_child(h._back, p_floor.figure_layer().get_index())
	p_floor.add_child(h._ground)
	p_floor.move_child(h._ground, p_floor.decal_layer().get_index() + 1)
	return h


func _init() -> void:
	name = "MachineAttackFx"
	_back.name = "MachineAttackBack"
	_ground.name = "MachineAttackGround"
	for c: Control in [self, _back, _ground]:
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.size = TrapFx.AREA


func _ready() -> void:
	EventBus.trap_effect.connect(_on_effect)
	EventBus.enemy_killed.connect(_on_killed)
	for s: Signal in [EventBus.life_started, EventBus.life_ended, EventBus.run_loaded]:
		s.connect(func(_p: Dictionary) -> void: clear())


func clear() -> void:
	for c: Control in [self, _back, _ground]:
		for n in c.get_children():
			n.queue_free()
	_beams.clear()
	_wait.clear()
	_late.clear()
	sync({})


## Elementy na ekranie (testy, sondy).
func pieces() -> Array[Node]:
	var out: Array[Node] = []
	for c: Control in [self, _back, _ground]:
		out.append_array(c.get_children().filter(func(n: Node) -> bool: return not n.is_queued_for_deletion()))
	return out


func _on_effect(p: Dictionary) -> void:
	var v := floor_view.view(int(p.get("machine", -1)))
	if v == null:
		return
	var steps: Array = _cfg(v).get("strike", [])
	if steps.is_empty():
		return
	if _unseen(p):
		_late.append({"machine": v.machine_id, "victims": p["victims"], "left": LOOK.common("figure_wait_s")})
		return
	var targets := victims(p.get("victims", []))
	for id: Variant in p.get("machines", []):
		targets.append(machine_geom(int(id)))
	targets = targets.filter(func(g: Dictionary) -> bool: return not g.is_empty())
	if not targets.is_empty():
		v.aim((targets[0]["chest"] as Vector2).x)
	cast(v, &"strike", steps, targets)


## Stwór trafiony w chwili wejścia na salę nie ma jeszcze figury – uderzenie czeka na nią w _play_late.
func _unseen(p: Dictionary) -> bool:
	return not (p.get("victims", []) as Array).is_empty() and victims(p["victims"]).is_empty()


func _play_late(delta: float) -> void:
	var list := _late
	_late = []
	for p in list:
		p["left"] = float(p["left"]) - delta
		if not _unseen(p):
			_on_effect(p)
		elif float(p["left"]) > 0.0:
			_late.append(p)


func _on_killed(p: Dictionary) -> void:
	if str(p.get("cause", "")) == CAUSE_SPELL:
		return
	for m: Dictionary in _machines:
		var v := floor_view.view(int(m["id"]))
		if v == null or not bool(m.get("working", false)) or not _cfg(v).has("kill"):
			continue
		var g := victim_geom(int(p.get("victim", -1)))
		if g.is_empty() and p.has("x"):
			var h := LOOK.common("fallback_h")
			g = _geom(Rect2(float(p["x"]) - h * 0.25, float(p["y"]) - h, h * 0.5, h))
		if not g.is_empty():
			cast(v, &"kill", _cfg(v)["kill"], [g])


## Jedno zagranie kroków. Bez celów – tylko kroki `each: cast`.
func cast(v: MachineView, part: StringName, steps: Array, targets: Array) -> void:
	_n += 1
	for i in steps.size():
		var step: Dictionary = steps[i]
		var once := str(step.get("each", "target")) == "cast"
		for j in (1 if once else targets.size()):
			var target: Dictionary = targets[j] if j < targets.size() else {}
			var prev: Dictionary = targets[j - 1] if j > 0 else {}
			_spawn(v, step, target, prev, j, "%d/%s/%d/%d" % [v.machine_id, part, i, j], targets)


func _spawn(v: MachineView, step: Dictionary, target: Dictionary, prev: Dictionary, j: int, key: String,
		targets: Array) -> void:
	var kind := str(step["kind"])
	var still := Settings.reduce_motion
	if still and (kind == "fly" or bool(step.get("motion_only", false))):
		return
	var layer: Control = {"ground": _ground, "back": _back}.get(str(step.get("layer", "over")), self)
	if kind == "script":
		var s: Control = (load(LOOK.SCRIPTS + str(step["script"]) + ".gd") as GDScript).new()
		s.mouse_filter = Control.MOUSE_FILTER_IGNORE
		s.size = TrapFx.AREA
		s.cast = {"hub": self, "machine": v.machine_id, "targets": targets, "step": step, "cfg": _cfg(v), "still": still}
		layer.add_child(s)
		return
	var left := float(v.machine.get("interval_s", 0.0)) + LOOK.common("beam_extra_s")
	var timed := kind == "beam" and not step.has("hold_s")
	if timed and is_instance_valid(_beams.get(key)) and not (_beams[key] as Node).is_queued_for_deletion():
		_beams[key].renew(target, left)
		return
	var tapes: Dictionary = _cfg(v)["tapes"]
	var names: Array = step["tape"] if step["tape"] is Array else [step["tape"]]
	var n := PIECE.new()
	n.hub = self
	n.step = step
	n.tape = tapes[names[(_n + j) % names.size()]]
	n.tip = tapes.get(step.get("tip", ""), {})
	n.machine = v.machine_id
	n.target = target
	n.prev = prev
	n.still = still
	n.left = left
	n.t = -(0.0 if still else float(step.get("delay_s", 0.0)) + float(step.get("step_s", 0.0)) * j)
	n.setup()
	layer.add_child(n)
	if timed:
		_beams[key] = n


static func _cfg(v: MachineView) -> Dictionary:
	return LOOK.of(str(v.machine.get("def", "")), str(v.machine.get("family", "")))


# --- co klatkę -------------------------------------------------------------------------------------------------

func sync(snap: Dictionary) -> void:
	_on = not snap.is_empty() and Run.phase != null and Run.phase.is_fighting()
	_machines = snap.get("machines", []) if _on else []


func _process(delta: float) -> void:
	for key: String in _beams.keys():
		var n: Variant = _beams[key]
		if not is_instance_valid(n):
			_beams.erase(key)
		elif not _on or floor_view.view(n.machine) == null:
			n.queue_free()
			_beams.erase(key)
	_play_late(delta)
	if Settings.reduce_motion:
		return
	for m: Dictionary in _machines:
		var v := floor_view.view(int(m["id"]))
		if v != null and bool(m.get("working", false)) and _cfg(v).has("aura"):
			_breathe(v, m, _cfg(v)["aura"], delta)


## Aura: pierwsze tchnienie od razu po wejściu w walkę, potem co every_s.
func _breathe(v: MachineView, m: Dictionary, aura: Dictionary, delta: float) -> void:
	var left := float(_wait.get(v.machine_id, 0.0)) - delta
	if left <= 0.0:
		left = float(aura["every_s"])
		var list: Array = victims(wall.victim_ids()) if str(aura.get("targets", "machines")) == "victims" \
			else (m.get("neighbors", []) as Array).map(func(id: Variant) -> Dictionary: return machine_geom(int(id)))
		cast(v, &"aura", aura["steps"], list.filter(func(g: Dictionary) -> bool: return not g.is_empty()))
	_wait[v.machine_id] = left


# --- geometria (świat) -----------------------------------------------------------------------------------------

func victims(ids: Array) -> Array:
	return ids.map(func(id: Variant) -> Dictionary: return victim_geom(int(id))).filter(
		func(g: Dictionary) -> bool: return not g.is_empty())


func victim_geom(id: int) -> Dictionary:
	var r := wall.victim_box(id)
	return _geom(r).merged({"victim": id}) if r.has_area() else {}


static func _geom(r: Rect2) -> Dictionary:
	return {"rect": r, "chest": TrapFx._chest(r), "feet": TrapFx._feet(r),
		"head": Vector2(r.get_center().x, r.position.y).round()}


func machine_geom(id: int) -> Dictionary:
	var v := floor_view.view(id)
	if v == null:
		return {}
	var art := v.art_node()
	var r := Rect2(v.position + art.position, art.size)
	return {"target_machine": id, "rect": r, "chest": r.get_center().round(), "feet": v.position + MachineView.V6_BASE,
		"head": Vector2(r.get_center().x, r.position.y).round()}


## Cel tam, gdzie stoi teraz; martwy i zdjęty z sali – ostatnie miejsce.
func refresh(g: Dictionary) -> Dictionary:
	var now := victim_geom(int(g["victim"])) if g.has("victim") else {}
	return g if now.is_empty() else now


## Punkt kroku: muzzle, base (stopy), body (środek) Maszyny; chest, feet, head celu; prev – pierś poprzedniego celu,
## a dla pierwszego wylot Maszyny.
func point(id: String, machine: int, target: Dictionary, prev: Dictionary) -> Vector2:
	if id == "prev" and not prev.is_empty():
		return prev["chest"]
	if target.has(id):
		return target[id]
	var v := floor_view.view(machine)
	if v == null:
		return Vector2.ZERO
	match id:
		"base":
			return v.position + MachineView.V6_BASE
		"body":
			return machine_geom(machine)["chest"]
	return v.muzzle_point().round()
