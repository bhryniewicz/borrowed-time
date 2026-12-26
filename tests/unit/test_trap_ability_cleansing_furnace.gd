# Umiejetnosc Pieca oczyszczenia: Wypalony krag. Piec sam bije cala sale, wiec obrazenia kregu i podpalenia licza sie
# ze zdarzen trap_hit (effect ability:*). Stwor k stoi przy pulapce k modulo liczba dzialajacych.
extends GutTest

const Flow := preload("res://tests/fixtures/ability_flow.gd")
const Recorder := preload("res://tests/fixtures/event_recorder.gd")
const TRAP := "cleansing_furnace"
const PLAIN := "sin_archive"  # nie bije, nie leczy i nie wzmacnia sasiadow
const RING := "ability:burning_circle"
const BURN := "ability:burn"

var _rec: RefCounted = null


func before_each() -> void:
	Flow.start(TRAP)
	_rec = Recorder.new([&"trap_ability_ready", &"trap_ability_cast", &"trap_ability_ended", &"zone_spawned",
		&"zone_ended", &"creature_status", &"trap_hit", &"enemy_killed"])


func after_each() -> void:
	_rec.call("stop")
	Flow.stop()


func _param(name: String) -> float:
	return float(DB.trap_ability(TRAP)["params"][name])


func _duration() -> float:
	return float(DB.trap_ability(TRAP)["duration_s"])


## Obrazenia, ktore stwor dostal od `effect`.
func _dealt(v: VictimSystem.VictimInst, effect: String) -> int:
	var out := 0
	for h: Dictionary in _rec.call("of", "trap_hit"):
		if h["victim"] == v.id and h["effect"] == effect:
			out += int(h["damage"])
	return out


func test_fires_by_itself_at_the_most_crowded_trap() -> void:
	var t := Flow.build([PLAIN, PLAIN, TRAP])
	var v: Array = []
	for i in 4:  # przy pulapce 0 stoja dwa: pierscien 0 i 3
		v.append(Flow.creature())
	var first := float(DB.trap_ability(TRAP)["trigger"]["first_s"])
	Flow.seconds(first - 0.2)
	assert_eq(_rec.call("count", "trap_ability_cast"), 0)
	Flow.seconds(0.4)
	assert_eq(_rec.call("count", "trap_ability_ready"), 1)
	assert_eq(_rec.call("count", "trap_ability_cast"), 1)
	var cast: Dictionary = _rec.call("of", "trap_ability_cast")[0]
	assert_eq([cast["machine"], cast["trap"], cast["ability"]], [t[2].id, TRAP, "burning_circle"])
	assert_eq([cast["targets"], cast["machines"], cast["duration"]], [[v[0].id, v[3].id], [t[0].id], _duration()])
	assert_eq(cast["pos"]["cell"], t[0].cells[0])
	var zone: Dictionary = Run.snapshot()["zones"][0]
	assert_eq([zone["kind"], zone["machine"], zone["cell"], zone["cells"], zone["hp_max"]],
		["ring", t[2].id, t[0].cells[0], [t[0].cells[0]], 0])
	assert_true(Flow.json(t[2])["ability"]["active"])


func test_waits_loaded_for_a_creature() -> void:
	var m: MachineSystem.MachineInst = Flow.build([TRAP])[0]
	assert_false(Flow.fire(m), "pusta sala")
	assert_eq(Flow.json(m)["ability"]["ready_in_s"], 0.0)
	Flow.creature()
	GameAPI.advance(1)
	assert_eq(Run.traps.field.zones.size(), 1)


func test_ring_burns_only_those_inside() -> void:
	var t := Flow.build([PLAIN, TRAP])
	var inside := Flow.creature()
	var outside := Flow.creature()
	var also := Flow.creature()
	assert_true(Flow.fire(t[1]))
	Flow.seconds(_duration())
	var full := roundi(_param("dps") * _duration())
	assert_eq([_dealt(inside, RING), _dealt(also, RING)], [full, full])
	assert_eq(_dealt(outside, RING), 0, "stoi przy piecu, nie w kregu")


