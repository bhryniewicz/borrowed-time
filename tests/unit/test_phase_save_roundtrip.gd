extends GutTest
# Zapis zycia w srodku hordy: ten sam stan po wczytaniu i ten sam dalszy przebieg; stary zapis bez systemu phase.

const Flow := preload("res://tests/fixtures/phase_flow.gd")
const HORDE_PLANS := [[{"kind": "horde", "count": 12}], [{"kind": "horde", "count": 2}]]


func after_each() -> void:
	Flow.stop()


func _to_mid_horde() -> void:
	Flow.start({"phase.boss.mini_hp": 6}, HORDE_PLANS)
	assert_true(Flow.until(PhaseSystem.HORDE))
	while Run.phase.boss_hp == Run.phase.boss_hp_max:
		GameAPI.advance(1)


func _copy() -> Dictionary:
	return JSON.parse_string(JSON.stringify(Save.run_to_dict()))


func _boss_on_floor() -> bool:
	for v: VictimSystem.VictimInst in Run.chute.waiting():
		if v.boss != &"":
			return true
	return Run.machines.instances.any(func(m: MachineSystem.MachineInst) -> bool:
		return m.victims.any(func(v: VictimSystem.VictimInst) -> bool: return v.boss != &""))


func test_roundtrip_mid_horde_boss_outside() -> void:
	_to_mid_horde()
	assert_not_null(Run.phase.boss_out, "boss czeka na pierscien")
	var before := JSON.stringify(Run.snapshot())
	var d := _copy()
	assert_true(bool(GameAPI.resume_from_save(d)["ok"]))
	assert_eq(JSON.stringify(Run.snapshot()), before)
	assert_eq(Run.phase.boss_out.id, Run.phase.boss_id)
	assert_eq(Run.phase.boss_out.boss, PhaseSystem.BOSS_MINI)


func test_continuation_equals_uninterrupted() -> void:
	_to_mid_horde()
	GameAPI.advance(3)
	assert_true(_boss_on_floor())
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
