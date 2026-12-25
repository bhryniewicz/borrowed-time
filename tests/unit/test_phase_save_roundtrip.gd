extends GutTest
# Zapis zycia w srodku hordy: ten sam stan po wczytaniu i ten sam dalszy przebieg; stary zapis bez systemu phase.

const Flow := preload("res://tests/fixtures/phase_flow.gd")
const HORDE_PLANS := [[{"kind": "horde", "count": 12}], [{"kind": "horde", "count": 2}]]


func after_each() -> void:
	Flow.stop()


func _to_mid_horde() -> void:
	Flow.start({"phase.boss.mini_hp": 100000}, HORDE_PLANS)
	assert_true(Flow.until(PhaseSystem.HORDE))
	while Run.phase.boss_hp == Run.phase.boss_hp_max:
		GameAPI.advance(1)


func _copy() -> Dictionary:
	return JSON.parse_string(JSON.stringify(Save.run_to_dict()))


func test_roundtrip_mid_horde_boss_on_ring() -> void:
	_to_mid_horde()
	var before := JSON.stringify(Run.snapshot())
	assert_true(bool(GameAPI.resume_from_save(_copy())["ok"]))
	assert_eq(JSON.stringify(Run.snapshot()), before)
	var boss := Run.chute.victim_at_ring(Run.phase.boss_id)
	assert_eq(boss.boss, PhaseSystem.BOSS_MINI)
	assert_eq(TrapSystem.points(boss), Run.phase.boss_hp)


## Pelny stan walki: zycie i stany stworow, zycie i ladowanie pulapek, niewrazliwosc, premia Archiwum, komory automatu,
## trwajace zaklecie i otwarta rodzina – „Wyjdz” i powrot trafiaja w to samo miejsce.
func test_roundtrip_keeps_whole_battle() -> void:
	Flow.start({"phase.boss.mini_hp": 100000}, [[{"kind": "horde", "count": 40, "attack": 1, "boss_attack": 2}],
		[{"kind": "horde", "count": 2}]])
	Run.schematics.unlock_family(&"seal", &"test")
	for id: StringName in [&"exorcism_bell", &"resonance_cage", &"seal_generator", &"sin_archive", &"penance_clock",
			&"sacred_light", &"fear_condenser"]:
		Run.machines.build(id, true)
	assert_true(Flow.until(PhaseSystem.HORDE))
	Run.blood = 10000
	GameAPI.advance(DB.balance.s_to_ticks(10.0))
	Flow.act(&"battle_pull")
	Run.battle._cast("frenzy", 1)
	var seen := {}
	for i in DB.balance.s_to_ticks(30.0):  # chwila, w ktorej trwa wszystko naraz
		GameAPI.advance(1)
		var snap := Run.snapshot()
		var rings: Array = (snap["chute"]["rings"] as Array).filter(func(r: Variant) -> bool: return r != null)
		seen = {"weak": rings.any(func(r: Dictionary) -> bool: return r["weakened"]),
			"held": rings.any(func(r: Dictionary) -> bool: return r["held"]),
			"immune": (snap["machines"] as Array).any(func(m: Dictionary) -> bool: return m["immune"])}
		if not seen.values().has(false):
			break
	assert_false(seen.values().has(false), str(seen))
	assert_gt(Run.traps.stack_bonus, 0.0)
	assert_gt(BattleReelSystem.spell_left_s("frenzy") + Run.battle.spins, 0.0)
	var before := JSON.stringify(Run.snapshot())
	var d := _copy()
	GameAPI.advance(600)
	var straight := JSON.stringify(Run.snapshot())
	assert_true(bool(GameAPI.resume_from_save(d)["ok"]))
	assert_eq(JSON.stringify(Run.snapshot()), before)
	GameAPI.advance(600)
	assert_eq(JSON.stringify(Run.snapshot()), straight)


func test_continuation_equals_uninterrupted() -> void:
	_to_mid_horde()
	GameAPI.advance(3)
	assert_not_null(Run.chute.victim_at_ring(Run.phase.boss_id))
	var d := _copy()
	GameAPI.advance(600)
	var straight := JSON.stringify(Run.snapshot())
	assert_true(bool(GameAPI.resume_from_save(d)["ok"]))
	GameAPI.advance(600)
	assert_eq(JSON.stringify(Run.snapshot()), straight)


func test_flag_change_does_not_touch_saved_run() -> void:
	_to_mid_horde()
	var d := _copy()
	DB.balance.override("phase.enabled", false)
	assert_true(bool(GameAPI.resume_from_save(d)["ok"]))
	assert_true(PhaseSystem.on())


func test_old_save_without_phase_plays_old_rules() -> void:
	DB.balance.override("phase.enabled", false)
	GameAPI.start_life({"seed": 2})
	GameAPI.advance(40)
	var d := Save.run_to_dict()
	var state: Dictionary = JSON.to_native(d["state"])
	(state["systems"] as Dictionary).erase("phase")
	d["state"] = JSON.from_native(state)
	DB.balance.override("phase.enabled", true)
	assert_true(bool(GameAPI.resume_from_save(d)["ok"]))
	assert_false(PhaseSystem.on())
	var waves := Run.chute.waves
	GameAPI.advance(DB.balance.s_to_ticks(30.0))
	assert_gt(Run.chute.waves, waves)
