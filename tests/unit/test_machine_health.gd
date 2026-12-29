extends GutTest
# Zycie Maszyn (MachineHealth): atak stworow, awaria, naprawa za Zlom, zaklecie repair, przegrana, zapis.

const Flow := preload("res://tests/fixtures/phase_flow.gd")
const Recorder := preload("res://tests/fixtures/event_recorder.gd")
const HP := "phase.machine_hp.base"
const RICH := 1000

var rec: RefCounted = null


func before_each() -> void:
	rec = Recorder.new(["machine_hit", "machine_broken", "machine_repaired", "life_ended", "spell_cast",
		"machine_state_changed"])


func after_each() -> void:
	rec.call(&"stop")
	Flow.stop()


## Fala atakujacych; machines – ile Maszyn razem ze startowa.
func _wave(attack: float, count: int, machines: int, overrides: Dictionary = {}) -> void:
	Flow.start(overrides, [[{"kind": "wave", "count": count, "attack": attack}, {"kind": "wave", "count": 1},
		{"kind": "horde", "count": 1}]])
	for i in machines - 1:
		Run.machines.build(&"horn_crusher", true)
	assert_true(Flow.act(&"start_wave"))


func _m(i: int) -> MachineSystem.MachineInst:
	return Run.machines.instances[i]


func _repair_actions() -> Array:
	return GameAPI.available_actions().filter(func(a: Dictionary) -> bool: return a["id"] == &"repair_machine")


## Stwory nieprzebijalne i juz przy pulapkach – sam atak.
func _immortal() -> void:
	for v: VictimSystem.VictimInst in Run.chute.waiting():
		TrapSystem.set_hp(v, 1000000.0)
		v.walk_left = 0.0


func _until_event(name: String, max_s: float = 200.0) -> void:
	for i in DB.balance.s_to_ticks(max_s):
		if int(rec.call(&"count", name)) > 0 or not Run.is_alive:
			return
		GameAPI.advance(1)


func test_hp_per_tier() -> void:
	Flow.start()
	var base := int(DB.balance.get_value(HP))
	assert_eq(_m(0).hp_max, roundi(base * (DB.machine(_m(0).def_id) as MachineDef).hp_mult))
	var t2 := Run.machines.build(&"penance_clock", true)
	assert_eq(t2.hp_max, base + int(DB.balance.get_value("phase.machine_hp.per_tier")))
	var j: Dictionary = GameAPI.snapshot()["run"]["machines"][1]
	assert_eq([j["hp"], j["hp_max"], j["broken"]], [t2.hp_max, t2.hp_max, false])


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


## Stwor z atakiem 2/s: 2 punkty na sekunde od dojscia, zdarzenie na pelny punkt, a nie co tick.
func test_attack_per_second_and_grouped_events() -> void:
	_wave(2.0, 1, 1)
	GameAPI.advance(2)
	assert_eq(Run.phase.to_json()["attackers"], [], "jeszcze idzie")
	_immortal()
	var hp := _m(0).hp
	GameAPI.advance(DB.balance.s_to_ticks(2.0))
	assert_almost_eq(hp - _m(0).hp, 4.0, 0.001)
	assert_eq(int(rec.call(&"count", "machine_hit")), 4)
	assert_eq(Run.phase.to_json()["attackers"], [{"victim": (Run.chute.waiting()[0] as VictimSystem.VictimInst).id,
		"machine": _m(0).id, "attack": 2.0, "effect": "break"}])


func test_waiting_attack_by_ring() -> void:
	_wave(1.0, 4, 2, {"phase.spawn_batch": 4, "phase.creature.walk_s": 0})
	GameAPI.advance(2)
	var hit: Array = MachineHealth.attacks().map(func(a: Dictionary) -> int: return int(a["machine"]))
	assert_eq(hit, [_m(0).id, _m(1).id, _m(0).id, _m(1).id])


func test_pause_stops_damage() -> void:
	_wave(5.0, 3, 1, {"phase.creature.walk_s": 0})
	GameAPI.advance(20)
	assert_lt(_m(0).hp, float(_m(0).hp_max))
	var hp := _m(0).hp
	Hourglass.push_pause(&"debug")
	GameAPI.advance(40)
	assert_eq(_m(0).hp, hp)
	Hourglass.pop_pause(&"debug")


func test_broken_trap_stops_and_creatures_move_on() -> void:
	_wave(0.5, 6, 2, {"phase.creature.walk_s": 0})
	GameAPI.advance(2)
	_immortal()
	_m(0).hp = 0.01
	GameAPI.advance(1)
	assert_eq(_m(0).state, MachineSystem.BROKEN)
	var ev: Dictionary = rec.call(&"of", "machine_broken")[0]
	assert_eq([ev["machine"], ev["working"]], [_m(0).id, 1])
	assert_true(bool(Run.snapshot()["machines"][0]["broken"]))
	for a in MachineHealth.attacks():
		assert_eq(a["machine"], _m(1).id)
	var cycles := _m(0).cycles
	for v: VictimSystem.VictimInst in Run.chute.waiting():
		v.hp = 1.0
	_m(1).hp = 100000.0
	assert_true(Flow.until(PhaseSystem.BREAK))
	assert_eq(_m(0).cycles, cycles)
	assert_eq(Run.kills, 6)


