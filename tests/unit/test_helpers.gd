# Pomocnicy (HelperSystem, M6): Kat, Spowiednik, utrzymanie, przestoj, nierownowaga.
extends GutTest

const World := preload("res://tests/fixtures/m2_world.gd")
const W6 := preload("res://tests/fixtures/m6_world.gd")
const EPS := 0.0001

var hs: Node


func before_each() -> void:
	W6.reset()
	var h := W6.helpers()
	hs = h[0]
	if h[1]:
		autofree(hs)
	hs.reset()
	watch_signals(Events)


func after_each() -> void:
	W6.restore()


func _ready_verdict(nest_id: int) -> void:
	assert_true(W6.build(nest_id, World.PENDULUM))
	if Run.queue.is_empty():
		W6.spawn()
	assert_true(VictimSystem.admit(nest_id))


func test_executioner_pulls_ready_verdict() -> void:
	_ready_verdict(0)
	var kat := W6.add_helper(hs.EXECUTIONER)
	Run.blood = 10
	hs.tick(0.01)
	assert_signal_emitted(Events, "victim_died")
	assert_signal_emitted(Events, "trap_hit")
	assert_signal_emitted_with_parameters(Events, "helper_acted", [kat, hs.ACT_PULL, 0])
	assert_false(Run.nest(0).has_victim())
	assert_gt(Run.souls, 0)


func test_executioner_waits_action_interval() -> void:
	Run.add_modifier(W6.SRC, &"start_nests", 1.0)
	Run.reset_life()
	Hourglass.start_life()
	_ready_verdict(0)
	W6.spawn()
	_ready_verdict(1)
	W6.add_helper(hs.EXECUTIONER)
	Run.blood = 10
	hs.tick(0.01)
	assert_signal_emit_count(Events, "victim_died", 1)
	hs.tick(Run.stat(&"executioner_action_s") * 0.5)
	assert_signal_emit_count(Events, "victim_died", 1, "Kat czeka executioner_action_s")
	hs.tick(Run.stat(&"executioner_action_s"))
	assert_signal_emit_count(Events, "victim_died", 2)


func test_executioner_does_not_resolve_trials() -> void:
	assert_true(W6.build(0, World.SCALE))
	W6.spawn()
	assert_true(VictimSystem.admit(0))
	W6.add_helper(hs.EXECUTIONER)
	Run.blood = 10
	hs.tick(5.0)
	assert_signal_not_emitted(Events, "trial_resolved")
	assert_true(Run.nest(0).has_victim())


func test_executioner_upkeep_blood() -> void:
	W6.add_helper(hs.EXECUTIONER)
	Run.blood = 10
	for i in 60:
		hs.tick(1.0)
	var per_min: float = hs.upkeep_per_min(hs.EXECUTIONER)
	assert_gt(per_min, 0.0)
	assert_almost_eq(float(Run.blood), 10.0 - per_min, 1.0)
	assert_signal_emitted(Events, "upkeep_paid")


func test_executioner_idle_without_blood_then_resumes() -> void:
	var kat := W6.add_helper(hs.EXECUTIONER)
	Run.blood = 0
	for i in 60:
		hs.tick(1.0)
	_ready_verdict(0)
	Run.blood = 0
	hs.tick(1.0)
	assert_eq(hs.helper_state(kat), hs.STATE_IDLE)
	assert_signal_emitted_with_parameters(Events, "helper_state_changed", [kat, hs.STATE_IDLE])
	assert_true(Run.nest(0).has_victim(), "Kat w przestoju nie dziala (D-053)")
	assert_eq(Run.helpers.size(), 1, "pomocnik nie znika")
	Run.blood = 5
	hs.tick(0.01)
	assert_eq(hs.helper_state(kat), hs.STATE_WORKING)
	hs.tick(0.01)
	assert_false(Run.nest(0).has_victim())


