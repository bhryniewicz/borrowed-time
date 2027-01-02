# Przejścia sal i pięter w Piwnicy (25.12.2026): słucha zdarzeń FloorMoves i puszcza widoki room_transition /
# floor_title (albo floor_transition – winda, `phase.transitions.floor_style`). Przed 1. piętrem planszy nie ma
# (autor 28.12.2026): po pieczątce od razu gra; przełącznik `start_title` ją przywraca (jedyna pauza trzymana
# tutaj, nie w logice). Trzyma też tło piętra (płaska plansza `room_floor_<x>` / `room_wall_<x>` z data/assets.json,
# wg nazwy piętra – ROOMS). Czasy z pól zdarzeń.
extends Node

const ROOM := preload("res://scripts/ui/transitions/room_transition.gd")
const FLOOR := preload("res://scenes/ui/transitions/floor_transition.tscn")
const LIFT := preload("res://scripts/ui/transitions/floor_transition.gd")
const TITLE := preload("res://scenes/ui/transitions/floor_title.tscn")
const CARD := preload("res://scripts/ui/transitions/floor_title.gd")
const MOVES := preload("res://scripts/systems/floor_moves.gd")
## Plansza sali wg nazwy piętra (data/floors.json → FloorMoves.name_key); nieznana nazwa = kolejne z listy.
const ROOMS := {"UI_FLOOR_NAME_1": "cellar", "UI_FLOOR_NAME_2": "archive", "UI_FLOOR_NAME_3": "boiler",
	"UI_FLOOR_NAME_4": "crypt", "UI_FLOOR_NAME_5": "chapel", "UI_FLOOR_NAME_6": "archive",
	"UI_FLOOR_NAME_7": "crypt", "UI_FLOOR_NAME_BOTTOM": "abyss"}
## Wersja plansz: "_v2" = niższa ściana i ostry obraz (29.12.2026), "" = dawne plansze (`room_floor_<x>`).
const BOARD := "_v2"
## Sale z nową planszą z three.js (1.01.2027, art/v3/three/rooms); bez wpisu – BOARD.
const BOARD_OF := {"cellar": "_v3", "archive": "_v3", "chapel": "_v3", "boiler": "_v3", "crypt": "_v3",
	"abyss": "_v3"}
const EARLY: Array[String] = ["horde", "reward", "offer"]  # po tych fazach może być zjazd – obraz wczytuje się w tle

var room := ROOM.new()
var lift: LIFT = FLOOR.instantiate()
var title: CARD = TITLE.instantiate()
## Bez ekranu (testy, boty) start życia nie czeka na planszę.
var start_cards := DisplayServer.get_name() != "headless"

var _floor: FloorView
var _wall: WallView
var _hold: PhaseSpellHold
var _sign: FloorSign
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
	top.add_child(title)
	_sign = hud.sign_view
	_sign.replaced = func() -> bool: return lift.riding() or title.active()
	for s: Signal in [lift.covered, title.covered]:
		s.connect(func() -> void: show_floor(_depth))
	EventBus.room_transition.connect(_on_room)
	EventBus.floor_transition.connect(_on_floor)
	EventBus.floor_entered.connect(_on_entered)
	EventBus.transition_ended.connect(_on_ended)
	EventBus.wave_started.connect(_on_wave)
	EventBus.phase_changed.connect(_on_phase)
	EventBus.life_started.connect(func(_p: Dictionary) -> void: _reset())
	EventBus.run_loaded.connect(_on_loaded)
	EventBus.life_ended.connect(func(_p: Dictionary) -> void: _reset())
	if Run.is_alive:
		_reset()


## Tło pola na piętrze `depth`; na `life_started` logika nie weszła jeszcze na pierwsze (depth 0).
func show_floor(depth: int) -> void:
	_depth = maxi(1, depth)
	var n := room_of(_depth)
	_floor.set_art(board("floor", n))
	_wall.set_art(board("wall", n))


## Id planszy sali z data/assets.json; `part` = floor | wall.
static func board(part: String, room_name: String) -> StringName:
	return StringName("room_%s_%s%s" % [part, room_name, BOARD_OF.get(room_name, BOARD)])


static func room_of(depth: int) -> String:
	return ROOMS.get(MOVES.name_key(depth), ROOMS.values()[(maxi(1, depth) - 1) % ROOMS.size()])


func _reset() -> void:
	_cut_room()
	lift.drop()
	title.drop()
	show_floor(Run.phase.depth if Run.phase != null else 1)


func _on_loaded(_p: Dictionary) -> void:
	_reset()
	if GameAPI.snapshot()["run"]["phase"].get("transition", {}).get("kind", "") == "floor":
		GameAPI.decide.call_deferred({"id": "skip_transition"})
	elif Hourglass.is_paused_by(Hourglass.PAUSE_TRANSITION):  # zapis pod planszą startową – jej już nie ma
		Hourglass.pop_pause(Hourglass.PAUSE_TRANSITION)


## Skutki zaklęcia, które skończyło falę, mają najpierw wybrzmieć.
func _on_room(p: Dictionary) -> void:
	if TransitionLayer.covers_stop():
		return  # z pełnej sceny do sali prowadzi roleta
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
	if MOVES.floor_style() == MOVES.STYLE_TITLE:
		title.play(p)
	else:
		lift.play(p)


## Pierwsze piętro życia (logika nie ma tu przejścia); plansza tylko przy `start_title`.
func _on_entered(p: Dictionary) -> void:
	if int(p.get("depth", 0)) != 1 or not start_cards \
			or not bool(DB.balance.get_value("phase.transitions.start_title", false)):
		return
	_sign.clear()
	_depth = 1
	title.start({"to_depth": 1, "name": MOVES.name_key(1),
		"seconds": float(DB.balance.get_value("phase.transitions.floor_title_seconds", 0.0))})


func _on_wave(_p: Dictionary) -> void:
	_cut_room()
	title.drop()


func _on_ended(p: Dictionary) -> void:
	if str(p.get("kind", "")) == "floor":
		lift.ended(bool(p.get("skipped", false)))
		title.ended(bool(p.get("skipped", false)))


func _on_phase(p: Dictionary) -> void:
	var early := str(p.get("phase", "")) in EARLY
	if early and MOVES.floor_style() == MOVES.STYLE_TITLE:
		title.prepare(_depth + 1)
	elif early and not Settings.reduce_motion:
		lift.tapes.prepare()
	elif not Settings.reduce_motion:
		room.tapes.prepare()