func test_survivors_burn_after_it_dies_out() -> void:
	var t := Flow.build([PLAIN, TRAP])
	var inside := Flow.creature()
	var outside := Flow.creature()
	Flow.creature()
	assert_true(Flow.fire(t[1]))
	Flow.seconds(_duration() - 0.2)
	assert_false(inside.has_status(&"burn"), "krag jeszcze trwa")
	Flow.seconds(0.3)
	assert_true(Run.traps.field.zones.is_empty())
	assert_eq(_rec.call("of", "trap_ability_ended")[0]["reason"], "expired")
	assert_true(inside.has_status(&"burn"))
	assert_false(outside.has_status(&"burn"))
	Flow.seconds(_param("burn_s") + 1.0)
	assert_eq(_dealt(inside, BURN), roundi(_param("burn") * _param("burn_s")))
	assert_false(inside.has_status(&"burn"))
	assert_eq(_dealt(outside, BURN), 0)


func test_late_arrival_and_boss_burn_too() -> void:
	var m: MachineSystem.MachineInst = Flow.build([TRAP])[0]
	Flow.creature()
	assert_true(Flow.fire(m))
	Flow.seconds(2.0)
	var boss := Flow.creature()
	boss.boss = &"mini"
	Flow.seconds(2.0)
	assert_eq(_dealt(boss, RING), roundi(_param("dps") * 2.0))
	Flow.seconds(_duration() - 4.0 + 0.1)
	assert_almost_eq(float(_rec.call("of", "creature_status")[1]["duration_s"]), _param("burn_s"), 0.001, "pelny czas")


## Ilu z trzech stworow padlo po `s` sekundach (ta sama sala, z umiejetnoscia albo bez).
func _kills(with_ring: bool, hp: float, s: float) -> int:
	Flow.start(TRAP, {"phase.traps.abilities": with_ring})
	_rec.call("clear")
	var t := Flow.build([PLAIN, TRAP])
	for i in 3:
		Flow.creature(0.0, hp)
	GameAPI.advance(1)
	if with_ring:
		assert_true(Flow.fire(t[1]))
	Flow.seconds(s)
	return _rec.call("count", "enemy_killed")


func test_ring_changes_the_fight() -> void:
	# sam piec (8 co 1 s) nie zabija 80 zycia w 6 s; w kregu stoja dwa stwory z trzech
	assert_eq(_kills(false, 80.0, _duration()), 0)
	assert_eq(_kills(true, 80.0, _duration()), 2)


func test_comes_back_after_full_charge() -> void:
	var m: MachineSystem.MachineInst = Flow.build([TRAP])[0]
	Flow.creature(0.0, 5000.0)
	assert_true(Flow.fire(m))
	Flow.seconds(_duration() + 0.1)
	assert_eq(_rec.call("count", "trap_ability_ended"), 1)
	Flow.seconds(float(DB.trap_ability(TRAP)["trigger"]["every_s"]) - 1.0)
	assert_eq(_rec.call("count", "trap_ability_cast"), 1, "laduje sie od konca dzialania")
	Flow.seconds(1.1)
	assert_eq(_rec.call("count", "trap_ability_cast"), 2)


func test_ring_stays_when_its_trap_breaks() -> void:
	var t := Flow.build([PLAIN, TRAP])
	var v := Flow.creature()
	Flow.creature()
	Flow.creature()
	assert_true(Flow.fire(t[1]))
	Run.machines.break_down(t[0])
	Flow.seconds(_duration() + 0.1)
	assert_eq(_dealt(v, RING), 0, "stwory przeszly do pieca")
	assert_eq(_rec.call("of", "trap_ability_ended")[0]["reason"], "expired")
	assert_false(v.has_status(&"burn"))


func test_broken_furnace_and_wave_end_do_not_ignite() -> void:
	var t := Flow.build([PLAIN, TRAP])
	Flow.creature()
	assert_true(Flow.fire(t[1]))
	Run.machines.break_down(t[1])
	GameAPI.advance(1)
	assert_true(Run.traps.field.zones.is_empty())
	assert_eq(_rec.call("of", "trap_ability_ended")[0]["reason"], "broken")
	Run.traps.field.revive(t[1], 1.0)
	assert_true(Flow.fire(t[1]))
	Run.traps.field.leave_battle()
	assert_true(Run.traps.field.zones.is_empty())
	assert_eq(_rec.call("of", "trap_ability_ended")[1]["reason"], "wave_end")
	assert_eq(_rec.call("count", "creature_status"), 0)


func test_description_has_numbers_from_data() -> void:
	var text := TextFmt.text(DB.trap_ability(TRAP))
	assert_false(text.contains("{"), text)
	assert_true(text.contains(str(int(_param("dps")))), text)
