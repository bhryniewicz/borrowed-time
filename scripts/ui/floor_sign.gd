# FloorSign – podpis lokacji przy wejściu na piętro (24.12.2026): na chwilę u góry pola gry, pośrodku pola (prawy
# panel odsłonięty) – pojawia się, stoi HOLD_S i znika. Nie zatrzymuje piasku ani myszy; pod przejściem między ekranami
# czeka, aż przejście się skończy. Wygląd: LOOK – `a` sam napis (FloorSignPlain), `b` malowany sztandar
# (FloorSignBanner), `c` druk firmowy na pinezce (FloorSignPaper).
# Start życia sam zgłasza pierwszą lokację (piętro −1 + nazwa Kręgu); `announce(n, nazwa)` – inne piętro (wygrywa
# ostatnie zgłoszenie). „Ogranicz ruch”: samo przenikanie.
class_name FloorSign
extends Control

signal finished

const LOOK := &"b"  # domyślny wariant
const FIRST_FLOOR := 1
const HOLD_S := 2.0
const FADE_S := 0.25  # „Ogranicz ruch”

static var look := LOOK  # sonda: --title=a|b|c

var _t := -1.0
var _next: Array = []  # [numer piętra, nazwa] czekające na koniec przejścia
var _view: FloorSignLook


## Podpis nad zawartością pola gry.
static func attach(field: Control) -> FloorSign:
	var s := FloorSign.new()
	s.name = "FloorSign"
	field.add_child(s)
	return s


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	EventBus.life_started.connect(func(p: Dictionary) -> void:
		announce(FIRST_FLOOR, LevelPaper.circle_name("UI_CIRCLE_TITLE_%d" % int(p.get("circle", 1)))))
	EventBus.run_loaded.connect(func(_p: Dictionary) -> void: clear())


func announce(floor_no: int, title: String) -> void:
	clear()
	_next = [floor_no, title]


func clear() -> void:
	_next = []
	_t = -1.0
	if _view != null:
		_view.queue_free()
		_view = null


func _process(delta: float) -> void:
	if not _next.is_empty() and not SceneTransition3D.covering(get_tree()):
		_play(_next[0], _next[1])
		return
	if _t < 0.0:
		return
	_t += delta
	if _t >= _in_s() + HOLD_S + _out_s():
		clear()
		finished.emit()
		return
	_place()


func _play(floor_no: int, title: String) -> void:
	clear()
	_view = _new_look()
	add_child(_view)
	_view.setup("−%d" % floor_no, title)
	_t = 0.0
	if _view.sound() != "" and not Settings.reduce_motion:
		AudioHub.play(_view.sound())
	_place()


static func _new_look() -> FloorSignLook:
	match look:
		&"a":
			return FloorSignPlain.new()
		&"c":
			return FloorSignPaper.new()
	return FloorSignBanner.new()


func _place() -> void:
	var into := clampf(_t / _in_s(), 0.0, 1.0)
	var out := clampf((_t - _in_s() - HOLD_S) / _out_s(), 0.0, 1.0)
	_view.position = Vector2(roundf((size.x - _view.size.x) * 0.5), _view.top())
	if Settings.reduce_motion:
		_view.modulate.a = into * (1.0 - out)
		return
	_view.pose(into, out)


func _in_s() -> float:
	return FADE_S if Settings.reduce_motion else _view.in_s()


func _out_s() -> float:
	return FADE_S if Settings.reduce_motion else _view.out_s()
