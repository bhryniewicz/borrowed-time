# Nastroj demona i dymek (DemonShop, M3).
extends GutTest

const World := preload("res://tests/fixtures/m2_world.gd")
const EPS := 0.0001


func before_each() -> void:
	World.reset_world()
	watch_signals(Events)


func after_each() -> void:
	World.restore_world()


func test_mood_clamped() -> void:
	DemonShop.shift_mood(-5.0)
	assert_almost_eq(DemonShop.mood(), -1.0, EPS)
	assert_eq(DemonShop.mood_key(), "MOOD_HUNGRY")
	DemonShop.shift_mood(10.0)
	assert_almost_eq(DemonShop.mood(), 1.0, EPS)
	assert_eq(DemonShop.mood_key(), "MOOD_INTRIGUED")
	assert_signal_emitted_with_parameters(Events, "demon_mood_changed", [1.0])


func test_reset_life_resets_mood() -> void:
	DemonShop.shift_mood(0.5)
	Run.reset_life()
	assert_eq(Run.demon_mood, 0.0)
	assert_eq(DemonShop.mood_key(), "")


func test_lines_exist_for_events() -> void:
	for ev: StringName in [DemonShop.SAY_KILL, DemonShop.SAY_SPARE, DemonShop.SAY_SIN_MATCH, DemonShop.SAY_CONVERT]:
		assert_gt(DemonShop.line_count(ev), 0, "kwestie DEMON_%s_n w strings.csv" % String(ev).to_upper())


func test_say_emits_line_key() -> void:
	assert_true(DemonShop.say(DemonShop.SAY_KILL))
	var params: Array = get_signal_parameters(Events, "demon_spoke")
	assert_string_starts_with(String(params[0]), "DEMON_KILL_")
	assert_false(DemonShop.say(&"no_such_event"))


func test_say_deterministic_with_seed() -> void:
	Rng.set_seed(5)
	DemonShop.say(DemonShop.SAY_SPARE)
	var a: String = get_signal_parameters(Events, "demon_spoke")[0]
	Rng.set_seed(5)
	DemonShop.say(DemonShop.SAY_SPARE)
	assert_eq(get_signal_parameters(Events, "demon_spoke")[0], a)


func test_sin_match_verdict_says_sin_match() -> void:
	var t := DB.trap(&"pendulum")
	TrapSystem.request_build(0, World.PENDULUM)
	World.admit_with_sin(0, t.sin_bonus.id)
	ResolveSystem.pull_lever(0)
	assert_string_starts_with(String(get_signal_parameters(Events, "demon_spoke")[0]), "DEMON_SIN_MATCH_")
