extends "res://tests/fixtures/legacy_test.gd"
# StreakSystem (K2, M2 §12): +1 stopien w oknie streak.window_s (dane),
# zero po oknie bez zabojstwa, max 20, premia 5%/stopien.
# W danych Passa jest wygaszona (max_level 0) – testy mechaniki wlaczaja ja nadpisaniem, test_off_in_data pilnuje 0.

const Recorder := preload("res://tests/fixtures/event_recorder.gd")

const MAX_LEVEL: int = 20

var rec: RefCounted = null


func before_each() -> void:
	EventBus.disable_log()
	GameAPI.max_ticks = 0
	Meta.reset()
	DB.balance.override("streak.max_level", MAX_LEVEL)
	GameAPI.start_life({"seed": 51})
	rec = Recorder.new(["streak_changed"])


## Okno Passy z danych (balance.json → streak.window_s), nie stala w tescie.
func _window_s() -> float:
	return float(DB.balance.get_value("streak.window_s", 0.0))


func after_each() -> void:
	rec.call(&"stop")
	GameAPI.end_life(&"test")
	DB.reset_overrides()


func test_off_in_data() -> void:
	DB.reset_overrides()
	assert_eq(int(DB.balance.get_value("streak.max_level", -1)), 0, "Passa wygaszona w danych")
	var m := Run.machines.build(&"sand_cage", true)
	for i in MAX_LEVEL:
		m.victims.append(Run.victims.make_victim(&"hardened", &"plain"))
		var o: Dictionary = Run.resolve.resolve(m)[0]
		m.victims.clear()
		assert_eq(int(o["blood"]), 20, "lup bez premii")
		assert_eq(int(o["streak_level"]), 0)
	assert_eq(Run.streak.to_json(), {"level": 0, "mult": 1.0, "bonus": 0.0, "left_s": 0.0, "max": 0})
	assert_eq(rec.call(&"count", "streak_changed"), 0, "bez zdarzen")


func test_increment_within_window() -> void:
	var st := Run.streak
	st.on_kill()
	assert_eq(st.level, 0, "pierwsze zabojstwo serii – stopien 0")
	GameAPI.advance(DB.balance.s_to_ticks(_window_s()))
	st.on_kill()
	assert_eq(st.level, 1, "dokladnie okno – jeszcze w oknie")
	GameAPI.advance(DB.balance.s_to_ticks(1.0))
	st.on_kill()
	assert_eq(st.level, 2)
	assert_almost_eq(st.mult(), 1.10, 0.0001)
	var last: Dictionary = rec.call(&"of", "streak_changed").back()
	assert_eq(int(last["level"]), 2)
	assert_eq(last["reason"], "kill")


func test_reset_after_window() -> void:
	var st := Run.streak
	st.on_kill()
	st.on_kill()
	st.on_kill()
	assert_eq(st.level, 2)
	GameAPI.advance(DB.balance.s_to_ticks(_window_s()))
	assert_eq(st.level, 2)
	GameAPI.advance(1)
	assert_eq(st.level, 0, "okno bez zabojstwa -> ×1.00")
	assert_eq(rec.call(&"of", "streak_changed").back()["reason"], "expired")
	st.on_kill()
	assert_eq(st.level, 0, "po wygasnieciu seria od nowa")


func test_reset_frozen_in_pause() -> void:
	var st := Run.streak
	st.on_kill()
	st.on_kill()
	Hourglass.push_pause(&"debug")
	GameAPI.advance(DB.balance.s_to_ticks(_window_s() * 2.0))
	assert_eq(st.level, 1, "pauza nie wygasza Passy")
	Hourglass.pop_pause(&"debug")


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
	assert_eq(Run.streak.window_ticks(), DB.balance.s_to_ticks(_window_s() - 1.0), "Ucho: okno −1 s")
