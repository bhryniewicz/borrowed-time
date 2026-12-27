# Rama umiejetnosci pulapek (trap_abilities/field.gd): wspolne klocki, wyzwalacze, zapis, dane. Umiejetnosc testowa
# w danych: podmieniony wpis seal_generator albo klocki wolane wprost.
extends GutTest

const Flow := preload("res://tests/fixtures/ability_flow.gd")
const Recorder := preload("res://tests/fixtures/event_recorder.gd")
const TRAP := "seal_generator"


func before_each() -> void:
	Flow.start(TRAP)


func after_each() -> void:
	Flow.stop()


func _field() -> TrapSystem.Field:
	return Run.traps.field


func test_trap_without_files_has_no_ability() -> void:
	DB.balance.override("phase.traps.abilities_only", [])
	DB.balance.data["trap_abilities"].erase("relic_mill")
	var m: MachineSystem.MachineInst = Flow.build(["relic_mill"])[0]
	Flow.creature()
	Flow.seconds(1.0)
	assert_eq(Flow.json(m)["ability"], {})
	assert_null(Flow.ability(m))


func test_switch_turns_abilities_off() -> void:
	DB.balance.override("phase.traps.abilities", false)
	var m: MachineSystem.MachineInst = Flow.build([TRAP])[0]
	Flow.creature()
	Flow.seconds(20.0)
	assert_eq(Flow.json(m)["ability"], {})
	assert_true(_field().zones.is_empty())


func test_statuses() -> void:
	var m: MachineSystem.MachineInst = Flow.build(["relic_mill"])[0]
	var v := Flow.creature(10.0)
	var f := _field()
	f.add_status(v, &"slow", 5.0, 0.5, m.id)
	assert_almost_eq(float(MachineHealth.attacks()[0]["attack"]), 5.0, 0.001)
	f.add_status(v, &"blind", 5.0, 0.5, m.id)
	assert_almost_eq(float(MachineHealth.attacks()[0]["attack"]), 2.5, 0.001)
	f.add_status(v, &"stun", 1.0, 0.0, m.id)
	assert_true(MachineHealth.attacks().is_empty())
	f.add_status(v, &"brittle", 5.0, 0.4, m.id)
	assert_almost_eq(TrapSystem.taken_mult(v), 1.4, 0.001)
	assert_eq(v.to_json()["statuses"].size(), 4)
	Flow.seconds(5.1)
	assert_eq(v.to_json()["statuses"], [])
	assert_almost_eq(float(MachineHealth.attacks()[0]["attack"]), 10.0, 0.001)


func test_burn_ticks_once_a_second() -> void:
	var m: MachineSystem.MachineInst = Flow.build(["relic_mill"])[0]
	var v := Flow.creature()
	_field().add_status(v, &"burn", 3.0, 7.0, m.id)
	Flow.seconds(5.0)
	assert_between(v.hp_max - v.hp, 14.0, 21.0)


func test_buffs() -> void:
	var m: MachineSystem.MachineInst = Flow.build(["horn_crusher"])[0]
	var v := Flow.creature(10.0)
	var f := _field()
	var speed := Run.machines.speed(m)
	f.add_buff(m, &"haste", 5.0, 0.5, m.id, 0)
	assert_almost_eq(Run.machines.speed(m), speed * 1.5, 0.001)
	f.add_buff(m, &"armor", 5.0, 0.5, m.id, 0)
	f.add_buff(m, &"thorns", 5.0, 1.0, m.id, 0)
	Flow.seconds(2.0)
	assert_almost_eq(m.hp_max - m.hp, 10.0, 0.01, "polowa z 20")
	assert_between(v.hp_max - v.hp, 9.0, 21.0, "kolce oddaja caly cios")
	assert_eq(Flow.json(m)["buffs"].size(), 3)


func test_charged_boosts_next_strikes_only() -> void:
	var m: MachineSystem.MachineInst = Flow.build(["horn_crusher"])[0]
	var v := Flow.creature()
	_field().add_buff(m, &"charged", 60.0, 1.0, m.id, 1)
	Run.traps.act(m)
	var first := v.hp_max - v.hp
	Run.traps.act(m)
	assert_almost_eq(first, 2.0 * (v.hp_max - v.hp - first), 0.01)
	assert_true(m.buffs.is_empty())


func test_zone_covers_only_its_traps() -> void:
	var t := Flow.build(["relic_mill", "relic_mill"])
	var a := Flow.creature()
	var b := Flow.creature()
	_field().add_zone(&"ring", t[0].id, &"test", {"machines": [t[0]], "duration_s": 3, "props": {"dps": 10, "slow": 0.5}})
	Flow.seconds(4.0)
	assert_almost_eq(a.hp_max - a.hp, 30.0, 10.01)
	assert_eq(b.hp, float(b.hp_max))
	assert_true(_field().zones.is_empty())


func test_push_makes_it_walk_again() -> void:
	Flow.build(["relic_mill"])
	var v := Flow.creature(10.0)
	_field().push(v, 2.0, -1)
	assert_true(MachineHealth.attacks().is_empty())
	Flow.seconds(2.1)
	assert_eq(MachineHealth.attacks().size(), 1)


