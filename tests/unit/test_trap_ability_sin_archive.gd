# Umiejetnosc Archiwum grzechow: Pieczec progu.
extends GutTest

const Flow := preload("res://tests/fixtures/ability_flow.gd")
const Recorder := preload("res://tests/fixtures/event_recorder.gd")
const TRAP := "sin_archive"
const HIT := "ability:threshold_seal"

var _rec: RefCounted = null


func before_each() -> void:
	Flow.start(TRAP)
	_rec = Recorder.new([&"trap_ability_ready", &"trap_ability_cast", &"trap_ability_ended", &"zone_spawned",
		&"zone_ended", &"creature_status", &"trap_hit"])


func after_each() -> void:
	_rec.call("stop")
	Flow.stop()


func _data() -> Dictionary:
	return DB.trap_ability(TRAP)


func _param(name: String) -> float:
	return float(_data()["params"][name])


func _build() -> MachineSystem.MachineInst:
	return Flow.build([TRAP])[0]


## Stwor staje na progu i od razu schodzi z pierscienia (zwalnia miejsce nastepnym).
func _pass_through() -> VictimSystem.VictimInst:
	var v := Flow.creature()
	Run.chute.take(v.id)
	return v


func test_fires_by_itself_after_n_arrivals() -> void:
	var m := _build()
	GameAPI.advance(1)
	var n := int(_data()["trigger"]["n"])
	for i in n - 1:
		_pass_through()
	Flow.seconds(1.0)
	assert_eq(_rec.call("count", "trap_ability_cast"), 0)
	assert_eq(Flow.json(m)["ability"]["count"], n - 1)
	var last := Flow.creature()
	GameAPI.advance(1)
	var cast: Dictionary = _rec.call("of", "trap_ability_cast")[0]
	assert_eq([cast["machine"], cast["trap"], cast["ability"], cast["machines"], cast["targets"]],
		[m.id, TRAP, "threshold_seal", [m.id], []])
	assert_eq(cast["extra"]["marks"], int(_param("max_marks")))
	var zone: Dictionary = Run.snapshot()["zones"][0]
	assert_eq([zone["kind"], zone["everywhere"], zone["hp_max"]], ["threshold", true, 0])
	assert_true(Flow.json(m)["ability"]["active"])
	assert_eq(last.hp, Flow.HP, "stal juz na sali, stempla nie dostaje")
	assert_false(last.has_status(&"slow"))


func test_waits_loaded_when_nobody_will_come() -> void:
	var m := _build()
	Flow.creature()
	Run.phase.to_spawn = 0
	assert_false(Flow.fire(m))
	assert_eq(Flow.json(m)["ability"]["ready_in_s"], 0.0)
	assert_true(Run.traps.field.zones.is_empty())
	Run.phase.to_spawn = 1
	GameAPI.advance(1)
	assert_eq(_rec.call("count", "trap_ability_cast"), 1)


func test_stamp_hurts_and_slows_the_newcomer() -> void:
	var m := _build()
	assert_true(Flow.fire(m))
	var v := Flow.creature()
	assert_almost_eq(v.hp, Flow.HP - _param("damage"), 0.01)
	assert_eq(v.status_power(&"slow"), _param("slow"))
	var hit: Dictionary = _rec.call("of", "trap_hit")[0]
	assert_eq([hit["effect"], hit["victim"], hit["machine"], hit["damage"]],
		[HIT, v.id, m.id, int(_param("damage"))])
	Flow.seconds(_param("slow_s") - 0.1)
	assert_true(v.has_status(&"slow"))
	Flow.seconds(0.2)
	assert_false(v.has_status(&"slow"))
	assert_almost_eq(v.hp, Flow.HP - _param("damage"), 0.01, "stempel jest jeden")


func test_seal_is_used_up() -> void:
	var m := _build()
	Flow.fire(m)
	var marks := int(_param("max_marks"))
	for i in marks:
		assert_true(Flow.ability(m).is_active(), "stempel %d" % i)
		_pass_through()
	assert_eq(_rec.call("of", "trap_ability_ended")[0]["reason"], "used")
	assert_eq(_rec.call("of", "zone_ended")[0]["reason"], "used")
	assert_true(Run.traps.field.zones.is_empty())
	assert_eq(_pass_through().hp, Flow.HP, "ponad limit bez stempla")
	assert_eq(_rec.call("count", "creature_status"), marks)


