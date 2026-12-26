# Umiejetnosc Dzwonnicy egzorcyzmow: Gluchy dzwon (ogluszenie calej sali).
extends GutTest

const Flow := preload("res://tests/fixtures/ability_flow.gd")
const Recorder := preload("res://tests/fixtures/event_recorder.gd")
const TRAP := "exorcism_bell"
const ATTACK := 2.0
const MARGIN_S := 0.1

var _rec: RefCounted = null


func before_each() -> void:
	Flow.start(TRAP)
	_rec = Recorder.new([&"trap_ability_ready", &"trap_ability_cast", &"trap_ability_ended", &"creature_status"])


func after_each() -> void:
	_rec.call("stop")
	Flow.stop()


func _stun_s() -> float:
	return float(DB.trap_ability(TRAP)["params"]["stun_s"])


func _trigger(name: String) -> float:
	return float(DB.trap_ability(TRAP)["trigger"][name])


## Ile zycia traci dzwonnica w `s` sekund przy jednym bijacym stworze, z umiejetnoscia albo bez.
func _loss(on: bool, s: float) -> float:
	Flow.stop()
	Flow.start(TRAP, {"phase.traps.abilities": on})
	var m: MachineSystem.MachineInst = Flow.build([TRAP])[0]
	Flow.creature(ATTACK)
	Flow.seconds(s)
	return m.hp_max - m.hp


func test_fires_by_itself_and_reports() -> void:
	var m: MachineSystem.MachineInst = Flow.build([TRAP])[0]
	var a := Flow.creature()
	var b := Flow.creature()
	Flow.seconds(_trigger("first_s") - MARGIN_S)
	assert_eq(_rec.call("count", "trap_ability_cast"), 0, "jeszcze sie laduje")
	Flow.seconds(2.0 * MARGIN_S)
	assert_eq(_rec.call("count", "trap_ability_ready"), 1)
	var cast: Dictionary = _rec.call("of", "trap_ability_cast")[0]
	assert_eq([cast["machine"], cast["trap"], cast["ability"]], [m.id, TRAP, "deaf_toll"])
	assert_eq(cast["targets"], [a.id, b.id])
	assert_eq(cast["duration"], 0.0)
	assert_eq(Flow.json(m)["ability"]["casts"], 1)


func test_rings_again_after_full_interval() -> void:
	Flow.build([TRAP])
	Flow.creature()
	Flow.seconds(_trigger("first_s") + _trigger("every_s") - MARGIN_S)
	assert_eq(_rec.call("count", "trap_ability_cast"), 1)
	Flow.seconds(2.0 * MARGIN_S)
	assert_eq(_rec.call("count", "trap_ability_cast"), 2)
	assert_eq(_rec.call("count", "trap_ability_ended"), 0, "jednorazowa")


func test_waits_loaded_for_a_target() -> void:
	var m: MachineSystem.MachineInst = Flow.build([TRAP])[0]
	assert_false(Flow.fire(m), "pusta sala")
	assert_eq(Flow.json(m)["ability"]["ready_in_s"], 0.0)
	var v := Flow.creature()
	GameAPI.advance(1)
	assert_true(v.has_status(&"stun"))


func test_stuns_whole_hall_without_damage() -> void:
	# stwory stoja przy roznych pulapkach, takze poza zasiegiem dzwonnicy
	var t := Flow.build([TRAP, "sin_archive", "sin_archive"])
	var all: Array = t.map(func(_m: MachineSystem.MachineInst) -> VictimSystem.VictimInst: return Flow.creature(ATTACK))
	assert_true(Flow.fire(t[0]))
	assert_true(MachineHealth.attacks().is_empty(), "nikt nie bije")
	var before := t.map(func(m: MachineSystem.MachineInst) -> float: return m.hp)
	Flow.seconds(_stun_s() - MARGIN_S)
	assert_eq(t.map(func(m: MachineSystem.MachineInst) -> float: return m.hp), before)
	for v: VictimSystem.VictimInst in all:
		assert_true(v.has_status(&"stun"))
		assert_eq(v.hp, float(v.hp_max), "bez obrazen")


func test_stun_wears_off() -> void:
	var m: MachineSystem.MachineInst = Flow.build([TRAP])[0]
	var v := Flow.creature(ATTACK)
	Flow.fire(m)
	Flow.seconds(_stun_s() + MARGIN_S)
	assert_false(v.has_status(&"stun"))
	assert_eq(MachineHealth.attacks().size(), 1, "znow bije")
	var hp := m.hp
	Flow.seconds(1.0)
	assert_lt(m.hp, hp)


func test_stops_walkers() -> void:
	var m: MachineSystem.MachineInst = Flow.build([TRAP])[0]
	var v := Flow.creature(ATTACK)
	v.walk_left = DB.balance.s_to_ticks(5.0)
	Flow.fire(m)
	var left := v.walk_left
	Flow.seconds(1.0)
	assert_eq(v.walk_left, left)
	Flow.seconds(_stun_s())
	assert_lt(v.walk_left, left, "po ogluszeniu idzie dalej")


func test_late_creature_is_not_stunned() -> void:
	var m: MachineSystem.MachineInst = Flow.build([TRAP])[0]
	Flow.creature(ATTACK)
	Flow.fire(m)
	var late := Flow.creature(ATTACK)
	GameAPI.advance(1)
	assert_false(late.has_status(&"stun"))
	assert_eq(MachineHealth.attacks().size(), 1)


func test_boss_is_stunned_shorter() -> void:
	var m: MachineSystem.MachineInst = Flow.build([TRAP])[0]
	var v := Flow.creature(ATTACK)
	v.boss = &"mini"
	Flow.fire(m)
	var part := float(DB.balance.get_value("phase.traps.boss_hold_mult"))
	assert_almost_eq(float(_rec.call("of", "creature_status")[0]["duration_s"]), _stun_s() * part, 0.001)
	assert_true(v.has_status(&"stun"))
	Flow.seconds(_stun_s() * part + MARGIN_S)
	assert_false(v.has_status(&"stun"))


func test_broken_bell_is_silent() -> void:
	var t := Flow.build([TRAP, "sin_archive"])
	Flow.creature()
	GameAPI.advance(1)
	Run.machines.break_down(t[0])
	Flow.seconds(_trigger("every_s") + MARGIN_S)
	assert_eq(_rec.call("count", "trap_ability_cast"), 0)


func test_fight_differs_with_and_without() -> void:
	var s := _trigger("first_s") + _stun_s() + 1.0
	var without := _loss(false, s)
	var with_bell := _loss(true, s)
	assert_almost_eq(without - with_bell, ATTACK * _stun_s(), ATTACK * MARGIN_S, "tyle ciosow zabral dzwon")
