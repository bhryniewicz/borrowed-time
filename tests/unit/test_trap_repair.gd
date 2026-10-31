# Naprawa pulapki (TrapSystem.repair, M6): intencja gracza i etapu 4 Mechanik.
extends GutTest

const World := preload("res://tests/fixtures/m2_world.gd")
const W6 := preload("res://tests/fixtures/m6_world.gd")
const EPS := 0.0001


func before_each() -> void:
	W6.reset()
	watch_signals(Events)


func after_each() -> void:
	W6.restore()


func test_repair_cost_from_ratios() -> void:
	assert_true(W6.build(0, World.PENDULUM))
	var s := DB.schematic(World.PENDULUM)
	var cost := TrapSystem.repair_cost(0)
	var ratio := Run.stat(&"repair_parts_ratio")
	for part_id: StringName in s.parts:
		assert_eq(int(cost.parts.get(part_id, 0)), floori(int(s.parts[part_id]) * ratio))
	assert_almost_eq(float(cost.sand), TrapSystem.build_cost(World.PENDULUM) * Run.stat(&"repair_sand_ratio"), EPS)
	assert_eq(TrapSystem.repair_cost(1), {})


func test_cannot_repair_working_trap() -> void:
	assert_true(W6.build(0, World.PENDULUM))
	assert_false(TrapSystem.can_repair(0))
	assert_false(TrapSystem.repair(0))


func test_repair_restores_durability_and_pays() -> void:
	assert_true(W6.build(0, World.PENDULUM))
	W6.break_trap(0)
	var cost := TrapSystem.repair_cost(0)
	for part_id: StringName in cost.parts:
		Run.add_parts(part_id, int(cost.parts[part_id]))
	var parts_before := Run.parts.duplicate()
	var sand := Hourglass.sand
	assert_true(TrapSystem.can_repair(0))
	assert_true(TrapSystem.repair(0))
	var n := Run.nest(0)
	assert_false(n.broken)
	assert_eq(n.durability, n.max_durability)
	assert_almost_eq(Hourglass.sand, sand - float(cost.sand), EPS)
	for part_id: StringName in cost.parts:
		assert_eq(Run.part_count(part_id), int(parts_before.get(part_id, 0)) - int(cost.parts[part_id]))
	assert_signal_emitted_with_parameters(Events, "trap_repaired", [0])
	assert_false(Hourglass.is_paused(), "naprawa bez pauzy")


func test_repair_needs_parts() -> void:
	assert_true(W6.build(0, World.PENDULUM))
	W6.break_trap(0)
	Run.parts = {}
	assert_false(TrapSystem.can_repair(0))
	assert_false(TrapSystem.repair(0))
	assert_true(Run.nest(0).broken)


func test_repair_cannot_end_life() -> void:
	assert_true(W6.build(0, World.PENDULUM))
	W6.break_trap(0)
	var cost := TrapSystem.repair_cost(0)
	for part_id: StringName in cost.parts:
		Run.add_parts(part_id, int(cost.parts[part_id]))
	Hourglass.add_sand(float(cost.sand) - Hourglass.sand, &"test")
	assert_false(TrapSystem.can_repair(0))
