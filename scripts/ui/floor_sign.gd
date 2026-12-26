# FloorSign – podpis lokacji przy wejściu na piętro (24.12.2026): na chwilę u góry pola gry, pośrodku pola (prawy
# panel odsłonięty) – pojawia się, stoi HOLD_S i znika. Nie zatrzymuje myszy; pod przejściem między ekranami czeka,
# aż przejście się skończy. Zegar stoi, dopóki sztandar wisi – powód `floor_sign` (PAUSE; decyzja autora 24.12.2026);
# nie ma go jeszcze w Hourglass.PAUSE_REASONS, więc silnik wypisuje ostrzeżenie.
# Wygląd: niski malowany sztandar „P-001 - Otchłań” (FloorSignBanner).
# Start życia sam zgłasza pierwszą lokację (piętro −1 + nazwa Kręgu); `announce(n, nazwa)` – inne piętro (wygrywa
# ostatnie zgłoszenie). „Ogranicz ruch”: samo przenikanie.
class_name FloorSign
extends Control

signal finished

const PAUSE := &"floor_sign"
const FIRST_FLOOR := 1
const HOLD_S := 2.0
const FADE_S := 0.25  # „Ogranicz ruch”

## Czy nową lokację zapowiada już coś innego (winda z tabliczką) – wtedy zejście jest bez sztandaru.
var replaced := func() -> bool: return false

var _t := -1.0
var _next: Array = []  # [numer piętra, nazwa] czekające na koniec przejścia
var _view: FloorSignBanner
var _held := false


## Pasek trasy (RouteBar) sam pokazuje numer i nazwę piętra – wtedy sztandaru nie ma (`ui.route_bar`).
static func used() -> bool:
	return not bool(DB.balance.get_value("ui.route_bar", false))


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
	EventBus.floor_entered.connect(func(p: Dictionary) -> void:  # pętla piętra: zejście niżej w tym samym Kręgu
		if int(p.get("depth", FIRST_FLOOR)) > FIRST_FLOOR and not replaced.call():
			announce(int(p["depth"]), LevelPaper.circle_name("UI_CIRCLE_TITLE_%d" % Run.circle)))
	for sig: Signal in [EventBus.run_loaded, EventBus.life_ended]:
		sig.connect(func(_p: Dictionary) -> void: clear())


func _exit_tree() -> void:
	_release()


func announce(floor_no: int, title: String) -> void:
	clear()
	if used():
		_next = [floor_no, title]


## Sztandar wisi albo czeka na koniec przejścia.
func busy() -> bool:
	return _t >= 0.0 or not _next.is_empty()


func clear() -> void:
	_release()
	_next = []
	_t = -1.0
	if _view != null:
		_view.queue_free()
		_view = null


## Start życia zeruje pauzy Klepsydry – wtedy nie ma czego zdejmować.
func _release() -> void:
	if _held and Hourglass.is_paused_by(PAUSE):
		Hourglass.pop_pause(PAUSE)
	_held = false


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
	_view = FloorSignBanner.new()
	add_child(_view)
	_view.setup(floor_no, title)
	_t = 0.0
	if Run.is_alive:
		Hourglass.push_pause(PAUSE)
		_held = true
	if not Settings.reduce_motion:
		AudioHub.play(FloorSignBanner.SOUND)
	_place()


func _place() -> void:
	var into := clampf(_t / _in_s(), 0.0, 1.0)
	var out := clampf((_t - _in_s() - HOLD_S) / _out_s(), 0.0, 1.0)
	_view.position = Vector2(roundf((size.x - _view.size.x) * 0.5), FloorSignBanner.TOP)
	if Settings.reduce_motion:
		_view.modulate.a = into * (1.0 - out)
		return
	_view.pose(into, out)


func _in_s() -> float:
	return FADE_S if Settings.reduce_motion else FloorSignBanner.IN_S


func _out_s() -> float:
	return FADE_S if Settings.reduce_motion else FloorSignBanner.OUT_S
