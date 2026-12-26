# Umiejetnosc Zegara Pokuty: Zatrzymana godzina.
extends GutTest

const Flow := preload("res://tests/fixtures/ability_flow.gd")
const Recorder := preload("res://tests/fixtures/event_recorder.gd")
const TRAP := "penance_clock"
const PRESS := "horn_crusher"  # zwykla pulapka, ktora bije co kilka sekund
const FAR := 1000.0  # ticki drogi: stwor nie dojdzie w czasie testu

var _rec: RefCounted = null


func before_each() -> void:
	Flow.start(TRAP)
	_rec = Recorder.new([&"trap_ability_ready", &"trap_ability_cast", &"trap_ability_ended", &"zone_spawned",
		&"zone_ended", &"trap_hit"])


func after_each() -> void:
	_rec.call("stop")
	Flow.stop()


func _param(name: String) -> float:
	return float(DB.trap_ability(TRAP)["params"][name])


func _trigger(name: String) -> float:
	return float(DB.trap_ability(TRAP)["trigger"][name])


func _duration() -> float:
	return float(DB.trap_ability(TRAP)["duration_s"])


## Ten sam uklad (zegar + prasa, stwor bijacy zegar, stwor w drodze) ze strefa albo bez; zmiany przez `s` sekund.
func _play(stopped: bool, s: float) -> Dictionary:
	Flow.start(TRAP)
	var t := Flow.build([TRAP, PRESS])
	Flow.creature(1.0)
	var walker := Flow.creature(1.0)
	walker.walk_left = FAR
	if stopped:
		assert_true(Flow.fire(t[0]))
	else:
		GameAPI.advance(2)
	var hp: float = t[0].hp
	var walk := walker.walk_left
	var work: int = t[1].work_left_ticks
	var sand := Hourglass.sand_s()
	Flow.seconds(s)
	return {"loss": hp - t[0].hp, "walk": walk - walker.walk_left, "work": work - t[1].work_left_ticks,
		"sand": sand - Hourglass.sand_s()}


func test_fires_by_itself_and_again() -> void:
	var m: MachineSystem.MachineInst = Flow.build([TRAP])[0]
	var v := Flow.creature()
	Flow.seconds(_trigger("first_s") - 0.2)
	assert_eq(_rec.call("count", "trap_ability_cast"), 0)
	Flow.seconds(0.4)
	assert_eq(_rec.call("count", "trap_ability_cast"), 1)
	var cast: Dictionary = _rec.call("of", "trap_ability_cast")[0]
	assert_eq([cast["machine"], cast["trap"], cast["ability"]], [m.id, TRAP, "stopped_hour"])
	assert_eq([cast["targets"], cast["machines"], cast["duration"]], [[v.id], [m.id], _duration()])
	assert_eq(cast["pos"]["cell"], m.cells[0])
	var zone: Dictionary = Run.snapshot()["zones"][0]
	assert_eq([zone["kind"], zone["machine"], zone["everywhere"], zone["hp_max"]], ["time", m.id, true, 0])
	assert_true(Flow.json(m)["ability"]["active"])
	# zegar laduje sie od nowa dopiero po koncu strefy
	Flow.seconds(_duration() + _trigger("every_s") - 0.6)
	assert_eq(_rec.call("count", "trap_ability_cast"), 1)
	Flow.seconds(0.8)
	assert_eq(_rec.call("count", "trap_ability_cast"), 2, "odnawia sie")


func test_waits_loaded_for_a_target() -> void:
	var m: MachineSystem.MachineInst = Flow.build([TRAP])[0]
	assert_false(Flow.fire(m), "pusta sala")
	assert_eq(Flow.json(m)["ability"]["ready_in_s"], 0.0)
	assert_true(Run.traps.field.zones.is_empty())
	Flow.creature()
	GameAPI.advance(1)
	assert_eq(Run.traps.field.zones.size(), 1)


