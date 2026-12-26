# Umiejetnosc Kruszarki rogow: Prasa pancerna.
extends GutTest

const Flow := preload("res://tests/fixtures/ability_flow.gd")
const Recorder := preload("res://tests/fixtures/event_recorder.gd")
const TRAP := "horn_crusher"
const OTHER := "sin_archive"  # sasiad, ktory nie bije i nie zmienia obrazen
const BRITTLE: StringName = &"brittle"
const EPS := 0.01

var _rec: RefCounted = null


func before_each() -> void:
	Flow.start(TRAP)
	_rec = Recorder.new([&"trap_ability_ready", &"trap_ability_cast", &"trap_ability_ended", &"creature_status",
		&"trap_hit"])


func after_each() -> void:
	_rec.call("stop")
	Flow.stop()


func _param(name: String) -> float:
	return float(DB.trap_ability(TRAP)["params"][name])


func _hits_needed() -> int:
	return int(DB.trap_ability(TRAP)["trigger"]["n"])


func _strike() -> float:
	return (DB.machine(&"horn_crusher") as MachineDef).damage


## Czas, po ktorym pulapka uderzyla `n` razy, i chwila zapasu.
func _strikes_s(n: int) -> float:
	return (DB.machine(&"horn_crusher") as MachineDef).work_time_s * n + 0.2


func test_fires_by_itself_after_own_hits() -> void:
	var m: MachineSystem.MachineInst = Flow.build([TRAP])[0]
	var v := Flow.creature()
	Flow.seconds(_strikes_s(_hits_needed() - 1))
	assert_eq(_rec.call("count", "trap_ability_cast"), 0)
	assert_eq(Flow.json(m)["ability"]["count"], _hits_needed() - 1)
	Flow.seconds(_strikes_s(1))
	assert_eq(_rec.call("count", "trap_ability_ready"), 1)
	assert_eq(_rec.call("count", "trap_ability_cast"), 1)
	var cast: Dictionary = _rec.call("of", "trap_ability_cast")[0]
	assert_eq([cast["machine"], cast["trap"], cast["ability"], cast["targets"]], [m.id, TRAP, "armor_press", [v.id]])
	assert_eq(cast["pos"], {"cell": m.cells[0], "ring": Run.chute.ring_of(v.id)})
	assert_almost_eq(v.hp, Flow.HP - _strike() * _hits_needed() - _param("damage"), EPS)
	assert_eq(Flow.json(m)["ability"]["count"], 0, "liczy od nowa")


func test_hits_strongest_in_the_hall() -> void:
	var t := Flow.build([TRAP, OTHER])
	var mine := Flow.creature()
	var far := Flow.creature(0.0, Flow.HP * 2.0)
	assert_true(Flow.fire(t[0]))
	assert_eq(mine.hp, Flow.HP)
	assert_false(mine.has_status(BRITTLE))
	assert_almost_eq(far.hp, Flow.HP * 2.0 - _param("damage"), EPS, "premia nie dziala na sama prase")
	assert_almost_eq(far.status_power(BRITTLE), _param("brittle"), EPS)
	var s: Dictionary = _rec.call("of", "creature_status")[0]
	assert_eq([s["victim"], s["status"], s["duration_s"]], [far.id, "brittle", _param("brittle_s")])


func test_waits_loaded_for_a_target() -> void:
	var m: MachineSystem.MachineInst = Flow.build([TRAP])[0]
	assert_false(Flow.fire(m), "pusta sala")
	var v := Flow.creature()
	GameAPI.advance(1)
	assert_true(v.has_status(BRITTLE))


func test_every_trap_uses_the_crack_until_it_closes() -> void:
	var t := Flow.build([TRAP, OTHER])
	var v := Flow.creature()
	Flow.fire(t[0])
	var before := v.hp
	Run.traps.hurt(v, 100.0, t[1], &"single")
	assert_almost_eq(before - v.hp, 100.0 * (1.0 + _param("brittle")), EPS, "cios innej pulapki")
	Flow.seconds(_param("brittle_s") + 0.1)
	assert_false(v.has_status(BRITTLE))
	before = v.hp
	Run.traps.hurt(v, 100.0, t[1], &"single")
	assert_almost_eq(before - v.hp, 100.0, EPS, "po czasie pancerz znow caly")


func test_second_press_renews_without_stacking() -> void:
	var m: MachineSystem.MachineInst = Flow.build([TRAP])[0]
	var v := Flow.creature()
	Flow.fire(m)
	Flow.seconds(_param("brittle_s") * 0.5)
	Flow.fire(m)
	assert_almost_eq(v.status_power(BRITTLE), _param("brittle"), EPS)
	Flow.seconds(_param("brittle_s") * 0.75)
	assert_true(v.has_status(BRITTLE), "liczy od drugiego zgniecenia")


func test_kills_weak_target_without_status() -> void:
	var m: MachineSystem.MachineInst = Flow.build([TRAP])[0]
	var v := Flow.creature(0.0, _param("damage") * 0.5)
	Flow.fire(m)
	assert_eq(Run.chute.ring_of(v.id), -1)
	assert_eq(_rec.call("count", "creature_status"), 0)
	var hit: Dictionary = _rec.call("of", "trap_hit")[0]
	assert_eq([hit["effect"], hit["killed"]], ["ability:armor_press", true])


func test_boss_cracks_for_full_time() -> void:
	var t := Flow.build([TRAP, OTHER])
	Flow.creature()
	var boss := Flow.creature(0.0, Flow.HP * 2.0)
	boss.boss = &"mini"
	Flow.fire(t[0])
	assert_lt(boss.hp, Flow.HP * 2.0)
	Flow.seconds(_param("brittle_s") * 0.9)
	assert_true(boss.has_status(BRITTLE), "bossowi skracaja sie tylko stun, hold i odrzut")


## Ta sama walka z umiejetnoscia i bez: zgniecenie i nastepne uderzenie w pekniety pancerz.
func test_changes_the_fight() -> void:
	var with_it := _fight_damage()
	Flow.stop()
	Flow.start(TRAP, {"phase.traps.abilities": false})
	var without := _fight_damage()
	assert_almost_eq(without, _strike() * (_hits_needed() + 1), EPS)
	assert_almost_eq(with_it - without, _param("damage") + _strike() * _param("brittle"), EPS)


func _fight_damage() -> float:
	Flow.build([TRAP])
	var v := Flow.creature()
	Flow.seconds(_strikes_s(_hits_needed() + 1))
	return Flow.HP - v.hp
