# Umiejetnosc Mlyna relikwii: Pancerz z opilkow.
extends GutTest

const Flow := preload("res://tests/fixtures/ability_flow.gd")
const Recorder := preload("res://tests/fixtures/event_recorder.gd")
const TRAP := "relic_mill"
## Sasiad, ktory sam nie bije i nie leczy.
const QUIET := "sin_archive"
const ATTACK := 2.0

var _rec: RefCounted = null


func before_each() -> void:
	Flow.start(TRAP)
	_rec = Recorder.new([&"trap_ability_ready", &"trap_ability_cast", &"trap_ability_ended", &"trap_buffed",
		&"trap_hit"])


func after_each() -> void:
	_rec.call("stop")
	Flow.stop()


func _param(name: String) -> float:
	return float(DB.trap_ability(TRAP)["params"][name])


func _need() -> int:
	return int(DB.trap_ability(TRAP)["trigger"]["n"])


func _kill(n: int) -> void:
	for i in n:
		var v := Flow.creature()
		Run.traps.hurt(v, v.hp, null, &"test")


func _buffs(m: MachineSystem.MachineInst) -> Array:
	return Flow.json(m)["buffs"].map(func(b: Dictionary) -> String: return b["id"])


func test_kills_fire_it_for_mill_and_neighbours() -> void:
	var t := Flow.build([TRAP, QUIET, QUIET])
	Flow.creature()
	GameAPI.advance(1)
	_kill(_need() - 1)
	Flow.seconds(1.0)
	assert_eq(_rec.call("count", "trap_ability_cast"), 0)
	assert_eq(Flow.json(t[0])["ability"]["count"], _need() - 1)
	_kill(1)
	GameAPI.advance(1)
	assert_eq(_rec.call("count", "trap_ability_ready"), 1)
	assert_eq(_rec.call("count", "trap_ability_cast"), 1)
	var cast: Dictionary = _rec.call("of", "trap_ability_cast")[0]
	assert_eq([cast["machine"], cast["trap"], cast["ability"], cast["targets"], cast["machines"], cast["duration"]],
		[t[0].id, TRAP, "filings_armor", [], [t[0].id, t[1].id], 0.0])
	assert_eq(_rec.call("count", "trap_buffed"), 4, "dwie pulapki × pancerz i kolce")
	assert_eq([_buffs(t[0]), _buffs(t[1]), _buffs(t[2])], [["armor", "thorns"], ["armor", "thorns"], []])
	assert_eq(Flow.json(t[0])["ability"]["count"], 0, "liczy od nowa")


func test_waits_loaded_on_an_empty_hall() -> void:
	var m: MachineSystem.MachineInst = Flow.build([TRAP])[0]
	GameAPI.advance(1)
	_kill(_need())
	Flow.seconds(1.0)
	assert_eq(_rec.call("count", "trap_ability_cast"), 0)
	assert_true(Flow.json(m)["ability"]["ready"])
	Flow.creature()
	GameAPI.advance(1)
	assert_eq(_buffs(m), ["armor", "thorns"])


func test_armor_cuts_damage_of_covered_traps_only() -> void:
	var t := Flow.build([TRAP, QUIET, QUIET])
	for i in t.size():
		Flow.creature(ATTACK)
	assert_true(Flow.fire(t[0]))
	var before := t.map(func(m: MachineSystem.MachineInst) -> float: return m.hp)
	Flow.seconds(4.0)
	var full := ATTACK * 4.0
	assert_almost_eq(before[0] - t[0].hp, full * (1.0 - _param("armor")), 0.01)
	assert_almost_eq(before[1] - t[1].hp, full * (1.0 - _param("armor")), 0.01)
	assert_almost_eq(before[2] - t[2].hp, full, 0.01, "za daleko")


func test_thorns_return_part_of_full_hit() -> void:
	var t := Flow.build([TRAP, QUIET, QUIET])
	var v: Array = t.map(func(_m: MachineSystem.MachineInst) -> VictimSystem.VictimInst: return Flow.creature(ATTACK))
	Flow.fire(t[0])
	Flow.seconds(_param("buff_s") + 1.1)
	var back := ATTACK * _param("buff_s") * _param("thorns")
	assert_almost_eq(v[0].hp_max - v[0].hp, back, 0.11, "od pelnego ciosu, nie po pancerzu")
	assert_almost_eq(v[1].hp_max - v[1].hp, back, 0.11)
	assert_eq(v[2].hp, float(v[2].hp_max))
	assert_true(_rec.call("of", "trap_hit").any(
		func(p: Dictionary) -> bool: return p["effect"] == "ability:thorns" and p["machine"] == t[0].id))


## Ta sama walka z umiejetnoscia i bez: mlyn z malym zyciem przezywa tylko w pancerzu.
func test_changes_the_fight() -> void:
	var broken: Array[bool] = []
	for on: bool in [true, false]:
		Flow.stop()
		Flow.start(TRAP, {"phase.traps.abilities": on})
		var t := Flow.build([TRAP, QUIET])
		Flow.creature(ATTACK)
		GameAPI.advance(1)
		_kill(_need())
		t[0].hp = ATTACK * _param("buff_s") * (1.0 - _param("armor") * 0.5)
		Flow.seconds(_param("buff_s"))
		broken.append(MachineHealth.is_broken(t[0]))
	assert_eq(broken, [false, true] as Array[bool])


func test_expires() -> void:
	var m: MachineSystem.MachineInst = Flow.build([TRAP])[0]
	Flow.creature(ATTACK)
	Flow.fire(m)
	Flow.seconds(_param("buff_s") - 0.1)
	assert_eq(_buffs(m), ["armor", "thorns"])
	Flow.seconds(0.2)
	assert_eq(_buffs(m), [])
	var hp := m.hp
	Flow.seconds(1.0)
	assert_almost_eq(hp - m.hp, ATTACK, 0.01, "znowu pelne ciosy")
	assert_eq(_rec.call("count", "trap_ability_ended"), 0, "jednorazowa")


func test_recast_restarts_the_clock_without_stacking() -> void:
	var m: MachineSystem.MachineInst = Flow.build([TRAP])[0]
	Flow.creature()
	Flow.fire(m)
	Flow.seconds(_param("buff_s") * 0.5)
	assert_true(Flow.fire(m))
	var armor: Dictionary = Flow.json(m)["buffs"][0]
	assert_almost_eq(float(armor["left_s"]), _param("buff_s"), 0.06)
	assert_almost_eq(float(armor["power"]), _param("armor"), 0.001)
	Flow.seconds(_param("buff_s") * 0.8)
	assert_eq(_buffs(m), ["armor", "thorns"], "pierwszy pancerz juz by wygasl")
	Flow.seconds(_param("buff_s") * 0.3)
	assert_eq(_buffs(m), [])


func test_broken_neighbour_gets_nothing() -> void:
	var t := Flow.build([TRAP, QUIET])
	Flow.creature()
	Run.machines.break_down(t[1])
	Flow.fire(t[0])
	assert_eq(_rec.call("of", "trap_ability_cast")[0]["machines"], [t[0].id])
	assert_eq(_buffs(t[1]), [])
