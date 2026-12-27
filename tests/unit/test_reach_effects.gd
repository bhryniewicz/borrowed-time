extends GutTest
# Co stwor robi Maszynie, do ktorej dojdzie (reach_effects.gd): niszczy, wylacza, spowalnia albo kradnie czas.

const Flow := preload("res://tests/fixtures/phase_flow.gd")
const Recorder := preload("res://tests/fixtures/event_recorder.gd")
const Reach := preload("res://scripts/systems/reach_effects.gd")
const PLANS := [[{"kind": "wave", "count": 1}, {"kind": "wave", "count": 1}, {"kind": "horde", "count": 1}]]

var rec: RefCounted = null
var m: MachineSystem.MachineInst = null


func before_each() -> void:
	rec = Recorder.new(["machine_hit", "machine_disrupted", "time_stolen", "sand_removed"])
	_start({})


func after_each() -> void:
	rec.call(&"stop")
	Flow.stop()


## Pusta sala w trakcie fali z jedna Maszyna, stwor zaczyna przy niej od razu.
func _start(overrides: Dictionary) -> void:
	Flow.start({"phase.reach.enabled": true, "phase.creature.walk_s": 0}.merged(overrides), PLANS)
	assert_true(Flow.until(PhaseSystem.WAVE))
	GameAPI.advance(1)
	for v: VictimSystem.VictimInst in Run.chute.waiting():
		Run.chute.take(v.id)
	m = Run.machines.instances[0]


func _land(weight: StringName, attack: float = 1.0) -> VictimSystem.VictimInst:
	var v := Run.victims.make_victim(weight, &"plain")
	v.attack = attack
	TrapSystem.set_hp(v, 1000000.0)
	assert_true(Run.chute.land_victim(v))
	return v


func _of(ev: String) -> Array:
	return rec.call(&"of", ev)


func _json() -> Dictionary:
	return GameAPI.snapshot()["run"]["machines"][0]


func _s(effect: String, key: String) -> float:
	return float(DB.balance.get_value("phase.reach.%s.%s" % [effect, key]))


func _wait(seconds: float) -> void:
	GameAPI.advance(DB.balance.s_to_ticks(seconds))


func test_kinds_from_data() -> void:
	var got := {}
	for def: VictimDef in DB.all(&"victims"):
		got[String(def.id)] = String(def.reach_effect)
	assert_eq(got, {"contrite": "disable", "hardened": "break", "heavy": "break", "light": "slow", "medium": "disable",
		"timebomb": "steal_time"})
	var boss := _land(&"light")
	boss.boss = PhaseSystem.BOSS_MINI
	assert_eq(Reach.effect_of(boss), Reach.BREAK)
	assert_eq(Reach.validate(), [] as Array[String])


func test_heavy_breaks() -> void:
	_land(&"heavy", 2.0)
	_wait(2.0)
	assert_almost_eq(m.hp_max - m.hp, 4.0, 0.1)
	assert_eq(_of("machine_disrupted").size(), 0)
	assert_eq(Run.phase.to_json()["attackers"][0]["effect"], "break")


func test_disable_stops_the_machine_for_a_while() -> void:
	var v := _land(&"medium")
	_wait(0.1)
	var hit: Dictionary = _of("machine_disrupted")[0]
	assert_eq([hit["machine"], hit["effect"], hit["victim"], hit["duration_s"]],
		[m.id, "disable", v.id, _s("disable", "duration_s")])
	assert_true(Run.machines.is_stalled(m))
	assert_false(TrapSystem.active().has(m))
	assert_almost_eq(float(_json()["disabled_s"]), _s("disable", "duration_s"), 0.11)
	assert_eq(m.hp, float(m.hp_max), "zycia nie rusza")
	_wait(_s("disable", "duration_s"))
	assert_false(Run.machines.is_stalled(m))
	assert_eq(float(_json()["disabled_s"]), 0.0)
	assert_eq(_of("machine_disrupted").size(), 1)
	_wait(_s("disable", "every_s") - _s("disable", "duration_s"))
	assert_eq(_of("machine_disrupted").size(), 2, "nastepny cios po every_s")


