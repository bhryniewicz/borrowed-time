extends GutTest
# Odwrocony (boss_abilities/turned_back.gd) w prawdziwej walce: numery gniazd, kolec w pulapce i w pustym gniezdzie,
# wyrywanie obrazeniami, limit kolcow, zapis.

const Flow := preload("res://tests/fixtures/phase_flow.gd")
const Recorder := preload("res://tests/fixtures/event_recorder.gd")
const Reach := preload("res://scripts/systems/reach_effects.gd")
const BOSS := "turned_back"
const HP := 100000

var rec: RefCounted = null
var cfg: Dictionary = {}


func before_each() -> void:
	rec = Recorder.new(["boss_ability_announced", "boss_ability_fired"])


func after_each() -> void:
	rec.call(&"stop")
	Flow.stop()


func _start(overrides: Dictionary = {}) -> void:
	var plans := [[{"kind": "horde", "count": 1}], [{"kind": "wave", "count": 1}]]
	Flow.start({"phase.paths.enabled": true, "phase.boss.mini_hp": HP, "phase.floor_time_s.min": 600,
		"phase.floor_time_s.max": 600}.merged(overrides, true), plans)
	cfg = DB.boss_ability(BOSS)
	Run.phase.bosses.floor_id = BOSS
	Run.phase.ability.prepare(Run.phase.ability_boss())


func _play() -> void:
	assert_true(Flow.until(PhaseSystem.HORDE))
	GameAPI.advance(1)
	# Boss nie psuje pulapek; ich obrazenia sa male wobec HP.
	_boss().attack = 0.0


func _wait(seconds: float) -> void:
	GameAPI.advance(DB.balance.s_to_ticks(seconds))


func _state() -> Dictionary:
	return GameAPI.snapshot()["run"]["phase"]["boss"]["ability"]["state"]


func _script() -> RefCounted:
	return Run.phase.ability.script_obj


func _boss() -> VictimSystem.VictimInst:
	return Run.phase.ability.ctx.victim()


## Zycie bossa po obrazeniach `part` jego zycia, z pominieciem pulapek i oslony.
func _lose(part: float) -> void:
	_boss().hp -= HP * part
	Run.phase.ability.on_hurt()


func _fired(what: String) -> Array:
	return (rec.call(&"of", "boss_ability_fired") as Array).filter(
		func(p: Dictionary) -> bool: return p["ability"] == what)


func _first_strike() -> void:
	_wait(float(cfg["first_s"]) + float(cfg["lead_s"]) + 0.1)


func test_marks_shown_before_play_start_with_trap_then_nearest_empty() -> void:
	_start()
	var t: Array = _state()["targets"]
	assert_eq(_state()["phase"], "idle")
	assert_eq(t.size(), int(cfg["marks"]))
	assert_ne(int(t[0]["machine"]), -1)
	assert_eq(int(t[1]["machine"]), -1)
	assert_eq(GameAPI.snapshot()["run"]["phase"]["boss"]["ability"]["preview"].size(), 4)
	assert_eq(rec.call(&"of", "boss_ability_fired").size(), 0)


func test_numbers_stay_when_trap_moves_away() -> void:
	_start()
	var before: Array = _state()["targets"].map(func(t: Dictionary) -> int: return t["nest"])
	var m := Run.machines.instances[0]
	var free: Array = Run.phase.ability.ctx.free_nests().filter(
		func(n: Dictionary) -> bool: return not before.has(n["index"]))
	Run.machines.move(m.id, free[0]["index"])
	Run.phase.ability.prepare(Run.phase.ability_boss())
	var after: Array = _state()["targets"]
	assert_eq(after.map(func(t: Dictionary) -> int: return t["nest"]), before)
	assert_eq(int(after[0]["machine"]), -1)


