extends GutTest
# StreakSystem (K2, M2 §12): +1 stopien w oknie 4 s, zero po 4 s bez zabojstwa, max 20, premia 5%/stopien.

const Recorder := preload("res://tests/fixtures/event_recorder.gd")

var rec: RefCounted = null


func before_each() -> void:
	EventBus.disable_log()
	GameAPI.max_ticks = 0
	Meta.reset()
	GameAPI.start_life({"seed": 51})
	rec = Recorder.new(["streak_changed"])


func after_each() -> void:
	rec.call(&"stop")
	GameAPI.end_life(&"test")


func test_increment_within_4s() -> void:
	var st := Run.streak
	st.on_kill()
	assert_eq(st.level, 0, "pierwsze zabojstwo serii – stopien 0")
	GameAPI.advance(DB.balance.s_to_ticks(4.0))
	st.on_kill()
	assert_eq(st.level, 1, "dokladnie 4 s – jeszcze w oknie")
	GameAPI.advance(DB.balance.s_to_ticks(1.0))
	st.on_kill()
	assert_eq(st.level, 2)
	assert_almost_eq(st.mult(), 1.10, 0.0001)
	var last: Dictionary = rec.call(&"of", "streak_changed").back()
	assert_eq(int(last["level"]), 2)
	assert_eq(last["reason"], "kill")


func test_reset_after_4s() -> void:
	var st := Run.streak
	st.on_kill()
	st.on_kill()
	st.on_kill()
	assert_eq(st.level, 2)
	GameAPI.advance(DB.balance.s_to_ticks(4.0))
	assert_eq(st.level, 2)
	GameAPI.advance(1)
	assert_eq(st.level, 0, "4 s bez zabojstwa -> ×1.00")
	assert_eq(rec.call(&"of", "streak_changed").back()["reason"], "expired")
	st.on_kill()
	assert_eq(st.level, 0, "po wygasnieciu seria od nowa")


func test_reset_frozen_in_pause() -> void:
	var st := Run.streak
	st.on_kill()
	st.on_kill()
	Hourglass.push_pause(&"build")
	GameAPI.advance(DB.balance.s_to_ticks(10.0))
	assert_eq(st.level, 1, "pauza nie wygasza Passy")
	Hourglass.pop_pause(&"build")


func test_max_20() -> void:
	var st := Run.streak
	for i in 30:
		st.on_kill()
	assert_eq(st.level, 20)
	assert_eq(st.max_reached, 20)
	assert_almost_eq(st.bonus(), 1.0, 0.0001, "+100%")


func test_bonus_mult() -> void:
	var st := Run.streak
	for i in 8:
		st.on_kill()
	assert_eq(st.level, 7)
	assert_almost_eq(st.bonus(), 0.35, 0.0001)
	assert_almost_eq(st.mult(), 1.35, 0.0001, "STREAK ×1.35")


func test_window_stat() -> void:
	Run.effects.add_mod(&"streak_window_s", &"add", -1.0, &"sacrifice:ear")
	assert_eq(Run.streak.window_ticks(), DB.balance.s_to_ticks(3.0), "Ucho: okno 3 s")
