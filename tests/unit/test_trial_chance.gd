# AC M3 #1: szansa w UI = szansa w kodzie. UI czyta ResolveSystem.trial_chance(nest_id); ta sama funkcja
# karmi rzut w pull_lever. 10 000 rzutow Rng, odchylka <= 1% od pokazanej szansy.
extends GutTest

const World := preload("res://tests/fixtures/m2_world.gd")
const EPS := 0.0001
const ROLLS := 10000


func before_each() -> void:
	World.reset_world()
	watch_signals(Events)


func after_each() -> void:
	World.restore_world()


func _build_scale(sin: StringName = &"sloth") -> void:
	assert_true(TrapSystem.request_build(0, World.SCALE))
	World.admit_with_sin(0, sin)


# Rzuca ROLLS razy przy stalych help/hinder; zwraca [szansa pokazana w UI, odsetek przezyc].
func _roll_many(schematic: StringName, sin: StringName, help: int, hinder: int) -> Array:
	assert_true(TrapSystem.request_build(0, schematic))
	var n := Run.nest(0)
	var shown := -1.0
	var survived := 0
	for i in ROLLS:
		n.victim = VictimSystem.make_victim(StringName("roll_%d" % i))
		n.victim["sin"] = sin
		n.trial_help = help
		n.trial_hinder = hinder
		n.durability = n.max_durability
		n.cooldown = 0.0
		var p := ResolveSystem.trial_chance(0)
		if shown < 0.0:
			shown = p
		assert_almost_eq(p, shown, EPS)
		var before := Run.survivors.size()
		assert_true(ResolveSystem.pull_lever(0))
		if Run.survivors.size() > before:
			survived += 1
	return [shown, float(survived) / ROLLS]


func test_ac_rolls_match_shown_chance_base() -> void:
	Rng.set_seed(42)
	var r := _roll_many(World.SCALE, &"sloth", 0, 0)
	assert_almost_eq(float(r[0]), DB.trap(&"scale").base_survival, EPS)
	assert_almost_eq(float(r[1]), float(r[0]), 0.01, "AC: 10 000 rzutow ±1%")


func test_ac_rolls_match_shown_chance_after_help() -> void:
	Rng.set_seed(43)
	var r := _roll_many(World.SCALE, &"sloth", 1, 0)
	assert_almost_eq(float(r[0]), DB.trap(&"scale").base_survival + Run.stat(&"trial_help_bonus"), EPS)
	assert_almost_eq(float(r[1]), float(r[0]), 0.01)


func test_ac_rolls_match_shown_chance_after_hinder() -> void:
	Rng.set_seed(44)
	var r := _roll_many(World.SCALE, &"sloth", 0, 1)
	assert_almost_eq(float(r[0]), DB.trap(&"scale").base_survival - Run.stat(&"trial_hinder_bonus"), EPS)
	assert_almost_eq(float(r[1]), float(r[0]), 0.01)


func test_ac_rolls_match_shown_chance_sin_match_survival() -> void:
	Rng.set_seed(45)
	var r := _roll_many(World.TRIAL_SURVIVAL, &"gluttony", 0, 0)
	var t := DB.schematic(World.TRIAL_SURVIVAL).trap
	assert_almost_eq(float(r[0]), t.base_survival + Run.stat(&"sin_match_survival"), EPS)
	assert_almost_eq(float(r[1]), float(r[0]), 0.01)


func test_chance_percent_is_rounded_chance() -> void:
	_build_scale()
	assert_eq(ResolveSystem.trial_chance_percent(0), roundi(ResolveSystem.trial_chance(0) * 100.0))


func test_chance_zero_outside_trial() -> void:
	assert_eq(ResolveSystem.trial_chance(0), 0.0, "puste gniazdo")
	TrapSystem.request_build(0, World.PENDULUM)
	assert_eq(ResolveSystem.trial_chance(0), 0.0, "Wyrok")
	assert_eq(ResolveSystem.trial_chance(9), 0.0, "poza zakresem")


func test_can_pull_is_verdict_only() -> void:
	_build_scale()
	assert_false(ResolveSystem.can_pull(0), "can_pull bez zmian z M2: tylko Wyrok")
	assert_true(ResolveSystem.can_pull_trial(0))
	assert_true(ResolveSystem.is_trial_nest(0))


func test_help_spends_sand_and_raises_chance() -> void:
	_build_scale()
	var sand := Hourglass.sand
	var base := ResolveSystem.trial_chance(0)
	assert_true(ResolveSystem.can_trial_help(0))
	assert_true(ResolveSystem.trial_help(0))
	assert_almost_eq(Hourglass.sand, sand - Run.stat(&"trial_help_cost_s"), EPS)
	assert_almost_eq(ResolveSystem.trial_chance(0), base + Run.stat(&"trial_help_bonus"), EPS)
	assert_signal_emitted_with_parameters(Events, "trial_changed", [0])


func test_help_blocked_at_max() -> void:
	_build_scale()
	Run.nest(0).trial_help = 10
	assert_almost_eq(ResolveSystem.trial_chance(0), Run.stat(&"trial_chance_max"), EPS)
	assert_false(ResolveSystem.can_trial_help(0))
	assert_false(ResolveSystem.trial_help(0))


func test_help_cannot_end_life() -> void:
	_build_scale()
	Hourglass.add_sand(-(Hourglass.sand - Run.stat(&"trial_help_cost_s")), &"test")
	assert_false(ResolveSystem.can_trial_help(0), "piasek == koszt: pomoc nie konczy zycia")
	assert_false(Hourglass.is_life_over())


func test_hinder_costs_blood_and_lowers_chance() -> void:
	_build_scale()
	assert_false(ResolveSystem.can_trial_hinder(0), "brak Krwi")
	Run.blood = 10
	var base := ResolveSystem.trial_chance(0)
	assert_true(ResolveSystem.trial_hinder(0))
	assert_eq(Run.blood, 10 - ResolveSystem.trial_hinder_cost())
	assert_almost_eq(ResolveSystem.trial_chance(0), base - Run.stat(&"trial_hinder_bonus"), EPS)


func test_hinder_blocked_at_min() -> void:
	_build_scale()
	Run.blood = 100
	Run.nest(0).trial_hinder = 10
	assert_almost_eq(ResolveSystem.trial_chance(0), Run.stat(&"trial_chance_min"), EPS)
	assert_false(ResolveSystem.can_trial_hinder(0))


func test_help_needs_victim() -> void:
	assert_true(TrapSystem.request_build(0, World.SCALE))
	assert_false(ResolveSystem.can_trial_help(0))
	assert_false(ResolveSystem.can_trial_hinder(0))
