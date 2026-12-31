extends GutTest
# Nagroda po hordzie: 1 z 3 perkow, blokada reszty, zegar stoi, perk dziala od razu, kolejnosc lup -> nagroda -> oferta.

const Flow := preload("res://tests/fixtures/phase_flow.gd")
const Recorder := preload("res://tests/fixtures/event_recorder.gd")

var rec: RefCounted = null


func before_each() -> void:
	rec = Recorder.new(["reward_offered", "reward_picked", "descend_offered", "boss_killed", "sand_added"])


func after_each() -> void:
	rec.call(&"stop")
	Flow.stop()


func _names() -> Array:
	return rec.get("events").map(func(e: Dictionary) -> String: return str(e["e"])).filter(
		func(n: String) -> bool: return n != "sand_added")


func test_reward_blocks_and_pauses() -> void:
	Flow.start()
	assert_true(Flow.until(PhaseSystem.REWARD))
	assert_eq(GameAPI.overlay(), &"phase_reward")
	var ids := GameAPI.available_actions().map(func(a: Dictionary) -> StringName: return a["id"])
	assert_eq(ids, [&"pick_reward", &"pick_reward", &"pick_reward", &"open_menu"])
	assert_eq(Run.phase.mode(), PhaseSystem.MODE_PREP)
	assert_eq(GameAPI.run_save_block(), GameAPI.WHY_DECISION_OPEN)
	var sand := Run.sand_ticks
	GameAPI.advance(100)
	assert_eq(Run.sand_ticks, sand)
	assert_false(bool(GameAPI.decide({"id": "pick_reward", "params": {"id": "sand_reserve"}})["ok"]), "spoza oferty")
	var cards: Array = GameAPI.snapshot()["run"]["phase"]["reward"]["choices"]
	assert_eq(cards.size(), int(DB.balance.get_value("phase.reward.choices")))
	assert_true(cards[0].has("name_key") and cards[0].has("desc_args") and cards[0].has("icon_id"))


func test_pick_applies_perk_then_offer() -> void:
	Flow.start({"phase.reward.pool": ["careful_hands"]})
	assert_true(Flow.until(PhaseSystem.REWARD))
	assert_eq(Run.phase.reward.choices, [&"careful_hands"] as Array[StringName], "mniejsza pula = mniej kart")
	var before := Run.effects.stat(&"salvage_scrap")
	assert_true(Flow.take_reward())
	assert_gt(Run.effects.stat(&"salvage_scrap"), before)
	assert_eq(Run.perks, [&"careful_hands"] as Array[StringName])
	assert_eq(Run.perk_level(&"careful_hands"), 1)
	assert_eq(Run.phase.phase, PhaseSystem.OFFER)
	assert_eq(_names(), ["boss_killed", "reward_offered", "reward_picked", "descend_offered"])
	assert_true(Hourglass.is_paused_by(Hourglass.PAUSE_PHASE_OFFER))
	assert_false(Hourglass.is_paused_by(Hourglass.PAUSE_PHASE_REWARD))
	Flow.act(&"stay_floor")
	assert_true(Flow.until(PhaseSystem.OFFER))
	assert_eq(rec.call(&"count", "reward_offered"), 1, "posiadany perk nie wraca – pusta pula, od razu oferta")


func test_perk_cap() -> void:
	Flow.start({"phase.reward.max_perks": 0})
	assert_true(Flow.until(PhaseSystem.OFFER))
	assert_eq(rec.call(&"count", "reward_offered"), 0)


func test_choices_repeat_with_seed() -> void:
	var seen: Array = []
	for i in 2:
		Flow.start()
		assert_true(Flow.until(PhaseSystem.REWARD))
		seen.append(Run.phase.reward.choices.duplicate())
		Flow.stop()
	assert_eq(seen[0], seen[1])
	assert_eq(seen[0].size(), 3)


func test_abandon_during_reward_clears_pause() -> void:
	Flow.start()
	assert_true(Flow.until(PhaseSystem.REWARD))
	GameAPI.end_life(&"test")
	assert_false(Hourglass.is_paused())


func test_pool_has_no_time_perks() -> void:
	for id: String in DB.balance.get_value("phase.reward.pool"):
		for e: Dictionary in (DB.get_def(&"perks", StringName(id)) as PerkDef).effects:
			var inner: Dictionary = e.get("effect", e)
			assert_false(["add_sand_instant", "extra_life_minute_once"].has(str(inner["type"])), id)
			assert_ne(str(inner.get("stat", "")), "blood_to_sand_s", id)


func test_bot_takes_reward_and_spins() -> void:
	Flow.start({}, [[{"kind": "horde", "count": 6}], [{"kind": "horde", "count": 1}]])
	Run.blood = 1000
	var bot := BotBase.new(1)
	for i in 600:
		GameAPI.advance(DB.balance.s_to_ticks(1.0))
		bot.phase_step()
		if not Run.is_alive:
			break
	assert_eq(Run.end_reason, LevelSystem.REASON_CLOSED)
	assert_eq(rec.call(&"count", "reward_picked"), 1)
	assert_gt(Run.battle.spins, 0)
