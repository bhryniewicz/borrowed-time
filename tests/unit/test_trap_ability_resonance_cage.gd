# Umiejetnosc Klatki rezonansu: Cela duchow.
extends GutTest

const Flow := preload("res://tests/fixtures/ability_flow.gd")
const Recorder := preload("res://tests/fixtures/event_recorder.gd")
const TRAP := "resonance_cage"
const OTHER := "sin_archive"  # sasiad, ktory nie bije i nie zmienia obrazen
const EPS := 0.01
const ATTACK := 2.0

var _rec: RefCounted = null


func before_each() -> void:
	Flow.start(TRAP)
	_rec = Recorder.new([&"trap_ability_cast", &"trap_ability_ended", &"creature_jailed", &"creature_released",
		&"trap_hit", &"enemy_killed"])


func after_each() -> void:
	_rec.call("stop")
	Flow.stop()


func _param(name: String) -> float:
	return float(DB.trap_ability(TRAP)["params"][name])


func _trigger(name: String) -> float:
	return float(DB.trap_ability(TRAP)["trigger"][name])


func _ring(v: VictimSystem.VictimInst) -> int:
	return Run.chute.ring_of(v.id)


func test_fires_by_timer_and_renews() -> void:
	var m: MachineSystem.MachineInst = Flow.build([TRAP])[0]
	Flow.creature()
	var big := Flow.creature(0.0, Flow.HP * 2.0)
	var ring := _ring(big)
	Flow.seconds(_trigger("first_s") - 0.2)
	assert_eq(_rec.call("count", "trap_ability_cast"), 0)
	Flow.seconds(0.4)
	assert_eq(_rec.call("count", "trap_ability_cast"), 1)
	var cast: Dictionary = _rec.call("of", "trap_ability_cast")[0]
	assert_eq([cast["machine"], cast["trap"], cast["ability"], cast["targets"]], [m.id, TRAP, "spirit_cell", [big.id]])
	assert_eq(cast["pos"], {"cell": m.cells[0], "ring": ring})
	Flow.seconds(_trigger("every_s") - 0.4)
	assert_eq(_rec.call("count", "trap_ability_cast"), 1)
	Flow.seconds(0.6)
	assert_eq(_rec.call("count", "trap_ability_cast"), 2)
	assert_eq(_rec.call("count", "trap_ability_ended"), 0, "jednorazowa")


func test_takes_strongest_and_frees_ring() -> void:
	var t := Flow.build([TRAP, OTHER])
	var small := Flow.creature()
	var big := Flow.creature(0.0, Flow.HP * 2.0)
	var ring := _ring(big)
	assert_true(Flow.fire(t[0]))
	assert_eq(_ring(big), -1)
	assert_true(_ring(small) >= 0)
	assert_null(Run.chute.rings[ring])
	var j: Dictionary = _rec.call("of", "creature_jailed")[0]
	assert_eq([j["victim"], j["ring"], j["duration_s"]], [big.id, ring, _param("jail_s")])
	assert_eq(_ring(Flow.creature()), ring, "nowy stwor zajmuje zwolniony pierscien")


func test_returns_after_time_without_part_of_life() -> void:
	var m: MachineSystem.MachineInst = Flow.build([TRAP])[0]
	Flow.creature()
	var big := Flow.creature(0.0, Flow.HP * 2.0)
	Flow.fire(m)
	Flow.seconds(_param("jail_s") - 0.2)
	assert_eq(_ring(big), -1)
	assert_eq(big.hp, Flow.HP * 2.0, "w celi nic go nie rani")
	Flow.seconds(0.4)
	assert_true(_ring(big) >= 0)
	assert_almost_eq(big.hp, Flow.HP * 2.0 * (1.0 - _param("drain")), EPS)
	assert_eq(_rec.call("count", "creature_released"), 1)
	assert_eq(_rec.call("of", "trap_hit")[0]["effect"], "ability:spirit_cell")
	assert_false(Run.traps.field.has_jailed())


func test_drain_is_part_of_full_life_and_ignores_states() -> void:
	var m: MachineSystem.MachineInst = Flow.build([TRAP])[0]
	Flow.creature(0.0, 1.0)
	var big := Flow.creature()
	big.hp = Flow.HP * 0.5
	Run.traps.field.add_status(big, &"brittle", _param("jail_s") * 2.0, 0.4, m.id)
	Flow.fire(m)
	Flow.seconds(_param("jail_s") + 0.2)
	assert_almost_eq(big.hp, Flow.HP * (0.5 - _param("drain")), EPS)


