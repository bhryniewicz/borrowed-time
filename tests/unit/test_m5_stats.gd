extends GutTest
# Nowe staty M5 uzywane przez systemy: sin_preview_count, helpers_kept, curse_weight_mult, build_cost_mult.

const M5 := preload("res://tests/fixtures/m5_world.gd")
const M4 := preload("res://tests/fixtures/m4_cards.gd")


func before_each() -> void:
	M5.reset()


func after_each() -> void:
	M5.restore()


func test_no_preview_by_default() -> void:
	assert_eq(VictimSystem.upcoming_sins().size(), 0)


func test_sin_preview_matches_next_victims() -> void:
	Run.add_modifier(&"test", &"sin_preview_count", 3.0)
	VictimSystem.start_life()
	var preview := VictimSystem.upcoming_sins()
	assert_eq(preview.size(), 3)
	Run.queue.clear()
	assert_true(VictimSystem.spawn_victim())
	assert_eq(Run.queue.back().sin, preview[0])
	assert_eq(VictimSystem.upcoming_sins().size(), 3, "dolosowane do 3")
	assert_eq(VictimSystem.upcoming_sins()[0], preview[1])


func test_sin_preview_deterministic() -> void:
	Run.add_modifier(&"test", &"sin_preview_count", 4.0)
	Rng.set_seed(9)
	VictimSystem.start_life()
	var a := VictimSystem.upcoming_sins()
	Rng.set_seed(9)
	VictimSystem.start_life()
	assert_eq(VictimSystem.upcoming_sins(), a)


func test_helpers_kept_to_next_life() -> void:
	M5.perk(&"test_keep", &"helpers_kept", 1.0)
	Meta.add_perk(&"test_keep")
	LifeSystem.start_new_life()
	assert_eq(Run.stat(&"helpers_kept"), 1.0)
	Run.helpers.append({"id": &"victim_1", "helper": &"executioner", "sin": &"wrath", "look": 1})
	Run.helpers.append({"id": &"victim_2", "helper": &"confessor", "sin": &"greed", "look": 2})
	M5.drain_to_death(20.0)
	assert_eq(Meta.kept_helpers.size(), 1)
	assert_eq(LifeSystem.last_settlement.helpers_kept, 1)
	LifeSystem.start_new_life()
	assert_eq(Run.helpers.size(), 1)
	assert_eq(Run.helpers[0].helper, &"executioner")
	assert_eq(Run.helpers[0].id, &"kept_1")


func test_no_helpers_kept_by_default() -> void:
	Run.helpers.append({"id": &"victim_1", "helper": &"executioner", "sin": &"wrath", "look": 1})
	M5.drain_to_death(20.0)
	assert_eq(Meta.kept_helpers.size(), 0)
	LifeSystem.start_new_life()
	assert_eq(Run.helpers.size(), 0)


func test_curse_weight_mult() -> void:
	var curse := M4.card(&"t_curse", FateCardDef.Type.CURSE, 2, null)
	var time := M4.card(&"t_time", FateCardDef.Type.TIME, 2, null)
	var bucket: Array[FateCardDef] = [curse, time]
	assert_eq(EnvelopeSystem.card_weights(bucket), [1.0, 1.0] as Array[float])
	Run.add_modifier(&"test", &"curse_weight_mult", 0.0, 0.0)
	assert_eq(EnvelopeSystem.card_weights(bucket), [0.0, 1.0] as Array[float])
	Rng.set_seed(3)
	for i in 500:
		assert_eq(EnvelopeSystem._pick_in_bucket(bucket), 1)
	Run.remove_source(&"test")
	Run.add_modifier(&"test", &"curse_weight_mult", 0.0, 0.5)
	var curses := 0
	for i in 10000:
		if EnvelopeSystem._pick_in_bucket(bucket) == 0:
			curses += 1
	assert_almost_eq(curses / 10000.0, 1.0 / 3.0, 0.015)


func test_build_cost_mult() -> void:
	var base := DB.schematic(M5.World.PENDULUM).sand_cost
	assert_almost_eq(TrapSystem.build_cost(M5.World.PENDULUM), base, 0.0001)
	Run.add_modifier(&"test", &"build_cost_mult", 0.0, 0.5)
	assert_almost_eq(TrapSystem.build_cost(M5.World.PENDULUM), base * 0.5, 0.0001)
	var before := Hourglass.sand
	assert_true(TrapSystem.request_build(0, M5.World.PENDULUM))
	assert_almost_eq(Hourglass.sand, before - base * 0.5, 0.0001)
