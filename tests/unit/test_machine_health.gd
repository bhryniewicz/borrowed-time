extends GutTest
# Zycie Maszyn (MachineHealth): atak stworow, awaria, naprawa za Zlom, zaklecie repair, przegrana, zapis.

const Flow := preload("res://tests/fixtures/phase_flow.gd")
const Recorder := preload("res://tests/fixtures/event_recorder.gd")
const HP := "phase.machine_hp.base"
const RICH := 1000

var rec: RefCounted = null


func before_each() -> void:
	rec = Recorder.new(["machine_hit", "machine_broken", "machine_repaired", "life_ended", "spell_cast",
		"machine_state_changed", "victim_died", "victim_spared"])


func after_each() -> void:
	rec.call(&"stop")
	Flow.stop()


## Fala atakujacych; machines – ile Maszyn razem ze startowa.
func _wave(attack: float, count: int, machines: int, overrides: Dictionary = {}) -> void:
	Flow.start(overrides, [[{"kind": "wave", "count": count, "attack": attack}, {"kind": "wave", "count": 1},
		{"kind": "horde", "count": 1}]])
	for i in machines - 1:
		Run.machines.build(&"key_chest", true)
	assert_true(Flow.act(&"start_wave"))


func _m(i: int) -> MachineSystem.MachineInst:
	return Run.machines.instances[i]


func _repair_actions() -> Array:
	return GameAPI.available_actions().filter(func(a: Dictionary) -> bool: return a["id"] == &"repair_machine")


func _until_event(name: String, max_s: float = 200.0) -> void:
	for i in DB.balance.s_to_ticks(max_s):
		if int(rec.call(&"count", name)) > 0 or not Run.is_alive:
			return
		GameAPI.advance(1)


func test_hp_per_tier_and_off_outside_loop() -> void:
	Flow.start()
	var base := int(DB.balance.get_value(HP))
	assert_eq(_m(0).hp_max, base)
	var t2 := Run.machines.build(&"acid_vat", true)
	assert_eq(t2.hp_max, base + int(DB.balance.get_value("phase.machine_hp.per_tier")))
	var j: Dictionary = GameAPI.snapshot()["run"]["machines"][1]
	assert_eq([j["hp"], j["hp_max"], j["broken"]], [t2.hp_max, t2.hp_max, false])
	Flow.stop()
	GameAPI.start_life({"seed": 1})
	assert_false(Run.snapshot()["machines"][0].has("hp"))
	assert_true(Flow.action(&"repair_machine").is_empty())


func test_floor_one_is_harmless_lower_attack() -> void:
	DB.reload()
	var attack := func(row: Array) -> bool:
		return row.any(func(e: Dictionary) -> bool: return float(e.get("attack", 0)) + float(e.get("boss_attack", 0)) > 0.0)
	assert_false(attack.call(PhaseSystem.plan_of(1)))
	for depth in [2, 3]:
		var plan := PhaseSystem.plan_of(depth)
		assert_true(attack.call(plan))
		assert_true(plan.any(func(e: Dictionary) -> bool: return float(e.get("attack", 0.0)) == 0.0), "nie kazda fala")
		for e: Dictionary in plan:
			assert_eq(float(e.get("boss_attack", 0.0)) > 0.0, e["kind"] == "horde", "bossowie atakuja")


func test_harmless_wave_does_no_damage() -> void:
	_wave(0.0, 5, 1)
	GameAPI.advance(DB.balance.s_to_ticks(20.0))
	assert_eq(rec.call(&"count", "machine_hit"), 0)
	assert_eq(_m(0).hp, float(_m(0).hp_max))


## Jeden stwor w Maszynie z atakiem 2/s: 2 punkty na sekunde, zdarzenie na pelny punkt, a nie co tick.
func test_attack_per_second_and_grouped_events() -> void:
	_wave(2.0, 1, 1)
	while _m(0).state != MachineSystem.ACTIVE:
		GameAPI.advance(1)
	var hp := _m(0).hp
	var before := int(rec.call(&"count", "machine_hit"))
	GameAPI.advance(DB.balance.s_to_ticks(2.0))
	assert_almost_eq(hp - _m(0).hp, 4.0, 0.001)
	assert_eq(int(rec.call(&"count", "machine_hit")) - before, 4)
	assert_eq(Run.phase.to_json()["attackers"], [{"victim": _m(0).victims[0].id, "machine": _m(0).id, "attack": 2.0}])


