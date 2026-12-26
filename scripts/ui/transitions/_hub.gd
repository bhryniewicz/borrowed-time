# Przejścia sal i pięter w Piwnicy (25.12.2026): słucha zdarzeń FloorMoves i puszcza widoki room_transition /
# floor_transition; trzyma też tło piętra (ROBOCZE: `cellar_floor_d<n>` / `cellar_wall_d<n>` z data/assets.json, na
# zmianę; piętro 1 – `cellar_*_v4`). Czasy z pól zdarzeń, pauzę piasku trzyma logika – tu nic nie wstrzymujemy.
extends Node

const ROOM := preload("res://scripts/ui/transitions/room_transition.gd")
const FLOOR := preload("res://scenes/ui/transitions/floor_transition.tscn")
const LIFT := preload("res://scripts/ui/transitions/floor_transition.gd")
const FLOORS := 3  # tyle różnych teł; głębiej od nowa
const EARLY: Array[String] = ["horde", "reward", "offer"]  # po tych fazach może być zjazd – winda wczytuje się w tle

var room := ROOM.new()
var lift: LIFT = FLOOR.instantiate()

var _floor: FloorView
var _wall: WallView
var _hold: PhaseSpellHold
var _depth := 1
var _waiting := 0  # numer ruchu sali odłożonego do końca zaklęcia (0 = żaden)
var _asks := 0


## `field` – FieldClip Piwnicy, `inset` – jego odsunięcie od brzegu pola, `under` – px schowane pod panelem;
## `top` – warstwa na cały ekran.
func setup(field: Control, inset: float, under: float, top: Control, hud: PhaseHud) -> void:
	name = "Transitions"
	_floor = field.find_child("Floor", true, false) as FloorView
	_wall = field.find_child("Wall", true, false) as WallView
	_hold = hud.hold
	room.under = under
	room.inset = inset
	field.add_child(room)
	room.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	room.offset_left = -inset
	room.offset_top = -inset
	room.offset_bottom = inset
	top.add_child(lift)
	hud.sign_view.replaced = lift.riding
	lift.covered.connect(func() -> void: show_floor(_depth))
	EventBus.room_transition.connect(_on_room)
	EventBus.floor_transition.connect(_on_floor)
	EventBus.transition_ended.connect(_on_ended)
	EventBus.wave_started.connect(func(_p: Dictionary) -> void: _cut_room())
	EventBus.phase_changed.connect(_on_phase)
	EventBus.life_started.connect(func(_p: Dictionary) -> void: _reset())
	EventBus.run_loaded.connect(_on_loaded)
	EventBus.life_ended.connect(func(_p: Dictionary) -> void: _reset())
	if Run.is_alive:
		_reset()


## Tło pola na piętrze `depth`.
func show_floor(depth: int) -> void:
	_depth = depth
	var n := posmod(depth - 1, FLOORS) + 1
	_floor.set_art(StringName("cellar_floor_v4" if n == 1 else "cellar_floor_d%d" % n))
	_wall.set_art(StringName("cellar_wall_v4" if n == 1 else "cellar_wall_d%d" % n))


func _reset() -> void:
	_cut_room()
	lift.drop()
	show_floor(Run.phase.depth if Run.phase != null else 1)


func _on_loaded(_p: Dictionary) -> void:
	_reset()
	if GameAPI.snapshot()["run"]["phase"].get("transition", {}).get("kind", "") == "floor":
		GameAPI.decide.call_deferred({"id": "skip_transition"})


## Skutki zaklęcia, które skończyło falę, mają najpierw wybrzmieć.
func _on_room(p: Dictionary) -> void:
	_asks += 1
	_waiting = _asks
	var f := _play_room.bind(p, _asks)
	if not _hold.defer(f):
		f.call()


## Odłożony ruch przepada, gdy tymczasem ruszyła fala, zjazd albo nowe życie.
func _play_room(p: Dictionary, ask: int) -> void:
	if ask == _waiting:
		_waiting = 0
		room.play(p)


func _cut_room() -> void:
	_waiting = 0
	room.finish()


func _on_floor(p: Dictionary) -> void:
	_cut_room()
	_depth = int(p.get("to_depth", 1))
	lift.play(p)


func _on_ended(p: Dictionary) -> void:
	if str(p.get("kind", "")) == "floor":
		lift.ended(bool(p.get("skipped", false)))


func _on_phase(p: Dictionary) -> void:
	if not Settings.reduce_motion and str(p.get("phase", "")) in EARLY:
		lift.tapes.prepare()
	elif not Settings.reduce_motion:
		room.tapes.prepare()