func test_confessor_admits_to_trial_prefers_sin_match_and_leads() -> void:
	assert_true(W6.build(0, World.SCALE))
	Run.add_modifier(W6.SRC, &"queue_size", 2.0)
	Run.queue.clear()
	W6.spawn()
	W6.spawn()
	Run.queue[0]["sin"] = &"wrath"
	Run.queue[1]["sin"] = Run.nest(0).trap().sin_bonus.id
	var matched_id: StringName = Run.queue[1].id
	var c := W6.add_helper(hs.CONFESSOR)
	hs.tick(0.01)
	assert_eq(Run.nest(0).victim_id(), matched_id)
	assert_eq(Run.nest(0).led_by, c)
	assert_true(ResolveSystem.is_trial_led(0))
	assert_signal_emitted_with_parameters(Events, "helper_acted", [c, hs.ACT_ADMIT, 0])
	assert_signal_not_emitted(Events, "trial_resolved")


func test_confessor_leads_trial_admitted_by_player() -> void:
	assert_true(W6.build(0, World.SCALE))
	W6.spawn()
	assert_true(VictimSystem.admit(0))
	var c := W6.add_helper(hs.CONFESSOR)
	hs.tick(0.01)
	assert_eq(Run.nest(0).led_by, c)
	assert_signal_emitted_with_parameters(Events, "helper_acted", [c, hs.ACT_LEAD, 0])


func test_confessor_does_not_take_open_player_trial() -> void:
	assert_true(W6.build(0, World.SCALE))
	W6.spawn()
	assert_true(VictimSystem.admit(0))
	assert_true(ResolveSystem.open_trial(0))
	W6.add_helper(hs.CONFESSOR)
	hs.tick(0.01)
	assert_eq(Run.nest(0).led_by, &"")
	ResolveSystem.close_trial()


func test_confessor_converts_survivor() -> void:
	var v := VictimSystem.make_victim(&"s_1")
	var sid := Run.add_survivor(v)
	var c := W6.add_helper(hs.CONFESSOR)
	var sand := Hourglass.sand
	hs.tick(0.01)
	assert_eq(ConversionSystem.progress(sid), 1)
	assert_almost_eq(Hourglass.sand, sand - ConversionSystem.step_cost(), EPS)
	assert_signal_emitted_with_parameters(Events, "helper_acted", [c, hs.ACT_CONVERT, -1])


func test_confessor_upkeep_sand() -> void:
	W6.add_helper(hs.CONFESSOR)
	Hourglass.add_sand(1000.0, &"test")
	var sand := Hourglass.sand
	for i in 60:
		hs.tick(1.0)
	var per_min: float = hs.upkeep_per_min(hs.CONFESSOR)
	assert_gt(per_min, 0.0)
	assert_almost_eq(Hourglass.sand, sand - per_min, 1.0)


func test_confessor_idle_in_alarm() -> void:
	assert_true(W6.build(0, World.SCALE))
	W6.spawn()
	var c := W6.add_helper(hs.CONFESSOR)
	Hourglass.add_sand(Run.stat(&"alarm_threshold") - 1.0 - Hourglass.sand, &"test")
	hs.tick(0.01)
	assert_eq(hs.helper_state(c), hs.STATE_IDLE)
	assert_false(Run.nest(0).has_victim(), "Spowiednik w alarmie nie dziala")


func test_total_upkeep() -> void:
	W6.add_helper(hs.EXECUTIONER)
	W6.add_helper(hs.EXECUTIONER)
	W6.add_helper(hs.CONFESSOR)
	var u: Dictionary = hs.total_upkeep()
	assert_almost_eq(float(u.blood), 2.0 * hs.upkeep_per_min(hs.EXECUTIONER), EPS)
	assert_almost_eq(float(u.sand), hs.upkeep_per_min(hs.CONFESSOR), EPS)


func test_upkeep_mult_stat() -> void:
	var base: float = hs.upkeep_per_min(hs.EXECUTIONER)
	Run.add_modifier(W6.SRC, &"helper_upkeep_mult", 0.0, 0.5)
	assert_almost_eq(hs.upkeep_per_min(hs.EXECUTIONER), base * 0.5, EPS)


func test_reset_clears_debt_and_idle() -> void:
	var kat := W6.add_helper(hs.EXECUTIONER)
	Run.blood = 0
	for i in 60:
		hs.tick(1.0)
	assert_eq(hs.helper_state(kat), hs.STATE_IDLE)
	hs.reset()
	assert_eq(hs.helper_state(kat), hs.STATE_WORKING, "D-054: nowe zycie z pelnym utrzymaniem")
