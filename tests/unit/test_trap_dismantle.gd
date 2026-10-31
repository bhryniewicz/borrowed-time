extends GutTest

const World := preload("res://tests/fixtures/m2_world.gd")


func before_each() -> void:
	World.reset_world()
	watch_signals(Events)


func after_each() -> void:
	World.restore_world()


func test_dismantle_refunds_ceil_ratio() -> void:
	# P-020: Wahadlo 2 chain + 1 spring; ratio 0.5 -> zwrot ceili: 1 chain + 1 spring
	TrapSystem.request_build(0, World.PENDULUM)
	assert_eq(TrapSystem.dismantle_refund(0), {&"chain": 1, &"rusty_spring": 1})
	assert_true(TrapSystem.dismantle(0))
	assert_eq(Run.part_count(&"chain"), 3)
	assert_eq(Run.part_count(&"rusty_spring"), 1)
	assert_false(Run.nest(0).has_trap())
	assert_signal_emitted_with_parameters(Events, "trap_dismantled", [0, {&"chain": 1, &"rusty_spring": 1}])


func test_dismantle_trapdoor_rounds_up() -> void:
	# P-020: Zapadnia 3 chain; ratio 0.5 -> ceili(1.5) = 2
	TrapSystem.request_build(0, World.TRAPDOOR)
	assert_eq(TrapSystem.dismantle_refund(0), {&"chain": 2})


func test_dismantle_broken_trap_frees_nest() -> void:
	TrapSystem.request_build(0, World.TRAPDOOR)
	var n := Run.nest(0)
	for i in n.max_durability:
		VictimSystem.spawn_victim()
		VictimSystem.admit(0)
		TrapSystem.tick(100.0)
		ResolveSystem.pull_lever(0)
	assert_true(n.broken)
	assert_true(TrapSystem.dismantle(0))
	assert_false(n.broken)
	assert_eq(Run.part_count(&"chain"), 1 + 2, "4-3 zostalo 1, zwrot ceili(3*0.5)=2")
	assert_true(TrapSystem.can_build(0, World.PENDULUM), "2 chain + 1 spring wystarcza na Wahadlo")


func test_cannot_dismantle_with_victim_or_empty() -> void:
	assert_false(TrapSystem.dismantle(0), "puste gniazdo")
	TrapSystem.request_build(0, World.PENDULUM)
	VictimSystem.spawn_victim()
	VictimSystem.admit(0)
	assert_false(TrapSystem.dismantle(0))
	assert_true(Run.nest(0).has_trap())


func test_refund_ratio_stat() -> void:
	Run.add_modifier(&"test", &"refund_ratio", 0.5)
	TrapSystem.request_build(0, World.PENDULUM)
	assert_eq(TrapSystem.dismantle_refund(0), {&"chain": 2, &"rusty_spring": 1})


func test_build_dismantle_loop_not_free() -> void:
	# Q3: petla budowa-rozbiorka traci czesci
	var before := Run.part_count(&"chain") + Run.part_count(&"rusty_spring")
	TrapSystem.request_build(0, World.PENDULUM)
	TrapSystem.dismantle(0)
	assert_lt(Run.part_count(&"chain") + Run.part_count(&"rusty_spring"), before)