func test_slow_lowers_the_pace() -> void:
	var full := Run.machines.speed(m)
	_land(&"light")
	_wait(0.1)
	assert_almost_eq(Run.machines.speed(m), full * (1.0 - _s("slow", "pct")), 0.001)
	assert_eq(float(_json()["slow_pct"]), _s("slow", "pct"))
	assert_gt(float(_json()["slowed_s"]), 0.0)
	assert_false(Run.machines.is_stalled(m))
	var aura := Run.machines.build(&"penance_clock", true)
	var before := TrapSystem.power(aura)
	aura.slow_pct = 0.5
	aura.slowed_until = Run.life_time_ticks + 1
	assert_almost_eq(TrapSystem.power(aura), before * 0.5, 0.001)


func test_thief_steals_every_strike_even_in_a_calm_wave() -> void:
	_land(&"timebomb", 0.0)
	_wait(_s("steal_time", "every_s") * 2.5)
	assert_eq(_of("time_stolen").size(), 3)
	assert_eq(float(_of("time_stolen")[0]["lost_s"]), _s("steal_time", "steal_s"))
	assert_eq(_of("sand_removed")[0]["source"], String(Reach.SOURCE))
	assert_eq(m.hp, float(m.hp_max))


func test_calm_wave_is_harmless_for_the_rest() -> void:
	for w: StringName in [&"light", &"medium", &"heavy"]:
		_land(w, 0.0)
	_wait(10.0)
	assert_eq(Run.phase.to_json()["attackers"], [])
	assert_eq(_of("machine_disrupted").size() + _of("machine_hit").size(), 0)


func test_far_creature_does_nothing() -> void:
	Flow.stop()
	_start({"phase.paths.enabled": true})
	var v := _land(&"timebomb")
	v.speed = 0.0
	v.dist = 0.0
	_wait(10.0)
	assert_eq(_of("time_stolen").size(), 0, "stoi w wejsciu, daleko od Maszyny")
	assert_true(GameAPI.snapshot()["run"]["chute"]["rings"].any(func(r: Variant) -> bool:
		return r is Dictionary and r["state"] == "walk" and r["reach_effect"] == "steal_time"))


func test_held_and_immune() -> void:
	var v := _land(&"medium")
	v.held_until = Run.life_time_ticks + DB.balance.s_to_ticks(5.0)
	_wait(4.0)
	assert_eq(_of("machine_disrupted").size(), 0, "trzymany nie bije")
	m.immune_until = Run.life_time_ticks + DB.balance.s_to_ticks(5.0)
	_wait(3.0)
	assert_eq(_of("machine_disrupted").size(), 0, "zapieczetowanej nic nie rusza")


func test_shield_shortens() -> void:
	var p := Run.machines.build(&"sigil_projector", true)
	var part := TrapSystem.power(p)
	_land(&"medium")
	_wait(0.1)
	assert_almost_eq(float(_of("machine_disrupted")[0]["duration_s"]), _s("disable", "duration_s") * (1.0 - part), 0.051)


func test_wave_end_and_break_down_clear() -> void:
	var v := _land(&"medium")
	_wait(0.1)
	assert_true(Reach.is_disabled(m))
	Run.traps.hurt(v, v.hp_max * 2.0, m, &"single")
	assert_true(Flow.until(PhaseSystem.BREAK))
	assert_false(Reach.is_disabled(m))
	m.slowed_until = Run.life_time_ticks + 100
	m.slow_pct = 0.5
	Run.machines.break_down(m)
	assert_eq(Reach.slow_pct(m), 0.0)


func test_save_keeps_the_effects() -> void:
	_land(&"medium")
	_wait(1.0)
	var before := JSON.stringify(Run.snapshot())
	var d: Dictionary = JSON.parse_string(JSON.stringify(Save.run_to_dict()))
	assert_true(bool(GameAPI.resume_from_save(d)["ok"]))
	assert_eq(JSON.stringify(Run.snapshot()), before)
	assert_true(Reach.is_disabled(Run.machines.instances[0]))