func test_expires_and_loads_again() -> void:
	var m := _build()
	Flow.fire(m)
	_pass_through()
	Flow.seconds(float(_data()["duration_s"]) + 0.1)
	assert_eq(_rec.call("of", "trap_ability_ended")[0]["reason"], "expired")
	assert_true(Run.traps.field.zones.is_empty())
	var n := int(_data()["trigger"]["n"])
	for i in n:
		assert_eq(_pass_through().hp, Flow.HP, "po wygasnieciu bez stempla")
	GameAPI.advance(1)
	assert_eq(_rec.call("count", "trap_ability_cast"), 2, "laduje sie od nowa po %d stworach" % n)
	for i in int(_param("max_marks")) - 1:
		_pass_through()
	assert_true(Flow.ability(m).is_active(), "stemple liczone od zera")


func test_kills_the_weak_on_the_threshold() -> void:
	var m := _build()
	Flow.fire(m)
	var before := Run.kills
	var v := Flow.creature(0.0, _param("damage"))
	assert_eq(v.hp, 0.0)
	assert_eq(Run.chute.ring_of(v.id), -1)
	assert_eq(Run.kills, before + 1)


func test_waits_for_a_boss_without_a_ring() -> void:
	var m := _build()
	Run.phase.to_spawn = 0
	for i in Run.chute.free_rings():
		Flow.creature()
	var boss := Run.victims.make_victim(&"medium", &"plain")
	boss.boss = &"mini"
	TrapSystem.set_hp(boss, Flow.HP)
	Run.phase.boss_out = boss
	assert_true(Flow.fire(m), "boss jeszcze wejdzie")
	Run.chute.take((Run.chute.waiting()[0] as VictimSystem.VictimInst).id)
	GameAPI.advance(1)
	assert_almost_eq(boss.hp, Flow.HP - _param("damage"), 0.01)
	assert_true(boss.has_status(&"slow"))


func test_broken_trap_drops_the_seal() -> void:
	var t := Flow.build([TRAP, "relic_mill"])
	Flow.fire(t[0])
	Run.machines.break_down(t[0])
	GameAPI.advance(1)
	assert_true(Run.traps.field.zones.is_empty())
	assert_eq(_rec.call("of", "trap_ability_ended")[0]["reason"], "broken")
	assert_eq(_pass_through().hp, Flow.HP)


## [ubytek zycia pulapki, ubytek zycia stwora] po 4 s bicia: ta sama sala, z pieczecia albo bez.
func _fight(with_seal: bool) -> Array[float]:
	Flow.stop()
	Flow.start(TRAP if with_seal else "brak")
	var m := _build()
	GameAPI.advance(1)
	if with_seal:
		assert_true(Flow.fire(m))
	var v := Flow.creature(2.0)
	var before := m.hp
	Flow.seconds(4.0)
	return [before - m.hp, Flow.HP - v.hp]


func test_seal_changes_the_fight() -> void:
	var plain := _fight(false)
	var sealed := _fight(true)
	assert_almost_eq(plain[0], 8.0, 0.2, "2 na s × 4 s")
	assert_almost_eq(sealed[0], plain[0] * (1.0 - _param("slow")), 0.2)
	assert_eq(plain[1], 0.0)
	assert_almost_eq(sealed[1], _param("damage"), 0.01)


## Prawdziwy naplyw: po wyladowaniu liczy sie to, co spada ze Zsypu, a nie tylko stwory z testu.
func test_stamps_creatures_from_the_chute() -> void:
	var m := _build()
	Flow.fire(m)
	Run.phase.to_spawn = 2
	Run.phase.spawn_left_ticks = 1
	GameAPI.advance(2)
	var here := Run.chute.waiting()
	assert_eq(here.size(), 2)
	for v: VictimSystem.VictimInst in here:
		assert_true(v.has_status(&"slow"))
		assert_lt(v.hp, float(v.hp_max))


func test_description_has_numbers_from_data() -> void:
	var text := TextFmt.text(_data())
	assert_false(text.contains("{"), text)
	assert_true(text.contains(str(int(_param("damage")))), text)
