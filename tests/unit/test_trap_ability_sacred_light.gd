# Umiejetnosc Generatora Swiatla Sakralnego: Oslepienie.
extends GutTest

const Flow := preload("res://tests/fixtures/ability_flow.gd")
const Recorder := preload("res://tests/fixtures/event_recorder.gd")
const TRAP := "sacred_light"
const OTHER := "relic_mill"  # nie bije i nie leczy

var _rec: RefCounted = null


func before_each() -> void:
	Flow.start(TRAP)
	_rec = Recorder.new([&"trap_ability_ready", &"trap_ability_cast", &"trap_ability_ended", &"zone_spawned",
		&"creature_status", &"trap_hit"])


func after_each() -> void:
	_rec.call("stop")
	Flow.stop()


func _param(name: String) -> float:
	return float(DB.trap_ability(TRAP)["params"][name])


func _trigger(name: String) -> float:
	return float(DB.trap_ability(TRAP)["trigger"][name])


## Ile zycia traci pulapka przez `s` sekund.
func _loss(m: MachineSystem.MachineInst, s: float) -> float:
	var before := m.hp
	Flow.seconds(s)
	return before - m.hp


func test_fires_by_itself_and_again() -> void:
	var m: MachineSystem.MachineInst = Flow.build([TRAP, OTHER])[0]
	var a := Flow.creature()
	var b := Flow.creature()
	Flow.seconds(_trigger("first_s") - 0.2)
	assert_eq(_rec.call("count", "trap_ability_cast"), 0)
	Flow.seconds(0.4)
	assert_eq(_rec.call("count", "trap_ability_cast"), 1)
	var cast: Dictionary = _rec.call("of", "trap_ability_cast")[0]
	assert_eq([cast["machine"], cast["trap"], cast["ability"]], [m.id, TRAP, "blinding_flash"])
	assert_eq([cast["targets"], cast["duration"]], [[a.id, b.id], 0.0])
	Flow.seconds(_trigger("every_s") - 0.4)
	assert_eq(_rec.call("count", "trap_ability_cast"), 1)
	Flow.seconds(0.6)
	assert_eq(_rec.call("count", "trap_ability_cast"), 2, "odnawia sie co every_s")


func test_waits_loaded_for_a_target() -> void:
	var m: MachineSystem.MachineInst = Flow.build([TRAP])[0]
	assert_false(Flow.fire(m), "pusta sala")
	assert_eq(Flow.json(m)["ability"]["ready_in_s"], 0.0)
	var v := Flow.creature()
	GameAPI.advance(1)
	assert_eq(_rec.call("count", "trap_ability_cast"), 1)
	assert_true(v.has_status(&"blind"))


func test_blinds_all_stuns_only_own() -> void:
	var t := Flow.build([TRAP, OTHER, OTHER])
	var all := t.map(func(_m: Variant) -> VictimSystem.VictimInst: return Flow.creature(1.0))
	assert_true(Flow.fire(t[0]))
	for v: VictimSystem.VictimInst in all:
		assert_almost_eq(v.status_power(&"blind"), _param("blind"), 0.001)
	assert_eq(all.map(func(v: VictimSystem.VictimInst) -> bool: return v.has_status(&"stun")), [true, false, false])


func test_traps_lose_less_life_then_as_before() -> void:
	# ten sam przebieg z blyskiem i bez; [0] ogluszony stwor, [1] tylko oslepiony
	var lost: Array = []
	for flash: bool in [false, true]:
		Flow.start(TRAP)
		var t := Flow.build([TRAP, OTHER])
		Flow.creature(1.0)
		Flow.creature(1.0)
		if flash:
			assert_true(Flow.fire(t[0]))
		else:
			GameAPI.advance(2)
		var before := t.map(func(m: MachineSystem.MachineInst) -> float: return m.hp)
		Flow.seconds(_param("blind_s"))
		lost.append([before[0] - t[0].hp, before[1] - t[1].hp])
		if flash:
			assert_false(Run.chute.waiting()[0].has_status(&"blind"), "oslepienie minelo")
			assert_almost_eq(_loss(t[1], 1.0), 1.0, 0.1, "znow pelna sila")
	var weak := 1.0 - _param("blind")
	assert_almost_eq(lost[0][1], _param("blind_s"), 0.15)
	assert_almost_eq(lost[1][1], _param("blind_s") * weak, 0.15)
	assert_almost_eq(lost[1][0], (_param("blind_s") - _param("stun_s")) * weak, 0.15)


func test_stun_ends_before_blind() -> void:
	var m: MachineSystem.MachineInst = Flow.build([TRAP])[0]
	var v := Flow.creature(1.0)
	Flow.fire(m)
	assert_almost_eq(_loss(m, _param("stun_s") - 0.1), 0.0, 0.001, "ogluszony nie bije")
	Flow.seconds(0.2)
	assert_false(v.has_status(&"stun"))
	assert_true(v.has_status(&"blind"))
	assert_almost_eq(_loss(m, 1.0), 1.0 - _param("blind"), 0.05)


func test_no_damage_and_no_zone() -> void:
	var m: MachineSystem.MachineInst = Flow.build([TRAP])[0]
	Flow.creature()
	Flow.fire(m)
	for hit: Dictionary in _rec.call("of", "trap_hit"):
		assert_false(str(hit["effect"]).begins_with("ability:"), str(hit))
	assert_eq(_rec.call("count", "zone_spawned"), 0)
	assert_eq(_rec.call("count", "trap_ability_ended"), 0, "jednorazowa")
	assert_false(Flow.json(m)["ability"]["active"])


func test_later_arrival_is_not_blinded() -> void:
	var m: MachineSystem.MachineInst = Flow.build([TRAP])[0]
	Flow.creature()
	Flow.fire(m)
	var late := Flow.creature(1.0)
	GameAPI.advance(1)
	assert_false(late.has_status(&"blind"))
	assert_false(late.has_status(&"stun"))


func test_boss_blinded_fully_stunned_shorter() -> void:
	var m: MachineSystem.MachineInst = Flow.build([TRAP])[0]
	var v := Flow.creature(1.0)
	v.boss = &"mini"
	Flow.fire(m)
	Flow.seconds(_param("stun_s") * float(DB.balance.get_value("phase.traps.boss_hold_mult")) + 0.1)
	assert_false(v.has_status(&"stun"))
	assert_almost_eq(v.status_power(&"blind"), _param("blind"), 0.001)


func test_broken_trap_does_not_flash() -> void:
	var t := Flow.build([TRAP, OTHER])
	var v := Flow.creature()
	GameAPI.advance(1)
	Run.machines.break_down(t[0])
	Flow.seconds(_trigger("first_s") + 1.0)
	assert_eq(_rec.call("count", "trap_ability_cast"), 0)
	assert_false(v.has_status(&"blind"))
