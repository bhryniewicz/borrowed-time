# Przycisk „ROZPOCZNIJ CZYSZCZENIE” pod paskiem trasy (scripts/ui/route/start_button.gd): widać go, gdy jest co zacząć,
# klik i Enter startują falę akcją z kontraktu, w walce i na przystankach go nie ma, a decyzja na ekranie go gasi.
extends GutTest

const FLOW := preload("res://tests/fixtures/phase_flow.gd")
const CELLAR := preload("res://scenes/cellar/cellar.tscn")
const PLANS := [[{"kind": "wave", "count": 1}, {"kind": "horde", "count": 1}],
	[{"kind": "horde", "count": 1}]]

var _cellar: Control
var _hud: PhaseHud
var _start: StartButton
var _niche: HourglassNiche


func before_each() -> void:
	Settings.persist = false
	Settings.reduce_motion = true
	TranslationServer.set_locale("en")
	_cellar = CELLAR.instantiate()
	add_child_autofree(_cellar)
	_hud = _cellar.find_child("PhaseHud", true, false) as PhaseHud
	_start = StartButton.of(self)
	_niche = _cellar.find_children("*", "HourglassNiche", true, false)[0] as HourglassNiche


func after_each() -> void:
	FLOW.stop()
	Settings.reduce_motion = false


func _begin(runs_in_prep := false) -> void:
	FLOW.start({"phase.clock.runs_in_prep": runs_in_prep, "phase.route.shop_every_floors": 0}, PLANS)
	_step()


func _step() -> void:
	_hud.sign_view.clear()
	_hud.sync(Run.snapshot(), 1.0)


func _enter() -> void:
	var e := InputEventKey.new()
	e.keycode = KEY_ENTER
	e.pressed = true
	_hud._unhandled_input(e)


func test_one_button_and_nothing_by_the_clock() -> void:
	assert_eq(_start, _hud.start_button)
	assert_eq(_cellar.find_children("PlayButton", "", true, false).size(), 0)
	assert_eq(_cellar.find_children("WantedSign", "", true, false)[0].get_parent(), _start, "znak listów przy przycisku")


func test_hidden_without_a_life() -> void:
	GameAPI.end_life(&"test")
	_step()
	assert_false(_start.is_visible_in_tree())


func test_waits_centred_right_under_the_route_bar() -> void:
	_begin()
	assert_true(_start.ready_to_press())
	assert_eq(_start.text, "START CLEANING")
	assert_almost_eq(_start.position.x + _start.size.x * 0.5, _hud.size.x * 0.5, 1.0)
	assert_eq(_start.position.y, _hud.route_keep() + PhaseHud.START_GAP)
	assert_lte(_start.position.y + _start.size.y, _hud.start_keep())
	assert_eq(_hud.top_keep(), _hud.start_keep(), "dymki i zapłata wiszą niżej")


func test_click_starts_the_wave_and_hides() -> void:
	_begin()
	_start.pressed.emit()
	assert_eq(Run.phase.phase, PhaseSystem.WAVE)
	_step()
	assert_false(_start.visible)


func test_enter_and_click_start_the_horde() -> void:
	_begin()
	_enter()
	assert_eq(Run.phase.phase, PhaseSystem.WAVE)
	assert_true(FLOW.until(PhaseSystem.HORDE_READY))
	_step()
	assert_true(_start.ready_to_press())
	assert_string_contains(_start.tooltip_text, tr("UI_PLAY_HORDE").format({"count": 1}))
	_start.pressed.emit()
	assert_eq(Run.phase.phase, PhaseSystem.HORDE)


func test_tooltip_says_what_starts() -> void:
	_begin()
	assert_eq(_start.tooltip_text, tr("UI_PLAY_WAVE").format({"n": 1, "of": 2, "count": 1}))
	_start._play = {"next": {"kind": "boss", "entry": "main", "wave": 1, "waves": 1, "count": 4}}
	assert_eq(_start.tip(), tr("UI_PLAY_BOSS").format({"count": 4}))


## Wyjście z sali i ze Sklepu to klik w pasek trasy, nie ten przycisk.
func test_no_button_on_the_way_to_the_next_room() -> void:
	FLOW.start({"phase.clock.runs_in_prep": false}, [[{"kind": "wave", "count": 1}, {"kind": "horde", "count": 1}]])
	for phase: StringName in [PhaseSystem.CLEARED, PhaseSystem.SHOP]:
		assert_true(FLOW.until(phase), phase)
		_step()
		assert_false(_start.visible, phase)


func test_menu_blocks_the_button() -> void:
	_begin()
	assert_true(FLOW.act(&"open_menu"))
	_step()
	assert_true(_start.visible)
	assert_true(_start.disabled)
	assert_string_contains(_start.tooltip_text, tr("UI_PLAY_NOT_NOW"))
	_enter()
	assert_eq(Run.phase.phase, PhaseSystem.PREP_START)


func test_works_with_the_clock_running_in_prep() -> void:
	_begin(true)
	assert_false(Hourglass.is_paused())
	assert_eq(_niche._timer.modulate, Color.WHITE)
	_start.pressed.emit()
	assert_eq(Run.phase.phase, PhaseSystem.WAVE)


## Jeden licznik (autor 28.12.2026): czekanie na start i menu to ten sam czas, tylko przygaszony.
func test_standing_clock_is_the_same_clock_only_dimmed() -> void:
	_begin()
	while Hourglass.is_paused_by(Hourglass.PAUSE_CLOCK_START):
		Hourglass.pop_pause(Hourglass.PAUSE_CLOCK_START)
	_niche.refresh()
	var ink := _niche._timer.get_theme_color(&"font_color")
	var dim := _niche._timer.modulate
	assert_lt(dim.v, 1.0, "przed startem stoi")
	_start.pressed.emit()
	_niche.refresh()
	assert_eq(_niche._timer.modulate, Color.WHITE, "w fali leci")
	assert_eq(_niche._timer.get_theme_color(&"font_color"), ink, "ten sam kolor")
	assert_true(FLOW.act(&"open_menu"))
	assert_eq(_niche._timer.modulate, dim, "menu: tak samo jak przed startem")
	assert_eq(_niche._timer.text, Hourglass.format_mmss(Run.sand_ticks))


## Listy gończe czekające na falę: ikona i liczba tuż obok przycisku, tylko gdy są.
func test_waiting_letters_stand_beside_the_button() -> void:
	_begin()
	var s := _start.letters
	s._process(0.0)
	assert_false(s.visible)
	Run.phase.wanted.add(2)
	s._process(0.0)
	assert_true(s.is_visible_in_tree())
	assert_string_contains(s._get_tooltip(Vector2.ZERO), "2")
	assert_almost_eq(s.position.x, _start.size.x + StartButton.SIGN_GAP, 0.5)
	Run.phase.wanted.waiting = 0
	s._process(0.0)
	assert_false(s.visible)