func test_repair_only_between_waves_for_scrap() -> void:
	_wave(0.0, 1, 2)
	_m(0).hp = 50.0
	Run.scrap = RICH
	assert_eq(_repair_actions()[0]["why_disabled"], PhaseSystem.WHY_WRONG_PHASE, "w fali nie")
	assert_true(Flow.until(PhaseSystem.BREAK))
	var a: Dictionary = _repair_actions()[0]
	var price := ceili((_m(0).hp_max - 50) / float(DB.balance.get_value("phase.repair.cost.scrap.hp_per_unit")))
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


func test_repair_cost_grows_with_missing_hp_min_one() -> void:
	Flow.start({"phase.repair.cost.scrap.hp_per_unit": 25})
	var full := _m(0).hp_max
	assert_eq(MachineHealth.repair_cost(_m(0)), {}, "cala")
	for row: Array in [[1, 1], [25, 1], [26, 2], [50, 2], [51, 3]]:
		_m(0).hp = float(full - int(row[0]))
		assert_eq(MachineHealth.repair_cost(_m(0)), {"scrap": row[1]}, "brakuje %d" % row[0])


## Slownik kosztow: kolejny skladnik to tylko wpis w danych.
func test_repair_cost_with_second_currency() -> void:
	_wave(0.0, 1, 2, {"phase.repair.cost": {"scrap": {"hp_per_unit": 25, "min": 1},
		"blood": {"hp_per_unit": 10, "min": 5}}})
	assert_true(Flow.until(PhaseSystem.BREAK))
	_m(0).hp = float(_m(0).hp_max - 20)
	Run.scrap = 1
	Run.blood = 4
	var a: Dictionary = _repair_actions()[0]
	assert_eq(a["cost"], {"scrap": 1, "blood": 5})
	assert_eq(a["why_disabled"], &"no_blood")
	assert_eq(str(GameAPI.decide({"id": "repair_machine", "params": a["params"]})["reason"]), "not_available")
	assert_eq([Run.scrap, Run.blood], [1, 4], "nic nie pobrane")
	Run.blood = 5
	assert_true(bool(GameAPI.decide({"id": "repair_machine", "params": a["params"]})["ok"]))
	assert_eq([Run.scrap, Run.blood], [0, 0])
	assert_eq(rec.call(&"of", "machine_repaired")[0]["cost"], {"scrap": 1, "blood": 5})


## 29.12: pola zycia nie moga przykryc liczby obrazen pulapki (karta pokazywala 0).
func test_health_fields_keep_trap_damage() -> void:
	_wave(0.0, 1, 1)
	var seen: Dictionary = Run.snapshot()["machines"][0]
	assert_eq(float(seen["damage"]), float(Run.traps.json(_m(0))["damage"]))


## Kontrakt dla UI: run.machines[i] mowi, czy ubylo zycia i czy zniszczona, a naprawa zgadza sie z akcja.
func test_snapshot_damage_and_repair() -> void:
	_wave(0.0, 1, 2)
	var see := func() -> Dictionary: return GameAPI.snapshot()["run"]["machines"][0]
	assert_eq([see.call()["damaged"], see.call()["broken"]], [false, false])
	_m(0).hp = _m(0).hp_max - 1.0
	assert_eq([see.call()["damaged"], see.call()["broken"]], [true, false])
	assert_eq(see.call()["repair"]["why"], "wrong_phase", "w fali")
	assert_true(Flow.until(PhaseSystem.BREAK))
	Run.machines.break_down(_m(0))
	_m(0).hp = 0.0
	for scrap: int in [0, RICH]:
		Run.scrap = scrap
		var a: Dictionary = _repair_actions()[0]
		var m: Dictionary = see.call()
		assert_eq([m["damaged"], m["broken"]], [true, true])
		assert_eq(m["repair"], {"cost": a["cost"], "enabled": a["enabled"], "why": String(a["why_disabled"]),
			"slot": a["params"]["slot"]})
		assert_eq(m["repair"]["enabled"], scrap > 0)
	GameAPI.decide({"id": "repair_machine", "params": {"slot": see.call()["repair"]["slot"]}})
	assert_eq([see.call()["broken"], see.call()["repair"]["why"], see.call()["repair"]["cost"]],
		[false, "full_hp", {}])


## Autor 30.12: nadpsuta przed fala i zniszczona w jej trakcie czeka na naprawe do konca fali.
func test_broken_mid_wave_waits_for_the_break() -> void:
	_wave(0.0, 1, 2)
	Run.scrap = RICH
	_m(0).hp = _m(0).hp_max * 0.5
	Run.phase.health._hurt(_m(0), _m(0).hp)
	assert_true(MachineHealth.is_broken(_m(0)))
	var a: Dictionary = _repair_actions()[0]
	assert_eq(a["why_disabled"], PhaseSystem.WHY_WRONG_PHASE)
	assert_false(bool(GameAPI.decide({"id": "repair_machine", "params": a["params"]})["ok"]))
	assert_eq([Run.scrap, _m(0).hp], [RICH, 0.0], "nic nie pobrane, nadal zniszczona")
	assert_true(Flow.until(PhaseSystem.BREAK))
	assert_true(MachineHealth.is_broken(_m(0)))
	assert_true(bool(GameAPI.decide({"id": "repair_machine", "params": a["params"]})["ok"]), "po fali")
	assert_eq(_m(0).hp, float(_m(0).hp_max))


