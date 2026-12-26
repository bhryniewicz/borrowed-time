# Umiejetnosc Kompresora mgly: Zimna mgla. Kompresor sciaga na siebie stwory sasiadow (taunt), wiec stwory 0 i 1
# stoja przy nim, a stwor 2 przy pulapce 2, poza zasiegiem.
extends GutTest

const Flow := preload("res://tests/fixtures/ability_flow.gd")
const Recorder := preload("res://tests/fixtures/event_recorder.gd")
const TRAP := "mist_compressor"
const PLAIN := "sin_archive"  # nie bije, nie leczy i nie wzmacnia sasiadow
const FAR := 1000.0  # ticki drogi: stwor nie dojdzie w czasie testu

var _rec: RefCounted = null


func before_each() -> void:
	Flow.start(TRAP)
	_rec = Recorder.new([&"trap_ability_ready", &"trap_ability_cast", &"trap_ability_ended", &"zone_spawned",
		&"zone_ended"])


func after_each() -> void:
	_rec.call("stop")
	Flow.stop()


func _param(name: String) -> float:
	return float(DB.trap_ability(TRAP)["params"][name])


func _duration() -> float:
	return float(DB.trap_ability(TRAP)["duration_s"])


func _cooldown() -> float:
	return float(DB.trap_ability(TRAP)["trigger"]["cooldown_s"])


func _crowd() -> int:
	return int(DB.trap_ability(TRAP)["trigger"]["n"])


## Czesc ciosu, ktora zostaje we mgle.
func _left() -> float:
	return (1.0 - _param("blind")) * (1.0 - _param("slow"))


## Ten sam uklad z umiejetnoscia albo bez: strata kompresora i dalekiej pulapki oraz droga idacego przez `s` sekund.
func _play(fog: bool, s: float) -> Dictionary:
	Flow.start(TRAP, {"phase.traps.abilities": fog})
	var t := Flow.build([TRAP, PLAIN, PLAIN, PLAIN])
	var walker := Flow.creature(1.0)
	walker.walk_left = FAR
	for i in 2:
		Flow.creature(1.0)
	GameAPI.advance(2)
	assert_eq(Run.traps.field.zones.size(), 1 if fog else 0)
	var near_hp: float = t[0].hp
	var far_hp: float = t[2].hp
	var walk := walker.walk_left
	Flow.seconds(s)
	return {"near": near_hp - t[0].hp, "far": far_hp - t[2].hp, "walk": walk - walker.walk_left}


func test_crowd_fires_it_by_itself() -> void:
	var t := Flow.build([TRAP, PLAIN, PLAIN])
	var ids: Array = []
	for i in _crowd() - 1:
		ids.append(Flow.creature().id)
	Flow.seconds(2.0)
	assert_eq(_rec.call("count", "trap_ability_ready"), 0, "za malo stworow")
	ids.append(Flow.creature().id)
	GameAPI.advance(2)
	assert_eq(_rec.call("count", "trap_ability_cast"), 1)
	var cast: Dictionary = _rec.call("of", "trap_ability_cast")[0]
	assert_eq([cast["machine"], cast["trap"], cast["ability"]], [t[0].id, TRAP, "cold_fog"])
	assert_eq([cast["targets"], cast["machines"], cast["duration"]], [ids, [t[0].id, t[1].id], _duration()])
	assert_eq(cast["pos"]["cell"], t[0].cells[0])
	var zone: Dictionary = Run.snapshot()["zones"][0]
	assert_eq([zone["kind"], zone["machine"], zone["everywhere"], zone["hp_max"]], ["mist", t[0].id, false, 0])
	assert_eq(zone["cells"], [t[0].cells[0], t[1].cells[0]])
	assert_true(Flow.json(t[0])["ability"]["active"])


func test_creatures_elsewhere_do_not_count() -> void:
	var t := Flow.build([PLAIN, PLAIN, PLAIN, TRAP])
	Flow.creature()
	Flow.creature()  # stoja przy pulapkach 0 i 1, daleko od kompresora
	Flow.seconds(2.0)
	assert_eq(_rec.call("count", "trap_ability_cast"), 0)
	assert_false(Flow.fire(t[3]), "naladowana, ale nie ma kogo objac")
	assert_true(Run.traps.field.zones.is_empty())


func test_fog_changes_the_fight() -> void:
	var s := 4.0
	var without := _play(false, s)
	var with := _play(true, s)
	# przy kompresorze: jeden bije, drugi idzie; przy pulapce 2 bije trzeci
	assert_almost_eq(float(without["near"]), s, 0.1)
	assert_almost_eq(float(with["near"]), s * _left(), 0.1, "ciosy we mgle")
	assert_almost_eq(float(with["far"]), float(without["far"]), 0.01, "poza mgla bez zmian")
	assert_almost_eq(float(without["walk"]), float(DB.balance.s_to_ticks(s)), 1.0)
	assert_almost_eq(float(with["walk"]), DB.balance.s_to_ticks(s) * (1.0 - _param("slow")), 1.0, "marsz")


func test_covers_creatures_at_a_neighbour() -> void:
	# dwa kompresory: pierwszy sciaga wszystkich na siebie, mgle puszcza drugi
	var t := Flow.build([TRAP, TRAP])
	Flow.creature(1.0)
	assert_true(Flow.fire(t[1]))
	var hp: float = t[0].hp
	Flow.seconds(2.0)
	assert_almost_eq(hp - t[0].hp, 2.0 * _left(), 0.1)


func test_late_arrival_and_boss_are_in_the_fog() -> void:
	var m: MachineSystem.MachineInst = Flow.build([TRAP])[0]
	Flow.creature()
	Flow.creature()
	GameAPI.advance(2)
	var boss := Flow.creature(1.0)
	boss.boss = &"mini"
	var hp := m.hp
	Flow.seconds(2.0)
	assert_almost_eq(hp - m.hp, 2.0 * _left(), 0.1)


func test_expires_then_comes_back_after_cooldown() -> void:
	var m: MachineSystem.MachineInst = Flow.build([TRAP])[0]
	var v := Flow.creature()
	Flow.creature()
	GameAPI.advance(2)
	Flow.seconds(_duration() - 0.3)
	assert_eq(Run.traps.field.zones.size(), 1)
	Flow.seconds(0.4)
	assert_true(Run.traps.field.zones.is_empty())
	assert_eq(_rec.call("count", "zone_ended"), 1)
	assert_eq(_rec.call("of", "trap_ability_ended")[0]["reason"], "expired")
	assert_eq(Run.traps.field.creature_mod(v, &"blind"), 0.0)
	assert_eq(Run.traps.field.creature_mod(v, &"slow"), 0.0)
	assert_false(Flow.json(m)["ability"]["active"])
	Flow.seconds(_cooldown() - 0.5)
	assert_eq(_rec.call("count", "trap_ability_cast"), 1, "przerwa trwa, choc tlum stoi")
	Flow.seconds(0.7)
	assert_eq(_rec.call("count", "trap_ability_cast"), 2)


func test_broken_compressor_drops_the_fog() -> void:
	var t := Flow.build([TRAP, PLAIN])
	Flow.creature()
	Flow.creature()
	GameAPI.advance(2)
	assert_eq(Run.traps.field.zones.size(), 1)
	Run.machines.break_down(t[0])
	GameAPI.advance(1)
	assert_true(Run.traps.field.zones.is_empty())
	assert_eq(_rec.call("of", "trap_ability_ended")[0]["reason"], "broken")
