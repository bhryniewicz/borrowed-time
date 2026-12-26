# Umiejetnosc Kondensatora strachu: Wyladowanie tlumu.
extends GutTest

const Flow := preload("res://tests/fixtures/ability_flow.gd")
const Recorder := preload("res://tests/fixtures/event_recorder.gd")
const TRAP := "fear_condenser"
const EFFECT := "ability:crowd_discharge"
const EPS := 0.01

var _rec: RefCounted = null


func before_each() -> void:
	Flow.start(TRAP)
	_rec = Recorder.new([&"trap_ability_ready", &"trap_ability_cast", &"trap_ability_ended", &"trap_hit"])


func after_each() -> void:
	_rec.call("stop")
	Flow.stop()


func _per_head() -> float:
	return float(DB.trap_ability(TRAP)["params"]["per_head"])


func _hits_needed() -> int:
	return int(DB.trap_ability(TRAP)["trigger"]["n"])


func _def() -> MachineDef:
	return DB.machine(StringName(TRAP)) as MachineDef


## Czas, po ktorym pulapka uderzyla `n` razy, i chwila zapasu.
func _strikes_s(n: int) -> float:
	return _def().work_time_s * n + 0.2


func _crowd(n: int, hp: float = Flow.HP) -> Array:
	var out: Array = []
	for i in n:
		out.append(Flow.creature(0.0, hp))
	return out


## Trafienia samego wyladowania.
func _shocks() -> Array:
	return _rec.call("of", "trap_hit").filter(func(p: Dictionary) -> bool: return p["effect"] == EFFECT)


func test_fires_by_itself_after_own_hits_and_recharges() -> void:
	var m: MachineSystem.MachineInst = Flow.build([TRAP])[0]
	var v := Flow.creature()
	Flow.seconds(_strikes_s(_hits_needed() - 1))
	assert_eq(_rec.call("count", "trap_ability_cast"), 0)
	assert_eq(Flow.json(m)["ability"]["count"], _hits_needed() - 1)
	Flow.seconds(_def().work_time_s)
	assert_eq(_rec.call("count", "trap_ability_ready"), 1)
	assert_eq(_rec.call("count", "trap_ability_cast"), 1)
	assert_almost_eq(v.hp, Flow.HP - _def().damage * _hits_needed() - _per_head(), EPS)
	assert_eq(Flow.json(m)["ability"]["count"], 0, "ladunek od zera")
	Flow.seconds(_def().work_time_s * (_hits_needed() - 1))
	assert_eq(_rec.call("count", "trap_ability_cast"), 1)
	Flow.seconds(_def().work_time_s)
	assert_eq(_rec.call("count", "trap_ability_cast"), 2, "po kolejnych uderzeniach znowu")
	assert_eq(_rec.call("count", "trap_ability_ended"), 0, "jednorazowa")


func test_each_creature_takes_damage_per_head() -> void:
	for n: int in [1, 2, 4]:
		var m: MachineSystem.MachineInst = Flow.build([TRAP])[0]
		var all := _crowd(n)
		_rec.call("clear")
		assert_true(Flow.fire(m))
		for v: VictimSystem.VictimInst in all:
			assert_almost_eq(Flow.HP - v.hp, _per_head() * n, EPS, "%d na sali" % n)
			Run.chute.take(v.id)
		var cast: Dictionary = _rec.call("of", "trap_ability_cast")[0]
		assert_eq([cast["machine"], cast["trap"], cast["ability"]], [m.id, TRAP, "crowd_discharge"])
		assert_eq(cast["targets"], TrapSystem.ids(all))
		assert_eq(cast["extra"], {"heads": n})
		assert_eq(_shocks().size(), n)


func test_deaths_on_the_way_do_not_weaken_the_shock() -> void:
	var m: MachineSystem.MachineInst = Flow.build([TRAP])[0]
	var all := _crowd(3)
	TrapSystem.set_hp(all[0], 1.0)
	Flow.fire(m)
	assert_eq(Run.chute.ring_of(all[0].id), -1)
	assert_true(_shocks()[0]["killed"])
	for v: VictimSystem.VictimInst in all.slice(1):
		assert_almost_eq(Flow.HP - v.hp, _per_head() * 3, EPS)


func test_waits_loaded_for_a_target() -> void:
	var m: MachineSystem.MachineInst = Flow.build([TRAP])[0]
	assert_false(Flow.fire(m), "pusta sala")
	assert_true(Flow.json(m)["ability"]["ready"])
	var v := Flow.creature()
	GameAPI.advance(1)
	assert_almost_eq(v.hp, Flow.HP - _per_head(), EPS)


func test_boss_counts_as_one_and_takes_full_shock() -> void:
	var m: MachineSystem.MachineInst = Flow.build([TRAP])[0]
	var all := _crowd(2)
	all[0].boss = &"mini"
	Flow.fire(m)
	assert_almost_eq(Flow.HP - all[0].hp, _per_head() * 2, EPS)
	assert_almost_eq(Flow.HP - all[1].hp, _per_head() * 2, EPS)


func test_other_traps_strikes_do_not_charge_it() -> void:
	var t := Flow.build([TRAP, "horn_crusher"])
	Flow.creature()
	GameAPI.advance(1)
	for i in _hits_needed():
		Run.traps.act(t[1])
	GameAPI.advance(1)
	assert_eq(_rec.call("count", "trap_ability_cast"), 0)
	assert_eq(Flow.json(t[0])["ability"]["count"], 0)


## Ta sama walka z umiejetnoscia i bez: lancuch nie siega ostatniego w tlumie, wyladowanie go zabija.
func test_changes_the_fight() -> void:
	assert_eq(_last_in_crowd_alive(), false)
	_rec.call("stop")
	Flow.stop()
	Flow.start(TRAP, {"phase.traps.abilities": false})
	assert_eq(_last_in_crowd_alive(), true)


func _last_in_crowd_alive() -> bool:
	Flow.build([TRAP])
	var n := _def().targets + 1
	var last: VictimSystem.VictimInst = _crowd(n)[-1]
	TrapSystem.set_hp(last, _per_head() * n)
	Flow.seconds(_strikes_s(_hits_needed()))
	return Run.chute.ring_of(last.id) != -1
