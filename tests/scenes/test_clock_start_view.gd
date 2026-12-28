# Czas piętra na środku ekranu → licznik (scripts/ui/clock_start.gd): zegar rusza dopiero po lądowaniu.
extends GutTest

const FLOW := preload("res://tests/fixtures/phase_flow.gd")
const CELLAR := preload("res://scenes/cellar/cellar.tscn")
const VIEW := preload("res://scripts/ui/clock_start.gd")
const HUB := preload("res://scripts/ui/transitions/_hub.gd")
const STEP := 0.05

var _view: VIEW
var _niche: HourglassNiche
var _hub: HUB


func before_each() -> void:
	Settings.persist = false
	Settings.reduce_motion = false
	GameAPI.clock_ui = true
	var cellar := CELLAR.instantiate()
	add_child_autofree(cellar)
	cellar.size = Vector2(1920, 1080)
	_view = cellar.find_child("ClockStart", true, false) as VIEW
	_niche = cellar.find_child("HourglassNiche", true, false) as HourglassNiche
	_hub = cellar.find_child("Transitions", true, false) as HUB


func after_each() -> void:
	FLOW.stop()
	GameAPI.clock_ui = false
	Settings.reduce_motion = false


func _run(s: float) -> void:
	for i in ceili(s / STEP):
		_view._process(STEP)


func _seconds() -> float:
	return float(DB.balance.get_value("ui.clock_start.seconds"))


func _held() -> bool:
	return Hourglass.is_paused_by(Hourglass.PAUSE_CLOCK_START)


func _begin() -> void:
	FLOW.start()
	GameAPI.advance(1)


func test_shows_flies_and_starts_the_clock() -> void:
	_begin()
	_run(STEP * 2.0)
	assert_true(_view.visible)
	assert_eq(_view._text, Hourglass.format_mmss(Run.phase.floor_time_ticks))
	assert_eq(_view.flight(), 0.0)
	assert_false(_niche._type.visible, "tabliczka czeka na czas")
	_run(_seconds() - STEP * 4.0)
	assert_gt(_view.flight(), 0.5)
	assert_true(_held())
	_run(STEP * 5.0)
	assert_false(_view.active() or _view.visible)
	assert_false(_held())
	assert_true(_niche._type.visible)
	assert_gte(_niche._land_t, 0.0, "błysk")
	assert_eq(Run.sand_ticks, Run.phase.floor_time_ticks)
	_niche._process(0.2)
	assert_lt(_niche._land_t, 0.0)


## 28.12.2026: dźwięk tylko, gdy czas staje na środku – lot i lądowanie w panelu są ciche.
func test_sounds_only_in_the_middle() -> void:
	var hub := AudioHub.new()
	add_child_autofree(hub)
	_begin()
	_run(STEP * 2.0)
	assert_eq(hub.last_ids.count(VIEW.SOUND), 1)
	hub._last_ms.clear()  # bez throttlingu – drugi dźwięk byłby policzony
	var before := hub.played
	_run(_seconds() + STEP)
	assert_false(_view.active())
	assert_gte(_niche._land_t, 0.0)
	assert_eq(hub.played, before)


func test_path_ends_on_the_plate_below_the_route() -> void:
	_begin()
	var plate := _view._target()
	assert_almost_eq(_view.digits_at(1.0), plate.get_center(), Vector2(0.5, 0.5))
	var route_bottom := 100.0
	for i in 21:
		assert_gt(_view.digits_at(i / 20.0).y - VIEW.BIG * HourglassNiche.TYPE_SIZE * 0.5, route_bottom)


func test_waits_for_the_plate_and_the_menu() -> void:
	_begin()
	_hub.title.play({"to_depth": 2, "name": "UI_CIRCLE_TITLE_2", "seconds": 1.0})
	_run(1.0)
	assert_eq(_view._t, 0.0)
	assert_false(_view.visible)
	_hub.title.drop()
	_run(0.3)
	assert_true(_view.visible)
	var t := _view._t
	assert_true(FLOW.act(&"open_menu"))
	_run(1.0)
	assert_eq(_view._t, t)
	assert_true(FLOW.act(&"resume"))
	_run(_seconds() + STEP)
	assert_false(_held())


func test_reduced_motion_does_not_fly() -> void:
	Settings.reduce_motion = true
	_begin()
	_run(_seconds() - STEP * 2.0)
	assert_eq(_view.flight(), 0.0)
	assert_true(_niche._type.visible)
	_run(STEP * 3.0)
	assert_false(_view.active() or _held())
	assert_lt(_niche._land_t, 0.0)


func test_wave_guard_and_end_hide_it() -> void:
	_begin()
	_run(0.3)
	assert_true(FLOW.act(PhaseSystem.ACTION_START_WAVE))
	assert_false(_view.active())
	assert_true(_niche._type.visible)
	FLOW.stop()
	_begin()
	assert_true(_view.active())
	GameAPI.end_life(&"test")
	assert_false(_view.active())


func test_next_floor() -> void:
	FLOW.start()
	assert_true(FLOW.until(PhaseSystem.OFFER))
	assert_true(FLOW.act(&"descend_floor"))
	GameAPI.advance(1)
	assert_true(_view.active())
	_hub.title.drop()
	_run(_seconds() + STEP * 2.0)
	assert_false(_held())
	assert_eq(Run.sand_ticks, Run.phase.floor_time_ticks)
