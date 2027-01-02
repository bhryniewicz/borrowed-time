# Drogi i zapowiedź fali w Piwnicy (27.12.2026, pętla piętra z drogami): na posadzce świetlna trasa (path_glow,
# 29.12.2026), portal (road_portal, 02.01.2027) albo drzwi na początku każdej drogi (road_door, 01.01.2027; dawne wyrwy
# entry_view wracają przełącznikiem `ui.road_doors.breaches`), a nad światem okienka ze stworami przy drzwiach
# (wave_sign). Trasa świeci, gdy horda stoi (przed każdą falą), i w trybie wskazywania gniazda – tylko czynne wejścia
# i obchód; w walce zostaje cienka szara linia.
# Czyta `run.room`, `run.phase.incoming` i `run.chute.rings` ze snapshotu; bez dróg (puste `run.room`) nic nie rysuje.
extends Node

const GLOW := preload("res://scripts/ui/roads/path_glow.gd")
const ENTRY := preload("res://scripts/ui/roads/entry_view.gd")
const DOOR := preload("res://scripts/ui/roads/road_door.gd")
const SIGN := preload("res://scripts/ui/roads/wave_sign.gd")
const BREACH := "breach"
const FIELD_H := 1080.0
const LEAVE_PX := 60.0  # wyrwa czeka, aż ostatni stwór odejdzie na tyle

var planning := false  # tryb wskazywania gniazda: trasa świeci jak przed falą

var _world: Control
var _ground := Control.new()
var _signs := Control.new()
var _glow := GLOW.new()
var _entries: Dictionary = {}  # id -> ENTRY
var _doors: Dictionary = {}  # id -> DOOR
var _boards: Dictionary = {}  # id -> SIGN
var _walked: Dictionary = {}  # wejścia trwającej fali; zapowiedź gubi te, którymi wszyscy już weszli
var _out: Dictionary = {}  # id stworów, które już wyszły na salę
var _sig := ""


## Warstwa dróg leży nad tłem i ścianą, a pod znakami, gniazdami i Maszynami; `under` – węzeł pola, pod którym stają
## tabliczki.
func setup(play: Control, world: Control, ground: FloorView, under: Node) -> void:
	name = "Roads"
	_world = world
	for c: Control in [_ground, _signs]:
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ground.name = "Roads"
	_ground.add_child(_glow)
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
	var rings: Array = (snap.get("chute", {}) as Dictionary).get("rings", [])
	var ahead := str(incoming.get("state", "")) == "next"
	_track_walked(active, rings, ahead, now)
	_glow.sync(active, planning or ahead, int(phase.get("depth", 1)), delta, _walked if now else {})
	var near := _near_entry(rings)
	_burst(rings)
	for id: String in _boards:
		var kind := str(boss.get("kind", "")) if str(boss.get("path_id", "")) == id else ""
		(_boards[id] as SIGN).sync(active.get(id, {}), kind, now)
		var here := active.has(id)
		(_doors[id] as DOOR).sync((here and now) or near.has(id), delta, here and ahead, now)
		if _entries.has(id):
			(_entries[id] as ENTRY).sync(here and not now, (here and now) or near.has(id), kind != "", delta)


## Obrysy widocznych tabliczek (px ekranu).
func boards() -> Array[Rect2]:
	var out: Array[Rect2] = []
	for b: SIGN in _boards.values():
		if b.is_visible_in_tree():
			out.append(b.get_global_transform() * b.rect())
	return out


## Wejścia fali: z zapowiedzi sprzed startu, a w walce także te, którymi ktoś idzie albo jeszcze wejdzie.
func _track_walked(active: Dictionary, rings: Array, ahead: bool, now: bool) -> void:
	if not now:
		_walked = active.duplicate() if ahead else {}
		return
	_walked.merge(active)
	for v: Variant in rings:
		if v is Dictionary and str(v.get("path_id", "")) != "":
			_walked[str(v["path_id"])] = true


## Wejścia, w których ktoś jeszcze stoi albo dopiero z nich schodzi.
func _near_entry(rings: Array) -> Dictionary:
	var out := {}
	for v: Variant in rings:
		if v is Dictionary and int(v.get("lap", 0)) == 0 and float(v.get("dist", INF)) < LEAVE_PX:
			out[str(v.get("path_id", ""))] = true
	return out


## Portal rozbłyska, gdy wychodzi z niego nowy stwór.
func _burst(rings: Array) -> void:
	var now := {}
	for v: Variant in rings:
		if not v is Dictionary or float(v.get("dist", -1.0)) < 0.0 or str(v.get("state", "")) == "enter":
			continue
		var vid := int(v.get("id", -1))
		now[vid] = true
		var door: DOOR = _doors.get(str(v.get("path_id", "")), null)
		if door != null and not _out.has(vid) and int(v.get("lap", 0)) == 0 and float(v["dist"]) < LEAVE_PX:
			door.burst()
	_out = now


func _build(room: Dictionary) -> void:
	for n: Node in _entries.values() + _doors.values():
		n.queue_free()
	UiBits.clear(_signs)
	_entries.clear()
	_doors.clear()
	_boards.clear()
	_glow.build(room)
	if room.is_empty():
		return
	var breaches := bool(DB.balance.get_value(DOOR.CONFIG + ".breaches", false))
	for p: Dictionary in room["paths"]:
		var id := str(p["path_id"])
		var start := Vector2(float(p["points"][0][0]), float(p["points"][0][1]))
		var door := DOOR.create() as DOOR
		_ground.add_child(door)
		door.setup(id, start)
		_doors[id] = door
		if breaches and str(p["look"]) == BREACH:
			var hole := ENTRY.new()
			_ground.add_child(hole)
			hole.position = start
			_entries[id] = hole
		var board := SIGN.new()
		_signs.add_child(board)
		board.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		board.setup(id, _to_field() * DOOR.rect_of(id, start), _signs.size.y / FIELD_H)
		_boards[id] = board


func _to_field() -> Transform2D:
	return _signs.get_global_transform().affine_inverse() * _world.get_global_transform()