func test_jail_frees_ring_and_holds_the_wave() -> void:
	var m: MachineSystem.MachineInst = Flow.build(["relic_mill"])[0]
	var v := Flow.creature(0.0, 50.0)
	var other := Flow.creature()
	v.hp = 20.0
	assert_true(_field().jail(v, 3.0, m.id))
	assert_eq(Run.chute.ring_of(v.id), -1)
	assert_eq(Run.phase.enemies_left(), 3, "areszt, drugi stwor i jeden w Zsypie")
	Flow.seconds(3.1)
	assert_ne(Run.chute.ring_of(v.id), -1)
	assert_eq(v.hp, 20.0)
	Run.phase.to_spawn = 0
	Run.chute.take(other.id)
	_field().jail(v, 99.0, m.id)
	GameAPI.advance(1)
	assert_ne(Run.chute.ring_of(v.id), -1, "ostatni wraca od razu")
	assert_eq(Run.phase.phase, PhaseSystem.WAVE)


func test_boss_resists() -> void:
	var m: MachineSystem.MachineInst = Flow.build(["relic_mill"])[0]
	var v := Flow.creature()
	v.boss = &"mini"
	assert_false(_field().jail(v, 3.0, m.id))
	_field().add_status(v, &"stun", 2.0, 0.0, m.id)
	Flow.seconds(2.0 * float(DB.balance.get_value("phase.traps.boss_hold_mult")) + 0.1)
	assert_false(v.has_status(&"stun"))


func test_revive() -> void:
	var t := Flow.build(["relic_mill", "relic_mill"])
	t[1].hp = 0.0
	Run.machines.break_down(t[1])
	assert_eq(TrapSystem.broken_near(t[0]), [t[1]])
	_field().revive(t[1], 0.25)
	assert_false(MachineHealth.is_broken(t[1]))
	assert_almost_eq(t[1].hp, t[1].hp_max * 0.25, 0.01)


func test_triggers() -> void:
	var cases := {
		"hits": func(m: MachineSystem.MachineInst) -> void: _field().on_strike(m),
		"kills": func(m: MachineSystem.MachineInst) -> void: Run.traps.hurt(Flow.creature(0.0, 1.0), 9.0, m, &"x"),
		"arrivals": func(_m: MachineSystem.MachineInst) -> void: Flow.creature(),
	}
	for type: String in cases:
		DB.balance.override("trap_abilities.%s.trigger" % TRAP, {"type": type, "n": 2})
		var m: MachineSystem.MachineInst = Flow.build([TRAP])[0]
		if type != "arrivals":
			Flow.creature()
		GameAPI.advance(1)
		(cases[type] as Callable).call(m)
		GameAPI.advance(1)
		assert_eq(Flow.ability(m).casts, 0, type)
		(cases[type] as Callable).call(m)
		GameAPI.advance(1)
		assert_eq(Flow.ability(m).casts, 1, type)
		for v: VictimSystem.VictimInst in Run.chute.waiting():
			Run.chute.take(v.id)


func test_trigger_low_hp_and_crowd_respect_cooldown() -> void:
	for trigger: Dictionary in [{"type": "hp_below", "pct": 0.5, "cooldown_s": 5},
			{"type": "crowd", "n": 1, "cooldown_s": 5}]:
		DB.balance.override("trap_abilities.%s.trigger" % TRAP, trigger)
		var m: MachineSystem.MachineInst = Flow.build([TRAP])[0]
		m.hp = m.hp_max * 0.4
		if Run.chute.waiting().is_empty():
			Flow.creature()
		GameAPI.advance(1)
		assert_eq(Flow.ability(m).casts, 1, trigger["type"])
		var lasts := float(DB.trap_ability(TRAP)["duration_s"])
		Flow.seconds(lasts + 4.0)
		assert_eq(Flow.ability(m).casts, 1, "przerwa")
		Flow.seconds(1.5)
		assert_eq(Flow.ability(m).casts, 2)


func test_wave_end_clears_the_board() -> void:
	var m: MachineSystem.MachineInst = Flow.build([TRAP])[0]
	Flow.creature(0.0, 5.0)
	Flow.fire(m)
	assert_eq(_field().zones.size(), 1)
	Run.phase.to_spawn = 0
	Run.traps.hurt_all(99.0, &"test")
	GameAPI.advance(1)
	assert_false(Run.phase.is_fighting())
	assert_true(_field().zones.is_empty())
	assert_false(Flow.ability(m).is_active())


func test_save_roundtrip_keeps_zones_statuses_and_jail() -> void:
	var t := Flow.build([TRAP, "relic_mill"])
	var v := Flow.creature(1.0)
	var j := Flow.creature()
	Flow.fire(t[0])
	_field().add_status(v, &"slow", 30.0, 0.3, t[0].id)
	_field().add_buff(t[1], &"armor", 30.0, 0.3, t[0].id, 0)
	_field().jail(j, 30.0, t[0].id)
	GameAPI.advance(5)
	var before := JSON.stringify(Run.snapshot())
	var saved: Dictionary = JSON.parse_string(JSON.stringify(Save.run_to_dict()))
	GameAPI.advance(50)
	var later := JSON.stringify(Run.snapshot())
	assert_true(bool(GameAPI.resume_from_save(saved)["ok"]))
	assert_eq(JSON.stringify(Run.snapshot()), before)
	GameAPI.advance(50)
	assert_eq(JSON.stringify(Run.snapshot()), later, "ten sam dalszy przebieg")


func test_data_is_valid_and_overridable() -> void:
	assert_eq(DB.validate().filter(func(e: String) -> bool: return e.begins_with("trap_abilities")), [])
	DB.balance.override("trap_abilities.%s.params.hp" % TRAP, 7)
	var m: MachineSystem.MachineInst = Flow.build([TRAP])[0]
	Flow.creature()
	Flow.fire(m)
	assert_eq(_field().zones[0].hp_max, 7.0)
	DB.balance.override("trap_abilities.%s.trigger" % TRAP, {"type": "nope"})
	assert_false(DB.validate().filter(func(e: String) -> bool: return e.begins_with("trap_abilities")).is_empty())