func test_spike_in_trap_is_announced_then_slows_it() -> void:
	_start()
	var m := Run.machines.instances[0]
	_play()
	_wait(float(cfg["first_s"]) + 0.1)
	assert_eq(_state()["phase"], "aim")
	assert_eq(_state()["targets"][0]["state"], "aimed")
	var told: Array = rec.call(&"of", "boss_ability_announced")
	assert_eq(told.size(), 1)
	assert_eq(float(told[0]["lead_s"]), float(cfg["lead_s"]))
	assert_eq(_fired("spike_driven").size(), 0)
	assert_eq(Reach.slow_pct(m), 0.0)
	_wait(float(cfg["lead_s"]))
	assert_eq(_fired("spike_driven").size(), 1)
	assert_eq(_state()["targets"][0]["state"], "spiked")
	assert_eq(float(_state()["armor_pct"]), 0.0)
	# Bez przerw miedzy odswiezeniami.
	for i in DB.balance.s_to_ticks(float(cfg["hold_s"]) * 3.0):
		GameAPI.advance(1)
		if Reach.slow_pct(m) != float(cfg["trap_slow_pct"]):
			fail_test("przerwa w spowolnieniu, tick %d" % i)
			return
	assert_false(Reach.is_disabled(m))


func test_spike_in_empty_nest_armors_boss() -> void:
	_start()
	_play()
	_first_strike()
	_wait(float(cfg["every_s"]) + float(cfg["lead_s"]) + 0.1)
	assert_eq(_state()["targets"][1]["state"], "spiked")
	assert_almost_eq(float(_state()["armor_pct"]), float(cfg["armor_pct"]), 0.001)
	assert_almost_eq(Run.phase.ability.ctx.damage_factor(_boss()), 1.0 - float(cfg["armor_pct"]), 0.001)


func test_damage_rips_oldest_spike_and_staggers_boss() -> void:
	_start()
	var m := Run.machines.instances[0]
	_play()
	_first_strike()
	var part := float(cfg["spike_hp_pct"])
	_lose(part * 0.5)
	assert_almost_eq(float(_state()["targets"][0]["hp_pct"]), 0.5, 0.01)
	assert_eq(_fired("spike_ripped").size(), 0)
	_lose(part * 0.6)
	assert_eq(_fired("spike_ripped").size(), 1)
	assert_eq(_state()["spikes"], 0)
	assert_eq(Run.phase.ability.ctx.speed_mult, 0.0)
	assert_eq(Reach.slow_pct(m), 0.0, "po wyrwaniu kolca od razu pelne tempo")
	_wait(float(cfg["hold_s"]) + 0.1)
	assert_eq(Reach.slow_pct(m), 0.0)
	_wait(float(cfg["stagger_s"]))
	assert_eq(Run.phase.ability.ctx.speed_mult, 1.0)


func test_ripping_empty_spike_drops_armor_at_once() -> void:
	_start()
	_play()
	_first_strike()
	_wait(float(cfg["every_s"]) + float(cfg["lead_s"]) + 0.1)
	_lose(float(cfg["spike_hp_pct"]) * 2.1)
	assert_eq(_fired("spike_ripped").size(), 2)
	assert_eq(Run.phase.ability.ctx.damage_factor(_boss()), 1.0)


func test_stops_at_limit_and_resumes_after_rip() -> void:
	_start()
	_play()
	_first_strike()
	var most := int(cfg["max_spikes"])
	_wait((float(cfg["every_s"]) + float(cfg["lead_s"]) + 0.2) * (most + 1))
	assert_eq(_state()["phase"], "full")
	assert_eq(_state()["spikes"], most)
	assert_lte(float(_state()["armor_pct"]), float(cfg["armor_cap_pct"]))
	_lose(float(cfg["spike_hp_pct"]) * 1.01)
	assert_eq(_state()["phase"], "wait")
	_wait(float(cfg["every_s"]) + 0.1)
	assert_eq(_state()["targets"][most]["state"], "aimed")


func test_save_roundtrip_keeps_spikes() -> void:
	_start()
	_play()
	_first_strike()
	_lose(float(cfg["spike_hp_pct"]) * 0.5)
	var before := JSON.stringify(Run.snapshot())
	var copy: Dictionary = JSON.parse_string(JSON.stringify(Save.run_to_dict()))
	assert_true(bool(GameAPI.resume_from_save(copy)["ok"]))
	assert_eq(JSON.stringify(Run.snapshot()), before)
	assert_eq(_state()["spikes"], 1)


func test_fight_end_clears_everything() -> void:
	_start()
	_play()
	_first_strike()
	var s := _script()
	Run.phase.ability.finish(true)
	assert_eq(s.call(&"snapshot")["phase"], "idle")
	assert_eq(s.call(&"snapshot")["spikes"], 0)
