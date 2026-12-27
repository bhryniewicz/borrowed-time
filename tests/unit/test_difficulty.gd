extends GutTest
# Poziom trudnosci zlecenia (26.12.2026, DifficultySystem): lista z danych, set_difficulty, mnozniki statow, Udzialy,
# zapis zycia i Meta, samouczek i boty na pierwszym poziomie.

const Flow := preload("res://tests/fixtures/flow.gd")
const HARD := "special_order"


func before_each() -> void:
	EventBus.disable_log()
	GameAPI.end_life(&"test")
	Flow.reset_between()
	GameAPI.max_ticks = 0
	GameAPI.sim_mode = true
	Meta.reset()


func after_each() -> void:
	GameAPI.end_life(&"test")
	Flow.reset_between()
	DB.reset_overrides()
	Meta.reset()


func _pick(id: String) -> Dictionary:
	return GameAPI.decide({"id": "set_difficulty", "params": {"difficulty": id}})


func _begin(params: Dictionary = {}) -> void:
	assert_true(GameAPI.decide({"id": "begin_life", "params": {"seed": 7}.merged(params)})["ok"])


func test_list_and_choice() -> void:
	var list := StartFlow.difficulties()
	assert_eq(list.size(), 3)
	assert_true(bool(list[0]["selected"]), "domyslnie pierwszy poziom")
	for l in list:
		var text := tr(str(l["desc_key"])).format(l["desc_args"])
		assert_ne(tr(str(l["name_key"])), str(l["name_key"]))
		assert_false(text.contains("{"), text)
	assert_true(_pick(HARD)["ok"])
	assert_eq(GameAPI.snapshot()["start_flow"]["difficulty"], HARD)
	assert_true(bool(StartFlow.difficulties()[2]["selected"]))
	assert_false(_pick("nope")["ok"])
	var bad := GameAPI.decide({"id": "begin_life", "params": {"difficulty": "nope"}})
	assert_eq(bad["result"]["why_disabled"], "unknown_difficulty")


func test_choice_reaches_life_from_character_screen() -> void:
	GameAPI.decide({"id": "next_life"})
	if GameAPI.between_screen != GameAPI.SCREEN_CHARACTER_SELECT:
		GameAPI.decide({"id": "tutorial_refuse"})
	assert_true(_pick(HARD)["ok"])
	assert_true(GameAPI.decide({"id": "choose_character", "params": {"character": "condemned"}})["ok"])
	assert_eq(String(Run.difficulty), HARD)
	assert_eq(Run.snapshot()["difficulty"], HARD)
	assert_false(_pick("full_time")["ok"], "w trakcie zlecenia bez zmiany")


func test_default_level_changes_nothing() -> void:
	_begin()
	assert_eq(String(Run.difficulty), "full_time")
	for stat: StringName in Run.Difficulty.STATS:
		assert_eq(Run.effects.stat(stat), 1.0, stat)


func test_multipliers_on_creatures_boss_and_floor_time() -> void:
	_begin()
	var time := Run.phase.floor_time_ticks
	Run.chute.spawn_batch(1, false)
	var v: VictimSystem.VictimInst = Run.chute.waiting()[0]
	v.hp_max = 0
	TrapSystem.arm(v)
	var hp := v.hp_max
	Run.phase._spawn_boss(&"mini", 1.0)
	var boss := Run.phase.boss_hp_max
	var weight := v.weight_id
	GameAPI.end_life(&"test")
	Flow.skip_unlocks()
	_begin({"difficulty": HARD})
	var l: Dictionary = StartFlow.difficulties()[2]
	assert_almost_eq(float(Run.phase.floor_time_ticks), time * float(l["floor_time_mult"]), 1.0)
	Run.chute.spawn_batch(1, false)
	v = Run.chute.waiting()[0]
	v.weight_id = weight
	v.hp_max = 0
	TrapSystem.arm(v)
	assert_almost_eq(float(v.hp_max), hp * float(l["creature_hp_mult"]), 1.0)
	Run.phase._spawn_boss(&"mini", 1.0)
	assert_almost_eq(float(Run.phase.boss_hp_max), boss * float(l["creature_hp_mult"]), 1.0)


func test_shares_multiplied_with_own_row() -> void:
	DB.balance.override("share_gamble.offer_chance_finished", 0.0)
	_begin({"difficulty": HARD})
	Run.phase.won = true
	GameAPI.advance(1)
	var s := GameAPI.last_summary
	var base := int(s["scars_time"]) + int(s["scars_bonus"]) + int(s["scars_found"])
	assert_gt(base, 0)
	assert_eq(s["difficulty"], HARD)
	assert_eq(int(s["scars_total"]), roundi(base * float(StartFlow.difficulties()[2]["shares_mult"])))
	assert_eq(int(s["scars_gained"]), int(s["scars_total"]))
	var sum := 0
	for r: Dictionary in s["scar_rows"]:
		sum += int(r["scars"])
	assert_eq(sum, int(s["scars_total"]), "wiersze raportu sumuja sie do wyniku")


func test_abandoned_pays_nothing() -> void:
	_begin({"difficulty": HARD})
	GameAPI.end_life(LevelSystem.REASON_ABANDONED)
	assert_eq(int(GameAPI.last_summary["scars_total"]), 0)


func test_save_keeps_level() -> void:
	_begin({"difficulty": HARD})
	var d: Dictionary = JSON.parse_string(JSON.stringify(Save.run_to_dict()))
	assert_eq(d["difficulty"], HARD)
	Run.start({"seed": 1})
	assert_eq(String(Run.difficulty), "full_time")
	assert_eq(Save.apply_run_dict(d), "")
	assert_eq(String(Run.difficulty), HARD)
	assert_ne(TrapSystem.hp_mult(), 1.0)
	var meta := Meta.to_dict()
	Meta.reset()
	Meta.load_from_dict(meta)
	assert_eq(String(Meta.last_difficulty), HARD)


func test_tutorial_always_first_level() -> void:
	_pick(HARD)
	StartFlow.begin({"character": "condemned"}, StartFlow.SOURCE_TUTORIAL)
	assert_eq(String(Run.difficulty), "full_time")
	assert_eq(String(Meta.last_difficulty), HARD, "wybor gracza zostaje")


func test_validate_catches_bad_data() -> void:
	var keys := {}
	for l in StartFlow.difficulties():
		keys[l["name_key"]] = true
		keys[l["desc_key"]] = true
	assert_eq(Run.Difficulty.validate(keys), [] as Array[String])
	DB.balance.override("difficulty.levels.overtime.shares_mult", 0.0)
	assert_eq(Run.Difficulty.validate(keys).size(), 1)