func test_repair_brings_broken_back() -> void:
	_wave(0.0, 1, 2)
	Run.machines.break_down(_m(0))
	_m(0).hp = 0.0
	assert_true(Flow.until(PhaseSystem.BREAK))
	Run.scrap = RICH
	assert_true(bool(GameAPI.decide({"id": "repair_machine", "params": {"slot": _m(0).cells[0]}})["ok"]))
	assert_eq(_m(0).state, MachineSystem.IDLE)


func test_all_broken_in_wave_loses() -> void:
	_wave(5.0, 8, 1, {HP: 2})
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


## Autor 29.12: zniszczona wstaje po Naprawie, ale nie do pelna; uszkodzona do pelna.
func test_repair_spell_fixes_all_and_has_highest_need() -> void:
	Flow.start({}, [[{"kind": "horde", "count": 30}]])
	Run.machines.build(&"horn_crusher", true)
	assert_true(Flow.until(PhaseSystem.HORDE))
	Run.battle._cast("repair", 1)
	assert_false(bool(rec.call(&"of", "spell_cast")[0]["applied"]), "nic do naprawy")
	Run.machines.break_down(_m(0))
	_m(0).hp = 0.0
	_m(1).hp = 1.0
	Run.battle._cast("repair", 1)
	assert_true(bool(rec.call(&"of", "spell_cast")[1]["applied"]))
	var back := _m(0).hp_max * float(DB.balance.get_value("battle_reels.spells.repair.effect.revive"))
	assert_eq([_m(0).hp, _m(1).hp], [back, float(_m(1).hp_max)])
	assert_between(_m(0).hp, 1.0, _m(0).hp_max - 1.0, "zniszczona nie do pelna")
	assert_eq(_m(0).state, MachineSystem.IDLE)
	var ev: Dictionary = rec.call(&"of", "machine_repaired")[0]
	assert_eq([ev["was_broken"], ev["restored"]], [true, MachineHealth.points(_m(0))])
	var by: Array = rec.call(&"of", "machine_repaired").map(func(p: Dictionary) -> String: return str(p["by"]))
	assert_eq(by, ["spell", "spell"])
	assert_true(BattleReelSystem.meter_ids().has("repair"))
	for id: String in BattleReelSystem.meter_ids():
		if id != "repair":
			assert_gt(BattleReelSystem.charge_need("repair"), BattleReelSystem.charge_need(id), id)


## Zniszczona w walce, Naprawa w tej samej walce: znow pracuje i moze dostac ciosy; dwa przebiegi identyczne.
func test_repair_spell_revives_mid_fight_and_is_deterministic() -> void:
	var runs: Array[String] = []
	for i in 2:
		_wave(2.0, 6, 2, {"phase.creature.walk_s": 0})
		GameAPI.advance(2)
		_immortal()
		_m(0).hp = 0.01
		GameAPI.advance(1)
		assert_true(MachineHealth.is_broken(_m(0)))
		var cycles := _m(0).cycles
		Run.battle._cast("repair", 1)
		var seen: Dictionary = Run.snapshot()["machines"][0]
		assert_eq([seen["broken"], seen["damaged"]], [false, true])
		GameAPI.advance(DB.balance.s_to_ticks(8.0))
		assert_true(Run.phase.is_fighting())
		assert_gt(_m(0).cycles, cycles, "pracuje")
		runs.append(JSON.stringify(Run.snapshot()))
		Flow.stop()
	assert_eq(runs[0], runs[1])


## Efekt bez pola revive (oferta uboczna warranty): zepsuta do pelna.
func test_repair_effect_without_revive_is_full() -> void:
	_wave(0.0, 1, 2)
	Run.machines.break_down(_m(0))
	_m(0).hp = 0.0
	assert_true(Run.phase.health.repair_all())
	assert_eq([_m(0).hp, _m(0).state], [float(_m(0).hp_max), MachineSystem.IDLE])


func test_boss_attacks() -> void:
	Flow.start({"phase.boss.mini_hp": 30000, "phase.creature.walk_s": 0},
		[[{"kind": "horde", "count": 1, "boss_attack": 3}], [{"kind": "horde", "count": 1}]])
	assert_true(Flow.until(PhaseSystem.HORDE))
	GameAPI.advance(2)
	assert_eq(MachineHealth.attacks(),
		[{"victim": Run.phase.boss_id, "machine": _m(0).id, "attack": 3.0, "effect": "break"}] as Array[Dictionary])
	var hp := _m(0).hp
	GameAPI.advance(DB.balance.s_to_ticks(1.0))
	assert_almost_eq(hp - _m(0).hp, 3.0, 0.001)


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
