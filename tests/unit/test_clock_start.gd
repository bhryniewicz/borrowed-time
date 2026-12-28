extends GutTest
# Start zegara pietra (FloorClock, pole PhaseSystem.clock): pauza od wejscia na pietro do konca animacji czasu, hak UI,
# bezpiecznik, samouczek, zapis; bez ekranu nic nie czeka.

const Flow := preload("res://tests/fixtures/phase_flow.gd")
const Recorder := preload("res://tests/fixtures/event_recorder.gd")
const FloorClock := preload("res://scripts/systems/floor_clock.gd")
const HOLD := {"phase.transitions.floor.pauses_sand": true}
const READY := "floor_clock_ready"
const STARTED := "floor_clock_started"

var rec: RefCounted


func before_each() -> void:
	GameAPI.clock_ui = true
	rec = Recorder.new([READY, STARTED])


func after_each() -> void:
	rec.call(&"stop")
	Flow.stop()
	GameAPI.clock_ui = false
	GameAPI.tutorial_ui = false


func _of(n: String) -> Array:
	return rec.call(&"of", n)


func _held() -> bool:
	return Hourglass.is_paused_by(Hourglass.PAUSE_CLOCK_START)


func _guard_ticks() -> int:
	return DB.balance.s_to_ticks(FloorClock.seconds() + FloorClock.guard_s())


func test_ui_hook_starts_the_clock() -> void:
	Flow.start()
	var full := Run.phase.floor_time_ticks
	assert_true(_held())
	assert_false(Flow.act(FloorClock.ACTION_START), "przed floor_clock_ready akcji nie ma")
	GameAPI.advance(1)
	assert_eq(_of(READY), [{"depth": 1, "time_s": DB.balance.ticks_to_s(full), "seconds": FloorClock.seconds()}])
	GameAPI.advance(DB.balance.s_to_ticks(FloorClock.seconds()))
	assert_eq(Run.sand_ticks, full, "animacja nie zjada czasu")
	assert_true(Flow.act(FloorClock.ACTION_START))
	assert_false(Hourglass.is_paused())
	assert_eq(str(_of(STARTED)[0]["by"]), FloorClock.BY_UI)
	assert_false(Flow.act(FloorClock.ACTION_START), "drugi raz nic nie robi")
	GameAPI.advance(1)
	assert_eq(Run.sand_ticks, full - 1)


## Z czekaniem na PLAY (domyslne dane): po pokazie licznik stoi na pelnym czasie az do startu fali.
func test_show_then_play_loses_no_time() -> void:
	Flow.start({"phase.clock.runs_in_prep": false})
	var full := Run.phase.floor_time_ticks
	GameAPI.advance(DB.balance.s_to_ticks(FloorClock.seconds()))
	assert_true(Flow.act(FloorClock.ACTION_START))
	assert_true(Hourglass.is_paused_by(Hourglass.PAUSE_WAVE_READY))
	GameAPI.advance(200)
	assert_eq(Run.sand_ticks, full)
	assert_true(Flow.act(PhaseSystem.ACTION_START_WAVE))
	GameAPI.advance(1)
	assert_eq(Run.sand_ticks, full - 1)


func test_guard_starts_without_the_ui() -> void:
	Flow.start()
	GameAPI.advance(_guard_ticks())
	assert_true(_held())
	GameAPI.advance(1)
	assert_false(Hourglass.is_paused())
	assert_eq(str(_of(STARTED)[0]["by"]), FloorClock.BY_TIMEOUT)
	assert_eq(Run.sand_ticks, Run.phase.floor_time_ticks)


## Plansza, menu i kazda inna pauza: animacja i bezpiecznik czekaja na swoja kolej.
func test_waits_for_other_pauses() -> void:
	Flow.start()
	Hourglass.push_pause(Hourglass.PAUSE_TRANSITION)
	GameAPI.advance(_guard_ticks() * 2)
	assert_eq(_of(READY).size(), 0)
	Hourglass.pop_pause(Hourglass.PAUSE_TRANSITION)
	GameAPI.advance(1)
	assert_eq(_of(READY).size(), 1)
	assert_true(Flow.act(&"open_menu"))
	GameAPI.advance(_guard_ticks() * 2)
	assert_true(_held())
	assert_true(Flow.act(&"resume"))
	assert_true(Flow.act(FloorClock.ACTION_START))
	assert_eq(_of(READY).size(), 1)


func test_next_floor_waits_too() -> void:
	Flow.start(HOLD)
	assert_true(Flow.until(PhaseSystem.OFFER))
	assert_true(Flow.act(&"descend_floor"))
	var full := Run.phase.floor_time_ticks
	assert_true(_held())
	GameAPI.advance(Run.phase.moves.left_ticks)
	assert_eq(_of(READY).size(), 0, "plansza jeszcze stoi")
	GameAPI.advance(1)
	assert_eq(int(_of(READY)[0]["depth"]), 2)
	GameAPI.advance(_guard_ticks())
	assert_false(Hourglass.is_paused())
	assert_eq(Run.sand_ticks, full)


func test_wave_releases_the_clock() -> void:
	Flow.start()
	assert_true(Flow.act(PhaseSystem.ACTION_START_WAVE))
	assert_false(Hourglass.is_paused())
	assert_eq(str(_of(STARTED)[0]["by"]), FloorClock.BY_WAVE)


## Punkty szkolenia trzymaja piasek az do fali – czas pokazuje sie przed rozmowa, a piasek stoi dalej.
func test_shown_before_the_tutorial_talks() -> void:
	Flow.stop()
	GameAPI.tutorial_ui = true
	GameAPI.enter_main_menu()
	assert_true(Flow.act(&"next_life"))
	assert_true(Flow.act(&"tutorial_start"))
	GameAPI.advance(1)
	assert_eq(_of(READY).size(), 1)
	assert_true(Flow.act(FloorClock.ACTION_START))
	assert_false(_held())
	assert_true(Hourglass.is_paused_by(Hourglass.PAUSE_TUTORIAL))
	GameAPI.advance(20)
	assert_eq(Run.sand_ticks, Run.phase.floor_time_ticks)


func test_save_replays_the_animation() -> void:
	Flow.start()
	GameAPI.advance(1)
	assert_eq(GameAPI.run_save_block(), &"")
	var copy: Dictionary = JSON.parse_string(JSON.stringify(Save.run_to_dict()))
	assert_true(bool(GameAPI.resume_from_save(copy)["ok"]))
	GameAPI.advance(1)
	assert_eq(_of(READY).size(), 2)
	copy = JSON.parse_string(JSON.stringify(Save.run_to_dict()))
	GameAPI.clock_ui = false
	assert_true(bool(GameAPI.resume_from_save(copy)["ok"]))
	GameAPI.advance(1)
	assert_false(Hourglass.is_paused(), "bez ekranu zapis nie wisi")


func test_no_screen_or_switched_off_does_not_wait() -> void:
	Flow.start({"ui.clock_start.enabled": false})
	assert_false(Hourglass.is_paused())
	Flow.stop()
	GameAPI.clock_ui = false
	Flow.start()
	assert_false(Hourglass.is_paused())
	GameAPI.advance(20)
	assert_eq(Run.sand_ticks, Run.phase.floor_time_ticks - 20)
	assert_eq(_of(READY).size() + _of(STARTED).size(), 0)


func test_life_end_drops_the_pause() -> void:
	Flow.start()
	GameAPI.end_life(&"test")
	assert_false(_held())
	assert_eq(_of(STARTED).size(), 0)
