# Umiejetnosc Rozdzielacza klatw: Pieczec zwierciadlana. Rozdzielacz sam dzieli ciosy w sasiadow po rowno.
extends GutTest

const Flow := preload("res://tests/fixtures/ability_flow.gd")
const Recorder := preload("res://tests/fixtures/event_recorder.gd")
const TRAP := "curse_splitter"
const OTHER := "sin_archive"

var _rec: RefCounted = null


func before_each() -> void:
	Flow.start(TRAP)
	_rec = Recorder.new([&"trap_ability_ready", &"trap_ability_cast", &"trap_ability_ended", &"zone_ended", &"trap_hit"])


func after_each() -> void:
	_rec.call("stop")
	Flow.stop()


func _param(name: String) -> float:
	return float(DB.trap_ability(TRAP)["params"][name])


func _wound(m: MachineSystem.MachineInst, part: float) -> void:
	m.hp = m.hp_max * part


func test_fires_by_itself_below_threshold() -> void:
	var m: MachineSystem.MachineInst = Flow.build([TRAP])[0]
	var v := Flow.creature()
	var pct := float(DB.trap_ability(TRAP)["trigger"]["pct"])
	_wound(m, pct)
	Flow.seconds(1.0)
	assert_eq(_rec.call("count", "trap_ability_ready"), 0, "rowno na progu jeszcze nie")
	_wound(m, pct - 0.01)
	GameAPI.advance(1)
	var cast: Dictionary = _rec.call("of", "trap_ability_cast")[0]
	assert_eq([cast["machine"], cast["trap"], cast["ability"], cast["targets"], cast["machines"]],
		[m.id, TRAP, "mirror_seal", [v.id], [m.id]])
	var zone: Dictionary = Run.snapshot()["zones"][0]
	assert_eq([zone["kind"], zone["cell"], zone["hp"]], ["mirror", m.cells[0], int(_param("hp"))])


func test_shields_the_weakest_neighbour() -> void:
	var t := Flow.build([OTHER, TRAP, OTHER])
	for i in t.size():
		Flow.creature()
	_wound(t[0], 0.5)
	_wound(t[1], 0.4)
	_wound(t[2], 0.2)
	GameAPI.advance(1)
	var cast: Dictionary = _rec.call("of", "trap_ability_cast")[0]
	assert_eq([cast["machine"], cast["machines"], cast["pos"]["cell"]], [t[1].id, [t[2].id], t[2].cells[0]])
	assert_eq(Run.traps.field.zones[0].cells, [t[2].cells[0]] as Array[int])


func test_ignores_a_trap_out_of_reach() -> void:
	var t := Flow.build([TRAP, OTHER, OTHER])
	for i in t.size():
		Flow.creature()
	_wound(t[2], 0.2)
	Flow.seconds(1.0)
	assert_eq(_rec.call("count", "trap_ability_ready"), 0)


func test_waits_loaded_until_someone_stands_there() -> void:
	var t := Flow.build([TRAP, OTHER])
	_wound(t[1], 0.3)
	Flow.creature()
	Flow.seconds(1.0)
	assert_eq(_rec.call("count", "trap_ability_cast"), 0, "stwor stoi przy zdrowej")
	assert_eq(Flow.json(t[0])["ability"]["ready_in_s"], 0.0)
	Flow.creature()
	GameAPI.advance(1)
	assert_eq(_rec.call("count", "trap_ability_cast"), 1)


func test_loaded_mirror_is_not_wasted_on_a_repaired_trap() -> void:
	var m: MachineSystem.MachineInst = Flow.build([TRAP])[0]
	_wound(m, 0.3)
	GameAPI.advance(1)
	_wound(m, 1.0)
	Flow.creature()
	Flow.seconds(1.0)
	assert_eq(_rec.call("count", "trap_ability_cast"), 0)
	_wound(m, 0.3)
	GameAPI.advance(1)
	assert_eq(_rec.call("count", "trap_ability_cast"), 1)