func test_waiting_attack_by_ring() -> void:
	_wave(1.0, 4, 2, {"phase.auto_feed": false, "phase.spawn_batch": 4})
	GameAPI.advance(2)
	var hit: Array = MachineHealth.attacks().map(func(a: Dictionary) -> int: return int(a["machine"]))
	assert_eq(hit, [_m(0).id, _m(1).id, _m(0).id, _m(1).id])


func test_pause_stops_damage() -> void:
	_wave(5.0, 3, 1)
	GameAPI.advance(20)
	var hp := _m(0).hp
	Hourglass.push_pause(&"debug")
	GameAPI.advance(40)
	assert_eq(_m(0).hp, hp)
	Hourglass.pop_pause(&"debug")


func test_broken_machine_returns_victims_and_takes_none() -> void:
	_wave(0.5, 6, 2)
	while _m(0).state != MachineSystem.ACTIVE:
		GameAPI.advance(1)
	var inside: int = _m(0).victims[0].id
	_m(0).hp = 0.01
	GameAPI.advance(1)
	assert_eq(_m(0).state, MachineSystem.BROKEN)
	assert_true(_m(0).victims.is_empty())
	var ev: Dictionary = rec.call(&"of", "machine_broken")[0]
	assert_eq([ev["machine"], ev["working"]], [_m(0).id, 1])
	assert_true(bool(Run.snapshot()["machines"][0]["broken"]))
	assert_false(Run.machines.idle_machines().has(_m(0)))
	assert_eq(Run.phase.returned.map(func(v: VictimSystem.VictimInst) -> int: return v.id), [inside])
	_m(1).hp = 100000.0
	assert_true(Flow.until(PhaseSystem.BREAK))
	assert_true(Run.is_alive)
	assert_eq(_m(0).cycles, 0)
	assert_eq(Run.kills + Run.spared, 6, "kazdy stwor rozliczony raz, takze wypchniety")


func test_repair_only_between_waves_for_scrap() -> void:
	_wave(0.0, 1, 2)
	_m(0).hp = 50.0
	Run.scrap = RICH
	assert_eq(_repair_actions()[0]["why_disabled"], PhaseSystem.WHY_WRONG_PHASE, "w fali nie")
	assert_true(Flow.until(PhaseSystem.BREAK))
	var a: Dictionary = _repair_actions()[0]
	var price := ceili((_m(0).hp_max - 50) * float(DB.balance.get_value("phase.repair.scrap_per_hp")))
	assert_eq(a["cost"], {"scrap": price})
	assert_eq(a["params"], {"slot": _m(0).cells[0]})
	assert_eq(_repair_actions()[1]["why_disabled"], MachineHealth.WHY_FULL_HP)
	Run.scrap = price - 1
	assert_eq(_repair_actions()[0]["why_disabled"], &"no_scrap")
	Run.scrap = price
	assert_true(bool(GameAPI.decide({"id": "repair_machine", "params": a["params"]})["ok"]))
	assert_eq([_m(0).hp, Run.scrap], [float(_m(0).hp_max), 0])
	var ev: Dictionary = rec.call(&"of", "machine_repaired")[0]
	assert_eq([ev["by"], ev["restored"], ev["was_broken"], ev["scrap"]], ["player", _m(0).hp_max - 50, false, price])


func test_repair_brings_broken_back() -> void:
	_wave(0.0, 1, 2)
	Run.machines.break_down(_m(0))
	_m(0).hp = 0.0
	assert_true(Flow.until(PhaseSystem.BREAK))
	Run.scrap = RICH
	assert_true(bool(GameAPI.decide({"id": "repair_machine", "params": {"slot": _m(0).cells[0]}})["ok"]))
	assert_eq(_m(0).state, MachineSystem.IDLE)


func test_all_broken_in_wave_loses() -> void:
	_wave(5.0, 8, 1, {HP: 10})
	_until_event("life_ended")
	assert_false(Run.is_alive)
	assert_eq(str(rec.call(&"of", "life_ended")[0]["reason"]), "machines_destroyed")
	assert_eq(str(GameAPI.last_summary["reason"]), "machines_destroyed")
	assert_eq(str(GameAPI.last_summary["outcome"]), LevelSystem.OUTCOME_FAILED)
	assert_ne(tr("WHY_MACHINES_DESTROYED"), "WHY_MACHINES_DESTROYED")


