# Drogi i zapowiedź fali w Piwnicy (27.12.2026, pętla piętra z drogami): na posadzce wydeptane wejścia i obchód
# (road_view), wyrwy (entry_view), a nad światem tabliczki przy wejściach (wave_sign). Przed falą i w trybie
# wskazywania gniazda czynne wejścia są mocne, nieczynne ledwo widać; w walce wszystko przygasa.
# Czyta `run.room`, `run.phase.incoming` i `run.chute.rings` ze snapshotu; bez dróg (puste `run.room`) nic nie rysuje.
extends Node

const ROAD := preload("res://scripts/ui/roads/road_view.gd")
const ENTRY := preload("res://scripts/ui/roads/entry_view.gd")
const SIGN := preload("res://scripts/ui/roads/wave_sign.gd")
const LOOP_ID := "loop"
const BREACH := "breach"
const FIELD_H := 1080.0
const ARROW_GAP := 62.0
const LOOP_ARROW_GAP := 190.0
## (siła pasa, siła strzałek)
const PLAN_ON := Vector2(1.0, 0.85)
const PLAN_OFF := Vector2(0.28, 0.0)
const PLAN_LOOP := Vector2(0.8, 0.35)
const FIGHT_ON := Vector2(0.5, 0.16)
const FIGHT_OFF := Vector2(0.18, 0.0)
const FIGHT_LOOP := Vector2(0.45, 0.0)
const JOIN_CUT := 24.0  # pas wejścia kończy się tyle przed osią obchodu – bez jasnej plamy na złączu
const LEAVE_PX := 60.0  # wyrwa czeka, aż ostatni stwór odejdzie na tyle

var planning := false  # tryb wskazywania gniazda: drogi mocne jak przed falą

var _world: Control
var _ground := Control.new()
var _signs := Control.new()
var _roads: Dictionary = {}  # id wejścia / loop -> ROAD
var _entries: Dictionary = {}  # id -> ENTRY
var _boards: Dictionary = {}  # id -> SIGN
var _sig := ""


## Warstwa dróg leży nad tłem i ścianą, a pod znakami, gniazdami i Maszynami; `under` – węzeł pola, pod którym stają
## tabliczki.
func setup(play: Control, world: Control, ground: FloorView, under: Node) -> void:
	name = "Roads"
	_world = world
	for c: Control in [_ground, _signs]:
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ground.name = "Roads"
	ground.add_child(_ground)
	ground.move_child(_ground, ground.decal_layer().get_index())
	_signs.name = "WaveSigns"
	play.add_child(_signs)
	play.move_child(_signs, under.get_index())
	_signs.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_signs.resized.connect(func() -> void: _sig = "")


## Co klatkę z Piwnicy: snapshot `run` ({} – brak życia).
func sync(snap: Dictionary, delta: float) -> void:
	var room: Dictionary = snap.get("room", {})
	var sig := JSON.stringify(room)
	if sig != _sig:
		_sig = sig
		_build(room)
	if room.is_empty():
		return
	var phase: Dictionary = snap.get("phase", {})
	var incoming: Dictionary = phase.get("incoming", {})
	var now := str(incoming.get("state", "")) == "now"
	var active := {}
	for p: Dictionary in incoming.get("paths", []):
		active[str(p["path_id"])] = p
	var boss: Dictionary = incoming.get("boss", {})
	var moving := str((phase.get("transition", {}) as Dictionary).get("kind", "")) != ""
	_signs.visible = not moving
	_sync_roads(active, now or str(phase.get("mode", "")) == String(PhaseSystem.MODE_BATTLE), delta)
	var near := _near_entry((snap.get("chute", {}) as Dictionary).get("rings", []))
	for id: String in _boards:
		var kind := str(boss.get("kind", "")) if str(boss.get("path_id", "")) == id else ""
		(_boards[id] as SIGN).sync(active.get(id, {}), kind, now)
		if _entries.has(id):
			var here := active.has(id)
			(_entries[id] as ENTRY).sync(here and not now, (here and now) or near.has(id), kind != "", delta)


## Obrysy widocznych tabliczek (px ekranu).
func boards() -> Array[Rect2]:
	var out: Array[Rect2] = []
	for b: SIGN in _boards.values():
		if b.is_visible_in_tree():
			out.append(b.get_global_transform() * b.rect())
	return out


func _sync_roads(active: Dictionary, fight: bool, delta: float) -> void:
	var weak := fight and not planning
	for id: String in _roads:
		var to := FIGHT_OFF if weak else PLAN_OFF
		if id == LOOP_ID:
			to = FIGHT_LOOP if weak else PLAN_LOOP
		elif active.has(id):
			to = FIGHT_ON if weak else PLAN_ON
		(_roads[id] as ROAD).aim(to.x, to.y)
		(_roads[id] as ROAD).tick(delta)


## Wejścia, w których ktoś jeszcze stoi albo dopiero z nich schodzi.
func _near_entry(rings: Array) -> Dictionary:
	var out := {}
	for v: Variant in rings:
		if v is Dictionary and int(v.get("lap", 0)) == 0 and float(v.get("dist", INF)) < LEAVE_PX:
			out[str(v.get("path_id", ""))] = true
	return out


func _build(room: Dictionary) -> void:
	UiBits.clear(_ground)
	UiBits.clear(_signs)
	_roads.clear()
	_entries.clear()
	_boards.clear()
	if room.is_empty():
		return
	var loop := _points(room["loop"])
	loop.append(loop[0])
	_road(LOOP_ID, loop, LOOP_ARROW_GAP)
	for p: Dictionary in room["paths"]:
		var id := str(p["path_id"])
		var pts := _points(p["points"])
		_road(id, _trimmed(pts), ARROW_GAP)
		if str(p["look"]) == BREACH:
			var hole := ENTRY.new()
			_ground.add_child(hole)
			hole.position = pts[0]
			_entries[id] = hole
		var board := SIGN.new()
		_signs.add_child(board)
		board.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		board.setup(id, _to_field(pts[0]), _signs.size.y / FIELD_H)
		_boards[id] = board


func _road(id: String, points: Array, gap: float) -> void:
	var road := ROAD.new()
	_ground.add_child(road)
	road.setup(points, gap)
	_roads[id] = road


func _to_field(p: Vector2) -> Vector2:
	return _signs.get_global_transform().affine_inverse() * (_world.get_global_transform() * p)


static func _trimmed(points: Array) -> Array:
	var out := points.duplicate()
	out[-1] = (out[-1] as Vector2).move_toward(out[-2], JOIN_CUT)
	return out


static func _points(raw: Array) -> Array:
	return raw.map(func(p: Array) -> Vector2: return Vector2(float(p[0]), float(p[1])))
