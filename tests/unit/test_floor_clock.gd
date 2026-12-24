extends GutTest
# Zegar pietra: los z phase.floor_time_s (strumien Rng phase), stat floor_time_mult, nowy los na kazdym pietrze.

const Flow := preload("res://tests/fixtures/phase_flow.gd")
const LIVES := 40


func after_each() -> void:
	Flow.stop()


func _sand_for(life_seed: int, overrides: Dictionary = {}) -> int:
	Flow.start(overrides, Flow.PLANS, life_seed)
	assert_eq(Run.sand_ticks, Run.phase.floor_time_ticks)
	return Run.sand_ticks


func test_time_in_range_and_varies() -> void:
	var lo := DB.balance.s_to_ticks(float(DB.balance.get_value("phase.floor_time_s.min")))
	var hi := DB.balance.s_to_ticks(float(DB.balance.get_value("phase.floor_time_s.max")))
	var seen := {}
	for i in LIVES:
		var t := _sand_for(i + 1)
		assert_between(t, lo, hi)
		seen[t] = true
	assert_gt(seen.size(), 10, "czas jest losowy")


func test_same_seed_same_time() -> void:
	assert_eq(_sand_for(5), _sand_for(5))


func test_mult_stat_and_new_roll_on_descend() -> void:
	Flow.start({"phase.floor_time_s.min": 100, "phase.floor_time_s.max": 100})
	assert_eq(Run.sand_ticks, DB.balance.s_to_ticks(100.0))
	Run.effects.add_mod(&"floor_time_mult", &"mult", 1.5, &"perk:test")
	assert_true(Flow.until(PhaseSystem.OFFER))
	assert_true(Flow.act(&"descend_floor"))
	assert_eq(Run.sand_ticks, DB.balance.s_to_ticks(150.0), "reszta z poprzedniego pietra przepada")


func test_offer_stops_clock() -> void:
	Flow.start()
	assert_true(Flow.until(PhaseSystem.OFFER))
	var sand := Run.sand_ticks
	GameAPI.advance(200)
	assert_eq(Run.sand_ticks, sand)
	Flow.act(&"stay_floor")
	GameAPI.advance(20)
	assert_lt(Run.sand_ticks, sand)


func test_offer_flows_when_switched_off() -> void:
	Flow.start({"phase.decision_pauses": false})
	assert_true(Flow.until(PhaseSystem.OFFER))
	assert_false(Hourglass.is_paused())
	GameAPI.advance(Run.sand_ticks * 2)
	assert_eq(Run.end_reason, &"sand_out")


func test_sand_out_loses() -> void:
	Flow.start({"phase.floor_time_s.min": 5, "phase.floor_time_s.max": 5})
	GameAPI.advance(DB.balance.s_to_ticks(20.0))
	assert_eq(Run.end_reason, &"sand_out")
	assert_eq(str(GameAPI.last_summary["outcome"]), LevelSystem.OUTCOME_FAILED)