func test_weakened_creature_dies_on_return() -> void:
	var m: MachineSystem.MachineInst = Flow.build([TRAP])[0]
	Flow.creature(0.0, 1.0)
	var big := Flow.creature()
	big.hp = Flow.HP * _param("drain") * 0.5
	Flow.fire(m)
	Flow.seconds(_param("jail_s") + 0.2)
	assert_eq(_ring(big), -1)
	assert_eq(_rec.call("count", "enemy_killed"), 1)
	assert_eq(_rec.call("of", "enemy_killed")[0]["machine"], m.id)


func test_boss_resists_and_cage_waits_loaded() -> void:
	var m: MachineSystem.MachineInst = Flow.build([TRAP])[0]
	assert_false(Flow.fire(m), "pusta sala")
	var boss := Flow.creature(0.0, Flow.HP * 2.0)
	boss.boss = &"mini"
	assert_false(Flow.fire(m), "sam boss")
	assert_true(Flow.json(m)["ability"]["ready"])
	var small := Flow.creature()
	GameAPI.advance(1)
	assert_eq(_ring(small), -1, "bierze zwyklego, choc boss ma wiecej zycia")
	assert_true(_ring(boss) >= 0)


## Sala pusta, ostatni stwor w celi: fala trwa, a cela oddaje go od razu.
func test_wave_does_not_end_with_prisoner() -> void:
	var m: MachineSystem.MachineInst = Flow.build([TRAP])[0]
	var small := Flow.creature()
	var big := Flow.creature(0.0, Flow.HP * 2.0)
	Flow.fire(m)
	Run.phase.to_spawn = 0
	Flow.seconds(1.0)
	assert_eq(_ring(big), -1, "na sali jest jeszcze ktos – siedzi dalej")
	Run.traps.hurt(small, Flow.HP, null, &"test")
	assert_eq(Run.phase.enemies_left(), 1)
	GameAPI.advance(2)
	assert_true(Run.phase.is_fighting(), "fala trwa")
	assert_true(_ring(big) >= 0)
	assert_almost_eq(big.hp, Flow.HP * 2.0 * (1.0 - _param("drain")), EPS)
	Run.traps.hurt(big, Flow.HP * 2.0, null, &"test")
	GameAPI.advance(2)
	assert_false(Run.phase.is_fighting(), "dopiero teraz koniec fali")


func test_waits_for_free_ring() -> void:
	var m: MachineSystem.MachineInst = Flow.build([TRAP])[0]
	var big := Flow.creature(0.0, Flow.HP * 2.0)
	Flow.fire(m)
	while Run.chute.free_rings() > 0:
		Flow.creature()
	Flow.seconds(_param("jail_s") + 0.5)
	assert_eq(_ring(big), -1)
	assert_true(Run.traps.field.has_jailed())
	Run.chute.take(Run.chute.waiting()[0].id)
	GameAPI.advance(1)
	assert_true(_ring(big) >= 0)
	assert_almost_eq(big.hp, Flow.HP * 2.0 * (1.0 - _param("drain")), EPS)


## Ta sama walka z umiejetnoscia i bez: najgrozniejszy stwor nie bije przez czas w celi i wraca slabszy.
func test_changes_the_fight() -> void:
	var with_it := _fight()
	Flow.stop()
	Flow.start(TRAP, {"phase.traps.abilities": false})
	var without := _fight()
	assert_eq(without["creature"], Flow.HP, "sama klatka nie rani")
	assert_almost_eq(float(with_it["creature"]), Flow.HP * (1.0 - _param("drain")), EPS)
	assert_gt(float(with_it["trap"]), float(without["trap"]) + ATTACK, "pulapka dostala mniej")


func _fight() -> Dictionary:
	var m: MachineSystem.MachineInst = Flow.build([TRAP])[0]
	Flow.creature(0.0, 1.0)
	var big := Flow.creature(ATTACK)
	Flow.seconds(_trigger("first_s") + _param("jail_s") + 1.0)
	return {"creature": big.hp, "trap": m.hp}


func test_dismantled_cage_gives_creature_back_unhurt() -> void:
	var t := Flow.build([TRAP, OTHER])
	Flow.creature()
	var big := Flow.creature(0.0, Flow.HP * 2.0)
	Flow.fire(t[0])
	Run.machines.dismantle(t[0].id, &"test")
	Flow.seconds(_param("jail_s") + 0.2)
	assert_true(_ring(big) >= 0)
	assert_eq(big.hp, Flow.HP * 2.0)
