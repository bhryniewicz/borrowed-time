extends GutTest
# Bez zakupow w walce (phase.battle_locks) i miedzy falami (phase.break_locks: Sklep); w przygotowaniu wszystko wraca.

const Flow := preload("res://tests/fixtures/phase_flow.gd")
const PLANS := [[{"kind": "wave", "count": 1}, {"kind": "horde", "count": 1}, {"kind": "wave", "count": 1},
	{"kind": "horde", "count": 1}], [{"kind": "horde", "count": 1}]]
const LOCKED_IDS: Array[StringName] = [&"buy_counter", &"counter_reset", &"build_machine", &"dismantle",
	&"insert_crystal", &"alembic_buy_cauldron", &"alembic_collect", &"alembic_distill"]


func after_each() -> void:
	Flow.stop()


func _rich() -> void:
	Run.blood = 5000
	Run.souls = 5000
	Run.scrap = 500


func _of(id: StringName) -> Array:
	return GameAPI.available_actions().filter(func(a: Dictionary) -> bool: return a["id"] == id)


func _enabled(id: StringName) -> bool:
	return _of(id).any(func(a: Dictionary) -> bool: return bool(a["enabled"]))


func _locked(a: Dictionary) -> bool:
	return a["why_disabled"] == BattleReelSystem.WHY_BATTLE_MODE


func test_prep_open_battle_locked_break_builds() -> void:
	Flow.start({}, PLANS)
	_rich()
	assert_true(_enabled(&"build_machine"), "przygotowanie")
	assert_true(_enabled(&"buy_counter"))
	assert_true(Flow.until(PhaseSystem.HORDE))
	_rich()
	var seen := 0
	for a in GameAPI.available_actions():
		if LOCKED_IDS.has(a["id"]):
			seen += 1
			assert_false(bool(a["enabled"]), String(a["id"]))
			assert_true(_locked(a), String(a["id"]))
	assert_gt(seen, 0)
	assert_true(_enabled(&"battle_pull"))
	assert_true(Flow.until(PhaseSystem.OFFER))
	Flow.act(&"stay_floor")
	assert_eq(Run.phase.phase, PhaseSystem.BREAK)
	_rich()
	assert_true(_enabled(&"build_machine"), "przerwa")
	assert_false(_enabled(&"buy_counter"))
	assert_true(Flow.until(PhaseSystem.HORDE_READY))
	_rich()
	assert_true(_enabled(&"buy_counter"), "przygotowanie przed horda")


func test_wave_and_break_lock_shop_only() -> void:
	Flow.start({}, [[{"kind": "wave", "count": 1}, {"kind": "wave", "count": 1}, {"kind": "horde", "count": 1}]])
	for phase: StringName in [PhaseSystem.WAVE, PhaseSystem.BREAK]:
		assert_true(Flow.until(phase))
		_rich()
		for id: StringName in [&"buy_counter", &"counter_reset", &"alembic_buy_cauldron"]:
			assert_eq(_of(id)[0]["why_disabled"], PhaseSystem.WHY_BETWEEN_WAVES, "%s %s" % [phase, id])
		assert_true(_enabled(&"build_machine"), String(phase))
		assert_ne(_of(&"alembic_collect")[0]["why_disabled"], PhaseSystem.WHY_BETWEEN_WAVES)


func test_decide_rejects_and_spends_nothing() -> void:
	Flow.start({}, PLANS)
	assert_true(Flow.until(PhaseSystem.HORDE))
	_rich()
	var a: Dictionary = _of(&"build_machine")[0]
	var r := GameAPI.decide({"id": a["id"], "params": a["params"]})
	assert_false(bool(r["ok"]))
	assert_eq(str(r["result"]["why_disabled"]), "battle_mode")
	assert_eq(Run.blood, 5000)


func test_locks_come_from_data() -> void:
	Flow.start({"phase.battle_locks": ["counter_reset"]}, PLANS)
	assert_true(Flow.until(PhaseSystem.HORDE))
	_rich()
	assert_true(_enabled(&"build_machine"))
	assert_true(_locked(_of(&"counter_reset")[0]), "takze pojedyncze id")


func test_flag_off_locks_nothing() -> void:
	GameAPI.start_life({"seed": 1})
	_rich()
	assert_false(GameAPI.available_actions().any(_locked))
	assert_true(_enabled(&"build_machine"))
