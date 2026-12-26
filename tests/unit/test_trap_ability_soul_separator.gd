# Umiejetnosc Separatora dusz: Rozdarcie (czesc zycia najsilniejszego przechodzi ciosem na drugiego).
extends GutTest

const Flow := preload("res://tests/fixtures/ability_flow.gd")
const Recorder := preload("res://tests/fixtures/event_recorder.gd")
const TRAP := "soul_separator"
const EFFECT := "ability:torn_soul"
const MARGIN_S := 0.1

var _rec: RefCounted = null


func before_each() -> void:
	Flow.start(TRAP)
	_rec = Recorder.new([&"trap_ability_ready", &"trap_ability_cast", &"trap_ability_ended", &"trap_hit",
		&"enemy_killed"])


func after_each() -> void:
	_rec.call("stop")
	Flow.stop()


func _param(name: String) -> float:
	return float(DB.trap_ability(TRAP)["params"][name])


func _trigger(name: String) -> float:
	return float(DB.trap_ability(TRAP)["trigger"][name])


## Uderzenia samej umiejetnosci (bez zwyklego dobijania pulapki).
func _tears() -> Array:
	return (_rec.call("of", "trap_hit") as Array).filter(func(p: Dictionary) -> bool: return p["effect"] == EFFECT)


## Zabici w `s` sekund: dwa nadgryzione stwory tuz nad progiem zwyklego dobicia.
func _kills(on: bool, s: float) -> int:
	Flow.stop()
	Flow.start(TRAP, {"phase.traps.abilities": on})
	var m: MachineSystem.MachineInst = Flow.build([TRAP])[0]
	var limit := TrapSystem.def_of(m).power * Flow.HP
	for i in 2:
		Flow.creature().hp = limit * 1.1
	var before := Run.kills
	Flow.seconds(s)
	return Run.kills - before


func test_fires_by_itself_and_reports() -> void:
	var m: MachineSystem.MachineInst = Flow.build([TRAP])[0]
	var weak := Flow.creature(0.0, 400.0)
	var top := Flow.creature(0.0, 1000.0)
	var mid := Flow.creature(0.0, 600.0)
	Flow.seconds(_trigger("first_s") - MARGIN_S)
	assert_eq(_rec.call("count", "trap_ability_cast"), 0, "jeszcze sie laduje")
	Flow.seconds(2.0 * MARGIN_S)
	assert_eq(_rec.call("count", "trap_ability_ready"), 1)
	assert_eq(_rec.call("count", "trap_ability_cast"), 1)
	var cast: Dictionary = _rec.call("of", "trap_ability_cast")[0]
	assert_eq([cast["machine"], cast["trap"], cast["ability"]], [m.id, TRAP, "torn_soul"])
	assert_eq(cast["targets"], [top.id, mid.id], "najpierw rozdzierany, potem trafiony dusza")
	assert_eq(cast["duration"], 0.0)
	assert_eq(weak.hp, 400.0, "trzeci nietkniety")


func test_same_points_hit_the_second() -> void:
	var m: MachineSystem.MachineInst = Flow.build([TRAP])[0]
	var top := Flow.creature(0.0, 1000.0)
	var mid := Flow.creature(0.0, 600.0)
	var souls := Run.souls
	assert_true(Flow.fire(m))
	var cut := 1000.0 * _param("cut")
	assert_almost_eq(top.hp, 1000.0 - cut, 0.01)
	assert_almost_eq(mid.hp, 600.0 - cut, 0.01)
	assert_eq(_tears().map(func(p: Dictionary) -> int: return p["damage"]), [int(cut), int(cut)])
	assert_eq(Run.souls, souls, "bez Dusz")


func test_cuts_current_life_regardless_of_states() -> void:
	var m: MachineSystem.MachineInst = Flow.build([TRAP, "relic_mill"])[0]  # Mlyn dodaje obrazen sasiadom
	var top := Flow.creature(0.0, 2000.0)
	top.hp = 1000.0
	var mid := Flow.creature(0.0, 800.0)
	Run.traps.field.add_status(top, &"brittle", 5.0, 0.5, m.id)
	Run.traps.field.add_status(mid, &"weak", 5.0, 0.5, m.id)
	assert_true(Flow.fire(m))
	assert_almost_eq(top.hp, 1000.0 * (1.0 - _param("cut")), 0.01)
	assert_almost_eq(mid.hp, 800.0 - 1000.0 * _param("cut"), 0.01)


func test_boss_loses_smaller_part() -> void:
	var m: MachineSystem.MachineInst = Flow.build([TRAP])[0]
	var boss := Flow.creature(0.0, 1000.0)
	boss.boss = &"mini"
	var other := Flow.creature(0.0, 500.0)
	assert_true(Flow.fire(m))
	var cut := 1000.0 * _param("boss_cut")
	assert_almost_eq(boss.hp, 1000.0 - cut, 1.0)
	assert_almost_eq(other.hp, 500.0 - cut, 1.0)


func test_lone_creature_is_still_torn() -> void:
	var m: MachineSystem.MachineInst = Flow.build([TRAP])[0]
	var v := Flow.creature(0.0, 1000.0)
	assert_true(Flow.fire(m))
	assert_almost_eq(v.hp, 1000.0 * (1.0 - _param("cut")), 0.01)
	assert_eq(_tears().size(), 1)


func test_torn_soul_can_kill_the_second() -> void:
	var m: MachineSystem.MachineInst = Flow.build([TRAP])[0]
	Flow.creature(0.0, 1000.0)
	var small := Flow.creature(0.0, 1000.0 * _param("cut") * 0.5)
	var souls := Run.souls
	assert_true(Flow.fire(m))
	assert_eq(_rec.call("of", "enemy_killed").map(func(p: Dictionary) -> int: return p["victim"]), [small.id])
	assert_eq(Run.souls, souls, "zabicie dusza nie daje Dusz")


func test_waits_loaded_for_a_target() -> void:
	var m: MachineSystem.MachineInst = Flow.build([TRAP])[0]
	assert_false(Flow.fire(m), "pusta sala")
	assert_eq(Flow.json(m)["ability"]["ready_in_s"], 0.0)
	var v := Flow.creature(0.0, 1000.0)
	GameAPI.advance(1)
	assert_lt(v.hp, 1000.0)


func test_tears_again_after_full_interval() -> void:
	Flow.build([TRAP])
	var v := Flow.creature(0.0, 1000.0)
	Flow.seconds(_trigger("first_s") + _trigger("every_s") - MARGIN_S)
	assert_eq(_rec.call("count", "trap_ability_cast"), 1)
	Flow.seconds(2.0 * MARGIN_S)
	assert_eq(_rec.call("count", "trap_ability_cast"), 2)
	assert_almost_eq(v.hp, 1000.0 * pow(1.0 - _param("cut"), 2.0), 1.0, "czesc obecnego zycia")
	assert_eq(_rec.call("count", "trap_ability_ended"), 0, "jednorazowa")


func test_changes_the_fight() -> void:
	var s := _trigger("first_s") + 3.0  # rozdarcie i co najmniej jedno zwykle uderzenie po nim
	assert_eq(_kills(false, s), 0, "bez umiejetnosci stoja nad progiem dobicia")
	assert_gt(_kills(true, s), 0, "rozdarcie spycha je pod prog")
