# Umiejetnosc Generatora pieczeci: Sciana pieczeci (wzor testu dla pozostalych umiejetnosci).
extends GutTest

const Flow := preload("res://tests/fixtures/ability_flow.gd")
const Recorder := preload("res://tests/fixtures/event_recorder.gd")
const TRAP := "seal_generator"

var _rec: RefCounted = null


func before_each() -> void:
	Flow.start(TRAP)
	_rec = Recorder.new([&"trap_ability_ready", &"trap_ability_cast", &"trap_ability_ended", &"zone_spawned", &"zone_hit",
		&"zone_ended", &"creature_status"])


func after_each() -> void:
	_rec.call("stop")
	Flow.stop()


func _param(name: String) -> float:
	return float(DB.trap_ability(TRAP)["params"][name])


func test_fires_by_itself_and_reports() -> void:
	var m: MachineSystem.MachineInst = Flow.build([TRAP])[0]
	var v := Flow.creature()
	Flow.seconds(float(DB.trap_ability(TRAP)["trigger"]["first_s"]) + 0.1)
	var cast: Dictionary = _rec.call("of", "trap_ability_cast")[0]
	assert_eq([cast["machine"], cast["trap"], cast["ability"], cast["targets"]], [m.id, TRAP, "seal_wall", [v.id]])
	assert_eq(cast["pos"]["cell"], m.cells[0])
	assert_eq(_rec.call("count", "trap_ability_ready"), 1)
	var zone: Dictionary = Run.snapshot()["zones"][0]
	assert_eq([zone["kind"], zone["machine"], zone["hp"]], ["wall", m.id, int(_param("hp"))])
	assert_true(Flow.json(m)["ability"]["active"])


func test_waits_loaded_for_a_target() -> void:
	var m: MachineSystem.MachineInst = Flow.build([TRAP])[0]
	assert_false(Flow.fire(m), "pusta sala")
	assert_eq(Flow.json(m)["ability"]["ready_in_s"], 0.0)
	Flow.creature()
	GameAPI.advance(1)
	assert_eq(Run.traps.field.zones.size(), 1)


func test_wall_takes_hits_for_neighbours_only() -> void:
	# relic_mill nie bije; pulapka 2 jest dwa miejsca dalej
	var t := Flow.build([TRAP, "relic_mill", "relic_mill"])
	for i in t.size():
		Flow.creature(1.0)
	assert_true(Flow.fire(t[0]))
	var before := t.map(func(m: MachineSystem.MachineInst) -> float: return m.hp)
	Flow.seconds(2.0)
	assert_eq([t[0].hp, t[1].hp], [before[0], before[1]])
	assert_lt(t[2].hp, before[2])
	assert_almost_eq(Run.traps.field.zones[0].hp, _param("hp") - 4.0, 0.2, "2 stwory × 1 na s × 2 s")


func test_wall_stops_walkers() -> void:
	var m: MachineSystem.MachineInst = Flow.build([TRAP])[0]
	var v := Flow.creature(1.0)
	v.walk_left = 50.0
	Flow.fire(m)
	var left := v.walk_left
	Flow.seconds(1.0)
	assert_eq(v.walk_left, left)


func test_broken_wall_stuns() -> void:
	var m: MachineSystem.MachineInst = Flow.build([TRAP])[0]
	var v := Flow.creature(_param("hp") * 2.0)
	Flow.fire(m)
	Flow.seconds(0.7)
	assert_true(Run.traps.field.zones.is_empty())
	assert_eq(_rec.call("of", "zone_ended")[0]["reason"], "broken")
	assert_eq(_rec.call("of", "trap_ability_ended")[0]["reason"], "zone_gone")
	assert_gt(_rec.call("count", "zone_hit"), 0)
	assert_true(v.has_status(&"stun"))
	var hp := m.hp
	Flow.seconds(1.0)
	assert_eq(m.hp, hp, "ogluszony nie bije")


