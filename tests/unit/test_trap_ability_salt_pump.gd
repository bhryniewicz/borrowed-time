# Umiejetnosc Pompy solnej: Solny odrzut (tlok na sali -> obrazenia i odrzut wszystkich stworow).
extends GutTest

const Flow := preload("res://tests/fixtures/ability_flow.gd")
const Recorder := preload("res://tests/fixtures/event_recorder.gd")
const TRAP := "salt_pump"
const EFFECT := "ability:brine_blast"

var _rec: RefCounted = null


func before_each() -> void:
	_start()


func after_each() -> void:
	_rec.call("stop")
	Flow.stop()


func _start(overrides: Dictionary = {}) -> void:
	Flow.start(TRAP, overrides)
	_rec = Recorder.new([&"trap_ability_ready", &"trap_ability_cast", &"trap_ability_ended", &"creature_pushed",
		&"trap_hit"])


func _param(name: String) -> float:
	return float(DB.trap_ability(TRAP)["params"][name])


func _trigger(name: String) -> float:
	return float(DB.trap_ability(TRAP)["trigger"][name])


func _crowd(attack: float = 0.0) -> Array:
	return range(int(_trigger("n"))).map(func(_i: int) -> VictimSystem.VictimInst: return Flow.creature(attack))


func _blast_hits() -> Array:
	return _rec.call("of", "trap_hit").filter(func(p: Dictionary) -> bool: return p["effect"] == EFFECT)


func test_fires_by_itself_when_crowded() -> void:
	var m: MachineSystem.MachineInst = Flow.build([TRAP])[0]
	var list: Array = range(int(_trigger("n")) - 1).map(
		func(_i: int) -> VictimSystem.VictimInst: return Flow.creature())
	Flow.seconds(1.0)
	assert_eq(_rec.call("count", "trap_ability_cast"), 0, "za malo stworow")
	list.append(Flow.creature())
	GameAPI.advance(1)
	assert_eq(_rec.call("count", "trap_ability_ready"), 1)
	assert_eq(_rec.call("count", "trap_ability_cast"), 1)
	var cast: Dictionary = _rec.call("of", "trap_ability_cast")[0]
	assert_eq([cast["machine"], cast["trap"], cast["ability"], cast["targets"], cast["duration"]],
		[m.id, TRAP, "brine_blast", list.map(func(v: VictimSystem.VictimInst) -> int: return v.id), 0.0])


func test_damages_and_pushes_everyone() -> void:
	Flow.build([TRAP, "sin_archive"])
	var list := _crowd()
	GameAPI.advance(1)
	assert_eq(_blast_hits().size(), list.size())
	for v: VictimSystem.VictimInst in list:
		assert_almost_eq(v.hp, Flow.HP - _param("damage"), 0.01)
		assert_eq(v.walk_left, float(DB.balance.s_to_ticks(_param("push_s"))))
	assert_eq(_rec.call("of", "creature_pushed").map(func(p: Dictionary) -> float: return p["walk_s"]),
		list.map(func(_v: VictimSystem.VictimInst) -> float: return _param("push_s")))


## Ile zycia traca pulapki w `s` sekund od staniecia trzech bijacych stworow (atak 1 na sekunde kazdy).
func _loss(s: float) -> float:
	var t := Flow.build([TRAP, "sin_archive", "sin_archive"])
	_crowd(1.0)
	var sum := func() -> float:
		return t.reduce(func(acc: float, m: MachineSystem.MachineInst) -> float: return acc + m.hp, 0.0)
	var before: float = sum.call()
	Flow.seconds(s)
	return before - float(sum.call())


func test_pushed_creatures_stop_hitting_then_return() -> void:
	var s := _param("push_s") + 2.0
	var with_ability := _loss(s)
	assert_eq(_rec.call("count", "trap_ability_cast"), 1)
	_rec.call("stop")
	Flow.stop()
	_start({"phase.traps.abilities": false})
	var without := _loss(s)
	assert_eq(_rec.call("count", "trap_ability_cast"), 0)
	assert_almost_eq(without, _trigger("n") * s, 0.5)
	assert_almost_eq(without - with_ability, _trigger("n") * _param("push_s"), 0.5, "odrzut zabral push_s bicia")
	assert_gt(with_ability, 0.0, "po marszu znow bija")


func test_cooldown_then_again() -> void:
	Flow.build([TRAP])
	_crowd()
	Flow.seconds(_trigger("cooldown_s") - 0.5)
	assert_eq(_rec.call("count", "trap_ability_cast"), 1, "przerwa")
	Flow.seconds(1.0)
	assert_eq(_rec.call("count", "trap_ability_cast"), 2)
	assert_eq(_rec.call("count", "trap_ability_ended"), 0, "jednorazowa")


func test_waits_loaded_on_empty_hall() -> void:
	var m: MachineSystem.MachineInst = Flow.build([TRAP])[0]
	assert_false(Flow.fire(m))
	assert_eq(_rec.call("count", "trap_ability_cast"), 0)
	assert_true(Flow.json(m)["ability"]["ready"])


func test_boss_is_pushed_shorter() -> void:
	Flow.build([TRAP])
	var boss: VictimSystem.VictimInst = _crowd()[0]
	boss.boss = &"mini"
	GameAPI.advance(1)
	var part := float(DB.balance.get_value("phase.traps.boss_hold_mult"))
	assert_eq(boss.walk_left, float(DB.balance.s_to_ticks(_param("push_s") * part)))
	assert_lt(boss.hp, Flow.HP)


func test_killed_by_blast_is_not_pushed() -> void:
	Flow.build([TRAP])
	var weak: VictimSystem.VictimInst = _crowd()[0]
	TrapSystem.set_hp(weak, _param("damage") - 1.0)
	GameAPI.advance(1)
	assert_true(_blast_hits()[0]["killed"])
	assert_eq(Run.chute.ring_of(weak.id), -1)
	var pushed: Array = _rec.call("of", "creature_pushed").map(func(p: Dictionary) -> int: return p["victim"])
	assert_eq(pushed.size(), int(_trigger("n")) - 1)
	assert_does_not_have(pushed, weak.id)


func test_blast_ends_at_range() -> void:
	_rec.call("stop")
	Flow.stop()
	_start({"phase.paths.enabled": true, "phase.paths.layout": "ring"})
	var m: MachineSystem.MachineInst = Flow.build([TRAP])[0]
	Run.machines.move(m.id, 6)
	var list := _crowd()
	for i in list.size():
		list[i].path_id = &"e"
		list[i].dist = 1500.0 if i == 0 else 250.0 + 40.0 * i  # pierwszy po drugiej stronie sali
	GameAPI.advance(1)
	assert_eq(list.map(func(v: VictimSystem.VictimInst) -> bool: return TrapSystem.in_range(m, v)), [false, true, true])
	assert_eq(_rec.call("count", "trap_ability_cast"), 1)
	assert_eq(_blast_hits().size(), 2, "poza zasiegiem bez obrazen i odrzutu")
	assert_eq(list[0].hp, Flow.HP)
