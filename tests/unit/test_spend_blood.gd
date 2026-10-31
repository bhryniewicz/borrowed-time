# Q-044: Run.spend_blood – jeden punkt wydawania Krwi (blood_changed + blood_spent).
extends GutTest

const World := preload("res://tests/fixtures/m2_world.gd")


func before_each() -> void:
	World.reset_world()
	watch_signals(Events)


func after_each() -> void:
	World.restore_world()


func test_spend_ok() -> void:
	Run.blood = 10
	assert_true(Run.spend_blood(4, &"test"))
	assert_eq(Run.blood, 6)
	assert_signal_emitted_with_parameters(Events, "blood_spent", [4, &"test"])
	assert_signal_emitted_with_parameters(Events, "blood_changed", [6])


func test_refuses_when_not_enough_or_negative() -> void:
	Run.blood = 3
	assert_false(Run.spend_blood(4, &"test"))
	assert_false(Run.spend_blood(-1, &"test"))
	assert_eq(Run.blood, 3)
	assert_signal_not_emitted(Events, "blood_spent")


func test_zero_is_noop() -> void:
	Run.blood = 3
	assert_true(Run.spend_blood(0, &"test"))
	assert_signal_not_emitted(Events, "blood_spent")


func test_hinder_uses_spend_blood() -> void:
	assert_true(TrapSystem.request_build(0, World.SCALE))
	World.admit_with_sin(0, &"sloth")
	Run.blood = 20
	assert_true(ResolveSystem.trial_hinder(0))
	assert_signal_emitted_with_parameters(Events, "blood_spent", [ResolveSystem.trial_hinder_cost(), &"hinder"])