## [zycie stracone przez pulapke, zycie stracone przez stwora] po 5 s bicia 2/s.
func _fight(with_mirror: bool) -> Array[float]:
	Flow.stop()
	Flow.start(TRAP if with_mirror else "brak")
	var m: MachineSystem.MachineInst = Flow.build([TRAP])[0]
	var v := Flow.creature(2.0)
	_wound(m, 0.5)
	GameAPI.advance(1)
	assert_eq(Run.traps.field.zones.size(), 1 if with_mirror else 0)
	var before := m.hp
	Flow.seconds(5.0)
	return [before - m.hp, Flow.HP - v.hp]


func test_mirror_changes_the_fight() -> void:
	var plain := _fight(false)
	assert_almost_eq(plain[0], 10.0, 0.2, "2 na s × 5 s")
	assert_eq(plain[1], 0.0)
	var mirror := _fight(true)
	assert_almost_eq(mirror[0], 10.0 * (1.0 - _param("absorb")), 0.2)
	# ostatni puls moze jeszcze czekac: najwyzej 1 s kolcow
	assert_between(mirror[1], 4.0 * 2.0 * _param("thorns") - 0.2, 5.0 * 2.0 * _param("thorns") + 0.2)
	assert_eq(_rec.call("of", "trap_hit")[0]["effect"], "ability:thorns")


func test_mirror_can_kill_the_attacker() -> void:
	var m: MachineSystem.MachineInst = Flow.build([TRAP])[0]
	var v := Flow.creature(2.0, 5.0)
	_wound(m, 0.5)
	Flow.seconds(4.0)
	assert_eq(Run.chute.ring_of(v.id), -1)


func test_heavy_blows_break_the_mirror() -> void:
	var m: MachineSystem.MachineInst = Flow.build([TRAP])[0]
	Flow.creature(_param("hp"))
	_wound(m, 0.5)
	Flow.seconds(1.0 / _param("absorb") + 0.2)
	assert_eq(_rec.call("of", "zone_ended")[0]["reason"], "broken")
	assert_eq(_rec.call("of", "trap_ability_ended")[0]["reason"], "zone_gone")
	assert_false(MachineHealth.is_broken(m))


func test_expires_and_returns_after_cooldown() -> void:
	var m: MachineSystem.MachineInst = Flow.build([TRAP])[0]
	var v := Flow.creature()
	_wound(m, 0.5)
	GameAPI.advance(1)
	var d := DB.trap_ability(TRAP)
	Flow.seconds(float(d["duration_s"]) + 0.1)
	assert_eq(_rec.call("of", "trap_ability_ended")[0]["reason"], "expired")
	assert_true(Run.traps.field.zones.is_empty())
	v.attack = 1.0
	var hp := v.hp
	Flow.seconds(float(d["trigger"]["cooldown_s"]) - 1.0)
	assert_eq(v.hp, hp, "bez lustra nic nie wraca")
	assert_eq(_rec.call("count", "trap_ability_cast"), 1)
	Flow.seconds(1.2)
	assert_eq(_rec.call("count", "trap_ability_cast"), 2)


func test_mirror_goes_with_the_trap_it_guards() -> void:
	var t := Flow.build([TRAP, OTHER])
	Flow.creature()
	Flow.creature()
	_wound(t[1], 0.3)
	GameAPI.advance(1)
	assert_eq(Run.traps.field.zones.size(), 1)
	Run.machines.break_down(t[1])
	GameAPI.advance(2)
	assert_true(Run.traps.field.zones.is_empty())
	assert_eq(_rec.call("of", "trap_ability_ended")[0]["reason"], "target_lost")


func test_description_has_numbers_from_data() -> void:
	var text := TextFmt.text(DB.trap_ability(TRAP))
	assert_false(text.contains("{"), text)
	assert_true(text.contains(str(int(_param("hp")))), text)