func test_broken_in_break_is_not_a_loss() -> void:
	_wave(0.0, 1, 1)
	assert_true(Flow.until(PhaseSystem.BREAK))
	Run.machines.break_down(_m(0))
	_m(0).hp = 0.0
	GameAPI.advance(20)
	assert_true(Run.is_alive)


func test_last_working_machine_stays() -> void:
	_wave(0.0, 1, 2)
	assert_true(Flow.until(PhaseSystem.BREAK))
	Run.machines.break_down(_m(0))
	assert_eq(Run.machines.can_dismantle(_m(1).id)["why"], MachineSystem.WHY_LAST_MACHINE)
	assert_true(bool(Run.machines.can_dismantle(_m(0).id)["ok"]), "zepsuta wolno")


func test_repair_spell_fixes_all_and_has_highest_need() -> void:
	Flow.start({}, [[{"kind": "horde", "count": 30}]])
	Run.machines.build(&"key_chest", true)
	assert_true(Flow.until(PhaseSystem.HORDE))
	Run.battle._cast("repair", 1)
	assert_false(bool(rec.call(&"of", "spell_cast")[0]["applied"]), "nic do naprawy")
	Run.machines.break_down(_m(0))
	_m(0).hp = 0.0
	_m(1).hp = 1.0
	Run.battle._cast("repair", 1)
	assert_true(bool(rec.call(&"of", "spell_cast")[1]["applied"]))
	assert_eq([_m(0).hp, _m(1).hp], [float(_m(0).hp_max), float(_m(1).hp_max)])
	assert_ne(_m(0).state, MachineSystem.BROKEN)
	var by: Array = rec.call(&"of", "machine_repaired").map(func(p: Dictionary) -> String: return str(p["by"]))
	assert_eq(by, ["spell", "spell"])
	assert_true(BattleReelSystem.meter_ids().has("repair"))
	for id: String in BattleReelSystem.meter_ids():
		if id != "repair":
			assert_gt(BattleReelSystem.charge_need("repair"), BattleReelSystem.charge_need(id), id)


func test_boss_attacks_and_returns_from_broken() -> void:
	Flow.start({"phase.boss.mini_hp": 30},
		[[{"kind": "horde", "count": 1, "boss_attack": 3}], [{"kind": "horde", "count": 1}]])
	Run.machines.build(&"key_chest", true)
	assert_true(Flow.until(PhaseSystem.HORDE))
	while not _m(0).victims.any(func(v: VictimSystem.VictimInst) -> bool: return v.boss != &""):
		GameAPI.advance(1)
	assert_eq(float(MachineHealth.attacks()[0]["attack"]), 3.0)
	_m(0).hp = 0.01
	GameAPI.advance(1)
	assert_eq(Run.phase.boss_out.id, Run.phase.boss_id)
	GameAPI.advance(2)
	assert_null(Run.phase.boss_out, "wrocil na pierscien albo do drugiej Maszyny")


func test_save_keeps_health() -> void:
	_wave(0.5, 9, 2)
	GameAPI.advance(200)
	_m(0).hp = 0.01
	GameAPI.advance(1)
	var d: Dictionary = JSON.parse_string(JSON.stringify(Save.run_to_dict()))
	var before := JSON.stringify(Run.snapshot())
	GameAPI.advance(300)
	var straight := JSON.stringify(Run.snapshot())
	assert_true(bool(GameAPI.resume_from_save(d)["ok"]))
	assert_eq(JSON.stringify(Run.snapshot()), before)
	assert_eq(_m(0).state, MachineSystem.BROKEN)
	GameAPI.advance(300)
	assert_eq(JSON.stringify(Run.snapshot()), straight)


func test_bot_repairs() -> void:
	_wave(0.0, 1, 2)
	assert_true(Flow.until(PhaseSystem.BREAK))
	Run.scrap = RICH
	_m(0).hp = 10.0
	BotBase.new(1).phase_step()
	assert_eq(_m(0).hp, float(_m(0).hp_max))