func test_changes_the_fight_but_not_the_sand() -> void:
	var s := _duration() / 2.0  # prasa nie zdazy uderzyc, wiec widac samo ladowanie
	var ticks := DB.balance.s_to_ticks(s)
	var aura := 1.0 - (DB.machine(StringName(TRAP)) as MachineDef).power
	var without := _play(false, s)
	var with := _play(true, s)
	# bez strefy dziala sama aura zegara
	assert_almost_eq(float(without["loss"]), s * aura, 0.1)
	assert_almost_eq(float(with["loss"]), s * (1.0 - _param("slow")), 0.1, "ciosy")
	assert_almost_eq(float(without["walk"]), ticks * aura, 1.0)
	assert_almost_eq(float(with["walk"]), ticks * (1.0 - _param("slow")), 1.0, "marsz")
	assert_almost_eq(float(without["work"]), float(ticks), 1.0)
	assert_almost_eq(float(with["work"]), ticks * (1.0 + _param("haste")), 1.0, "ladowanie sasiada")
	assert_gt(float(without["sand"]), 0.0)
	assert_almost_eq(float(with["sand"]), float(without["sand"]), 0.001, "piasek plynie normalnie")


func test_press_strikes_sooner() -> void:
	var hits: Array = []
	for stopped: bool in [false, true]:
		Flow.start(TRAP)
		var t := Flow.build([TRAP, PRESS])
		Flow.creature()
		if stopped:
			assert_true(Flow.fire(t[0]))
		else:
			GameAPI.advance(2)
		_rec.call("clear")
		Flow.seconds((DB.machine(StringName(PRESS)) as MachineDef).work_time_s * 0.75)
		hits.append(_rec.call("count", "trap_hit"))
	assert_eq(hits, [0, 1])


func test_covers_whole_hall_and_later_arrivals() -> void:
	var t := Flow.build([TRAP, "relic_mill", "relic_mill", "relic_mill"])
	Flow.creature(1.0)
	Flow.fire(t[0])
	for i in 3:
		Flow.creature(1.0)  # spadly juz w trakcie; ostatni stoi trzy miejsca od zegara
	var before: float = t[3].hp
	Flow.seconds(2.0)
	assert_almost_eq(before - t[3].hp, 2.0 * (1.0 - _param("slow")), 0.1)
	for m: MachineSystem.MachineInst in t:
		assert_almost_eq(Run.traps.field.machine_mod(m, &"haste"), _param("haste"), 0.001)


func test_expires_and_all_returns_to_normal() -> void:
	var t := Flow.build([TRAP, PRESS])
	var v := Flow.creature(1.0)
	Flow.fire(t[0])
	Flow.seconds(_duration() - 0.1)
	assert_eq(Run.traps.field.zones.size(), 1)
	Flow.seconds(0.2)
	assert_true(Run.traps.field.zones.is_empty())
	assert_eq(_rec.call("of", "zone_ended")[0]["reason"], "expired")
	assert_eq(_rec.call("count", "trap_ability_ended"), 1)
	assert_eq(_rec.call("of", "trap_ability_ended")[0]["reason"], "expired")
	assert_false(Flow.json(t[0])["ability"]["active"])
	assert_eq(Run.traps.field.creature_mod(v, &"slow"), 0.0)
	assert_eq(Run.traps.field.machine_mod(t[1], &"haste"), 0.0)


func test_boss_is_slowed_fully() -> void:
	var m: MachineSystem.MachineInst = Flow.build([TRAP])[0]
	var v := Flow.creature(1.0)
	v.boss = &"mini"
	Flow.fire(m)
	var hp := m.hp
	Flow.seconds(2.0)
	assert_almost_eq(hp - m.hp, 2.0 * (1.0 - _param("slow")), 0.1)


func test_broken_clock_drops_the_zone() -> void:
	var t := Flow.build([TRAP, "relic_mill"])
	Flow.creature()
	Flow.fire(t[0])
	Run.machines.break_down(t[0])
	GameAPI.advance(1)
	assert_true(Run.traps.field.zones.is_empty())
	assert_eq(_rec.call("of", "trap_ability_ended")[0]["reason"], "broken")
	Flow.seconds(_trigger("first_s") + 1.0)
	assert_eq(_rec.call("count", "trap_ability_cast"), 1, "zepsuty sie nie laduje")
