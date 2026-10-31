extends GutTest

const World := preload("res://tests/fixtures/m2_world.gd")


func before_each() -> void:
	World.reset_world()
	watch_signals(Events)


func after_each() -> void:
	World.restore_world()


func _kill_in(nest_id: int) -> bool:
	if Run.queue.is_empty():
		VictimSystem.spawn_victim()
	if not VictimSystem.admit(nest_id):
		return false
	TrapSystem.tick(100.0)  # odnowienie
	return ResolveSystem.pull_lever(nest_id)


func test_pendulum_breaks_after_n_uses() -> void:
	# AC M2: trwalosc -> 0 -> stan "zepsuta" (sprite *Used)
	assert_true(TrapSystem.request_build(0, World.PENDULUM))
	var n := Run.nest(0)
	var uses := n.max_durability
	assert_eq(uses, DB.trap(&"pendulum").base_durability)
	for i in uses:
		assert_false(n.broken, "przed uzyciem %d" % (i + 1))
		assert_true(_kill_in(0), "uzycie %d" % (i + 1))
	assert_eq(n.durability, 0)
	assert_true(n.broken)
	assert_signal_emit_count(Events, "trap_broken", 1)
	assert_signal_emitted_with_parameters(Events, "trap_broken", [0])
	assert_eq(n.trap().sprite_used.resource_path, "res://assets/sprites/board/pendulumUsed.png")


func test_broken_trap_blocks_admit_and_pull() -> void:
	TrapSystem.request_build(0, World.TRAPDOOR)
	for i in Run.nest(0).max_durability:
		_kill_in(0)
	assert_true(Run.nest(0).broken)
	VictimSystem.spawn_victim()
	assert_false(VictimSystem.admit(0))
	assert_false(ResolveSystem.pull_lever(0))
	assert_eq(Run.queue.size(), 1, "ofiara zostaje w kolejce")


func test_cooldown_blocks_pull_until_operate_time() -> void:
	TrapSystem.request_build(0, World.PENDULUM)
	assert_true(_kill_in(0))
	var op := DB.trap(&"pendulum").operate_time
	assert_almost_eq(Run.nest(0).cooldown, op, 0.0001)
	VictimSystem.spawn_victim()
	assert_true(VictimSystem.admit(0), "wejscie mozliwe w trakcie odnowienia")
	assert_false(ResolveSystem.can_pull(0))
	TrapSystem.tick(op * 0.5)
	assert_false(ResolveSystem.pull_lever(0))
	TrapSystem.tick(op * 0.5)
	assert_true(ResolveSystem.pull_lever(0))
