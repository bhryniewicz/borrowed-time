# Proba prowadzona przez Spowiednika (M6, D-051): bez pauzy, + confessor_survival_bonus, rozstrzyga gracz.
# Takze Events.trap_hit (Q-009) przed victim_died.
extends GutTest

const World := preload("res://tests/fixtures/m2_world.gd")
const W6 := preload("res://tests/fixtures/m6_world.gd")
const EPS := 0.0001

var _order: Array = []


func before_each() -> void:
	W6.reset()
	_order.clear()
	watch_signals(Events)


func after_each() -> void:
	if Events.trap_hit.is_connected(_on_hit):
		Events.trap_hit.disconnect(_on_hit)
		Events.victim_died.disconnect(_on_died)
	W6.restore()


func _trial_with_victim(led: bool) -> void:
	assert_true(W6.build(0, World.SCALE))
	VictimSystem.spawn_victim()
	assert_true(VictimSystem.admit(0))
	if led:
		Run.nest(0).led_by = &"h_0"


func test_led_trial_does_not_pause_and_sand_flows() -> void:
	_trial_with_victim(true)
	assert_true(ResolveSystem.is_trial_led(0))
	assert_true(ResolveSystem.open_trial(0))
	assert_false(Hourglass.is_paused(), "D-051: piasek leci przy Probie Spowiednika")
	var sand := Hourglass.sand
	Hourglass._process(2.0)
	assert_lt(Hourglass.sand, sand)
	assert_signal_not_emitted(Events, "trial_resolved", "rozstrzyga gracz")
	ResolveSystem.close_trial()
	assert_false(Hourglass.is_paused())


func test_unled_trial_still_pauses() -> void:
	_trial_with_victim(false)
	assert_true(ResolveSystem.open_trial(0))
	assert_true(Hourglass.has_pause(ResolveSystem.PAUSE_TRIAL))
	ResolveSystem.close_trial()
	assert_false(Hourglass.is_paused())


func test_led_trial_chance_has_bonus() -> void:
	_trial_with_victim(false)
	var base := ResolveSystem.trial_chance(0)
	Run.nest(0).led_by = &"h_0"
	var expected := clampf(base + Run.stat(&"confessor_survival_bonus"), Run.stat(&"trial_chance_min"), Run.stat(&"trial_chance_max"))
	assert_almost_eq(ResolveSystem.trial_chance(0), expected, EPS)


func test_player_resolves_led_trial_and_led_by_clears() -> void:
	_trial_with_victim(true)
	assert_true(ResolveSystem.open_trial(0))
	Run.nest(0).cooldown = 0.0
	assert_true(ResolveSystem.pull_lever(0))
	assert_signal_emitted(Events, "trial_resolved")
	assert_eq(Run.nest(0).led_by, &"")
	ResolveSystem.close_trial()
	assert_false(Hourglass.is_paused())


func test_trap_hit_before_victim_died() -> void:
	Events.trap_hit.connect(_on_hit)
	Events.victim_died.connect(_on_died)
	assert_true(W6.build(0, World.PENDULUM))
	VictimSystem.spawn_victim()
	assert_true(VictimSystem.admit(0))
	assert_true(ResolveSystem.pull_lever(0))
	assert_signal_emitted_with_parameters(Events, "trap_hit", [0])
	assert_eq(_order, ["hit", "died"])


func _on_hit(_nest_id: int) -> void:
	_order.append("hit")


func _on_died(_victim_id: StringName, _nest_id: int) -> void:
	_order.append("died")
