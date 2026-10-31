# AC M3 #2: dopasowanie grzechu daje +50% Krwi albo +20% przezycia wg danych
# (TrapDef.sin_bonus / sin_match_kind + Balance.sin_match_*), oczekiwania liczone z danych.
extends GutTest

const World := preload("res://tests/fixtures/m2_world.gd")
const EPS := 0.0001


func before_each() -> void:
	World.reset_world()
	watch_signals(Events)


func after_each() -> void:
	World.restore_world()


func _blood_with_match(t: TrapDef) -> int:
	return roundi(t.blood_yield * (1.0 + Run.stat(&"sin_match_blood")))


func test_data_sin_bonus_set() -> void:
	assert_eq(DB.trap(&"scale").sin_bonus.id, &"gluttony")
	assert_eq(DB.trap(&"scale").sin_match_kind, TrapDef.SinMatch.BLOOD)
	assert_not_null(DB.trap(&"pendulum").sin_bonus)
	assert_not_null(DB.trap(&"trapdoor").sin_bonus)
	assert_almost_eq(Run.stat(&"sin_match_blood"), Run.balance.sin_match_blood, EPS)
	assert_almost_eq(Run.stat(&"sin_match_survival"), Run.balance.sin_match_survival, EPS)


func test_verdict_sin_match_gives_more_blood() -> void:
	var t := DB.trap(&"pendulum")
	TrapSystem.request_build(0, World.PENDULUM)
	World.admit_with_sin(0, t.sin_bonus.id)
	assert_true(ResolveSystem.is_sin_match(0))
	assert_eq(int(ResolveSystem.verdict_yield(0).blood), _blood_with_match(t))
	assert_true(ResolveSystem.pull_lever(0))
	assert_eq(Run.blood, _blood_with_match(t))
	assert_eq(Run.souls, t.soul_yield, "SIN MATCH nie zmienia Dusz")


func test_verdict_without_match_base_blood() -> void:
	var t := DB.trap(&"pendulum")
	TrapSystem.request_build(0, World.PENDULUM)
	World.admit_with_sin(0, &"sloth")
	assert_false(ResolveSystem.is_sin_match(0))
	ResolveSystem.pull_lever(0)
	assert_eq(Run.blood, t.blood_yield)


func test_trial_blood_match_on_death_not_chance() -> void:
	var t := DB.trap(&"scale")
	TrapSystem.request_build(0, World.SCALE)
	World.admit_with_sin(0, &"gluttony")
	assert_true(ResolveSystem.is_sin_match(0))
	assert_almost_eq(ResolveSystem.trial_chance(0), t.base_survival, EPS, "typ BLOOD nie rusza szansy")
	assert_eq(int(ResolveSystem.trial_outcomes(0).dies.blood), _blood_with_match(t))


func test_trial_survival_match_raises_chance() -> void:
	var t := DB.schematic(World.TRIAL_SURVIVAL).trap
	TrapSystem.request_build(0, World.TRIAL_SURVIVAL)
	World.admit_with_sin(0, t.sin_bonus.id)
	assert_almost_eq(ResolveSystem.trial_chance(0), t.base_survival + Run.stat(&"sin_match_survival"), EPS)
	assert_eq(int(ResolveSystem.verdict_yield(0).blood), t.blood_yield, "typ SURVIVAL nie daje Krwi")


func test_trial_survival_no_match_base_chance() -> void:
	var t := DB.schematic(World.TRIAL_SURVIVAL).trap
	TrapSystem.request_build(0, World.TRIAL_SURVIVAL)
	World.admit_with_sin(0, &"wrath")
	assert_almost_eq(ResolveSystem.trial_chance(0), t.base_survival, EPS)


func test_sin_match_values_come_from_balance_stat() -> void:
	Run.add_modifier(&"test", &"sin_match_blood", 0.5)
	var t := DB.trap(&"pendulum")
	TrapSystem.request_build(0, World.PENDULUM)
	World.admit_with_sin(0, t.sin_bonus.id)
	assert_eq(int(ResolveSystem.verdict_yield(0).blood), roundi(t.blood_yield * (1.0 + Run.balance.sin_match_blood + 0.5)))
	Run.add_modifier(&"test", &"sin_match_survival", 0.1)
	var ts := DB.schematic(World.TRIAL_SURVIVAL).trap
	TrapSystem.request_build(1, World.TRIAL_SURVIVAL)
	World.admit_with_sin(1, ts.sin_bonus.id)
	assert_almost_eq(ResolveSystem.trial_chance(1), ts.base_survival + Run.balance.sin_match_survival + 0.1, EPS)


func test_would_sin_match_preview() -> void:
	TrapSystem.request_build(0, World.SCALE)
	assert_true(ResolveSystem.would_sin_match(0, {"sin": &"gluttony"}))
	assert_false(ResolveSystem.would_sin_match(0, {"sin": &"lust"}))
	assert_false(ResolveSystem.would_sin_match(1, {"sin": &"gluttony"}), "puste gniazdo")
	assert_eq(ResolveSystem.sin_of(0), &"")
