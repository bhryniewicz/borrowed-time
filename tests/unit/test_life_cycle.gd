extends GutTest
# Sekwencja nowego zycia (LifeSystem.start_new_life) i okno Budowy przy koncu/nowym zyciu.

const World := preload("res://tests/fixtures/m2_world.gd")


func before_each() -> void:
	World.reset_world()
	watch_signals(Events)


func after_each() -> void:
	World.restore_world()


func test_life_ended_during_open_build_closes_build() -> void:
	assert_true(TrapSystem.open_build(0))
	assert_true(Hourglass.has_pause(TrapSystem.PAUSE_BUILD))
	# wydatek calego piasku konczy zycie takze w pauzie
	assert_true(Hourglass.spend_sand(Hourglass.sand, &"test"))
	assert_true(Hourglass.is_life_over())
	assert_signal_emitted(Events, "life_ended")
	assert_false(TrapSystem.is_build_open())
	assert_false(Hourglass.has_pause(TrapSystem.PAUSE_BUILD))
	assert_signal_emitted(Events, "build_closed")


func test_new_life_clears_build_pause() -> void:
	assert_true(TrapSystem.open_build(0))
	LifeSystem.start_new_life()
	assert_false(TrapSystem.is_build_open())
	assert_eq(TrapSystem.build_nest, -1)
	assert_false(Hourglass.has_pause(TrapSystem.PAUSE_BUILD))
	assert_false(Hourglass.is_paused())
	assert_signal_emitted(Events, "build_closed")


func test_new_life_removes_stray_build_pause() -> void:
	Hourglass.push_pause(TrapSystem.PAUSE_BUILD)
	LifeSystem.start_new_life()
	assert_false(Hourglass.has_pause(TrapSystem.PAUSE_BUILD))
	assert_signal_not_emitted(Events, "build_closed", "okno nie bylo otwarte")


func test_new_life_full_sequence_then_life_started() -> void:
	TrapSystem.request_build(0, World.PENDULUM)
	Run.souls = 5
	Hourglass.spend_sand(Hourglass.sand, &"test")
	assert_true(Hourglass.is_life_over())
	LifeSystem.start_new_life()
	assert_false(Hourglass.is_life_over())
	assert_almost_eq(Hourglass.sand, Run.stat(&"start_sand"), 0.0001)
	assert_eq(Run.souls, 0)
	assert_false(Run.nest(0).has_trap())
	assert_eq(Run.queue.size(), 1, "pierwsza ofiara od razu")
	assert_signal_emit_count(Events, "life_started", 1)


func test_life_started_after_victim_spawn() -> void:
	var seen := []
	var on_start := func() -> void: seen.append(Run.queue.size())
	Events.life_started.connect(on_start)
	LifeSystem.start_new_life()
	Events.life_started.disconnect(on_start)
	assert_eq(seen, [1], "life_started po VictimSystem.start_life")