func test_wall_expires_and_stuns() -> void:
	var m: MachineSystem.MachineInst = Flow.build([TRAP])[0]
	var v := Flow.creature()
	Flow.fire(m)
	Flow.seconds(float(DB.trap_ability(TRAP)["duration_s"]) + 0.1)
	assert_true(Run.traps.field.zones.is_empty())
	assert_eq(_rec.call("of", "trap_ability_ended")[0]["reason"], "expired")
	assert_true(v.has_status(&"stun"))


func test_broken_trap_drops_its_wall() -> void:
	var t := Flow.build([TRAP, "relic_mill"])
	Flow.creature()
	Flow.fire(t[0])
	Run.machines.break_down(t[0])
	GameAPI.advance(1)
	assert_true(Run.traps.field.zones.is_empty())
	assert_eq(_rec.call("count", "creature_status"), 0)


## Zycie pulapki po 5 s bicia (ta sama sala, ze sciana albo bez).
func _hp_lost(with_wall: bool) -> float:
	Flow.stop()
	Flow.start(TRAP if with_wall else "brak")
	var m: MachineSystem.MachineInst = Flow.build([TRAP])[0]
	Flow.creature(2.0)
	GameAPI.advance(1)
	var before := m.hp
	if with_wall:
		assert_true(Flow.fire(m))
		before = m.hp
	Flow.seconds(5.0)
	return before - m.hp


func test_wall_changes_the_fight() -> void:
	assert_almost_eq(_hp_lost(false), 10.0, 0.2, "2 na s × 5 s")
	assert_eq(_hp_lost(true), 0.0)


func test_comes_back_after_full_charge() -> void:
	var m: MachineSystem.MachineInst = Flow.build([TRAP])[0]
	Flow.creature()
	var d := DB.trap_ability(TRAP)
	Flow.fire(m)
	Flow.seconds(float(d["duration_s"]) + 0.1)
	assert_eq(_rec.call("count", "trap_ability_ended"), 1)
	Flow.seconds(float(d["trigger"]["every_s"]) - 1.0)
	assert_eq(_rec.call("count", "trap_ability_cast"), 1, "laduje sie od konca dzialania")
	Flow.seconds(1.1)
	assert_eq(_rec.call("count", "trap_ability_cast"), 2)
	assert_eq(Run.traps.field.zones[0].hp, _param("hp"), "nowa sciana jest cala")


func test_boss_is_stunned_shorter() -> void:
	var m: MachineSystem.MachineInst = Flow.build([TRAP])[0]
	var v := Flow.creature()
	v.boss = &"test"
	Flow.fire(m)
	Flow.seconds(float(DB.trap_ability(TRAP)["duration_s"]) + 0.1)
	var part := float(DB.balance.get_value("phase.traps.boss_hold_mult"))
	assert_almost_eq(float(_rec.call("of", "creature_status")[0]["duration_s"]), _param("stun_s") * part, 0.001)


func test_trap_repaired_behind_the_wall_was_not_covered() -> void:
	var t := Flow.build([TRAP, "relic_mill"])
	Run.machines.break_down(t[1])
	var first := Flow.creature()
	var second := Flow.creature()
	assert_true(Flow.fire(t[0]))
	assert_eq(Run.traps.field.zones[0].cells, [t[0].cells[0]] as Array[int])
	Run.traps.field.revive(t[1], 1.0)
	Flow.seconds(float(DB.trap_ability(TRAP)["duration_s"]) + 0.1)
	assert_true(first.has_status(&"stun"))
	assert_false(second.has_status(&"stun"), "stoi przy naprawionej, tam sciany nie bylo")


func test_wave_end_takes_the_wall_without_stun() -> void:
	var m: MachineSystem.MachineInst = Flow.build([TRAP])[0]
	Flow.creature()
	Flow.fire(m)
	Run.traps.field.leave_battle()
	assert_true(Run.traps.field.zones.is_empty())
	assert_eq(_rec.call("of", "trap_ability_ended")[0]["reason"], "wave_end")
	assert_eq(_rec.call("count", "creature_status"), 0)


func test_description_has_numbers_from_data() -> void:
	var text := TextFmt.text(DB.trap_ability(TRAP))
	assert_false(text.contains("{"), text)
	assert_true(text.contains(str(int(_param("hp")))), text)
