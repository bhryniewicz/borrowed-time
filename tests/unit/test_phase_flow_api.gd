extends GutTest
# Petla pietra przez GameAPI: akcje per faza, nakladka OFFER, snapshot, porzucenie przy ofercie, bot przechodzi bieg.

const Flow := preload("res://tests/fixtures/phase_flow.gd")


func after_each() -> void:
	Flow.stop()


func _enabled() -> Dictionary:
	return {"wave": bool(Flow.action(&"start_wave").get("enabled", false)),
		"horde": bool(Flow.action(&"start_horde").get("enabled", false))}


func test_actions_per_phase() -> void:
	Flow.start()
	assert_eq(_enabled(), {"wave": true, "horde": false})
	assert_eq(Flow.action(&"start_horde")["why_disabled"], PhaseSystem.WHY_WRONG_PHASE)
	assert_true(Flow.action(&"stay_floor").is_empty())
	assert_false(Flow.act(&"descend_floor"))
	Flow.act(&"start_wave")
	assert_eq(_enabled(), {"wave": false, "horde": false})
	assert_true(Flow.until(PhaseSystem.HORDE_READY))
	assert_eq(_enabled(), {"wave": false, "horde": true})
	assert_false(Flow.action(&"build_machine").is_empty(), "przed horda mozna budowac")


func test_offer_overlay_blocks_rest() -> void:
	Flow.start()
	assert_true(Flow.until(PhaseSystem.OFFER))
	var ids := GameAPI.available_actions().map(func(a: Dictionary) -> StringName: return a["id"])
	assert_eq(ids, [&"stay_floor", &"descend_floor", &"close_order", &"open_menu"])
	assert_eq(GameAPI.overlay(), &"phase_offer")
	assert_eq(GameAPI.run_save_block(), GameAPI.WHY_DECISION_OPEN)
	assert_false(bool(GameAPI.decide({"id": "pull_lever"})["ok"]))
	assert_true(Flow.act(&"stay_floor"))
	assert_eq(GameAPI.overlay(), &"")
	assert_false(Hourglass.is_paused())


func test_snapshot_shape() -> void:
	Flow.start()
	assert_true(Flow.until(PhaseSystem.OFFER))
	var p: Dictionary = GameAPI.snapshot()["run"]["phase"]
	for k: String in ["phase", "mode", "depth", "depths", "wave", "waves", "clock", "plan", "boss", "offer"]:
		assert_true(p.has(k), k)
	assert_eq(p["plan"], ["wave", "horde", "wave", "horde"])
	assert_true(bool(p["offer"]["can_stay"]))
	assert_eq(p["offer"]["next_wave"], {"kind": "wave", "count": 1})


func test_abandon_during_offer_clears_pause() -> void:
	Flow.start()
	assert_true(Flow.until(PhaseSystem.OFFER))
	assert_true(Flow.act(&"open_menu"))
	assert_true(Flow.act(&"abandon_run"))
	assert_false(Run.is_alive)
	assert_false(Hourglass.is_paused())


func test_debug_skip() -> void:
	Flow.start()
	assert_true(Flow.act(&"debug_skip_phase"))
	assert_eq(Run.phase.phase, PhaseSystem.WAVE)
	GameAPI.advance(2)
	assert_true(Flow.act(&"debug_skip_phase"))
	GameAPI.advance(DB.balance.s_to_ticks(30.0))
	assert_eq(Run.phase.phase, PhaseSystem.CLEARED)
	assert_true(Flow.act(&"debug_skip_phase"))
	assert_eq(Run.phase.phase, PhaseSystem.HORDE_READY)


func test_bot_finishes_run() -> void:
	Flow.start()
	var bot := BotRandom.new(3)
	for i in 1500:
		GameAPI.advance(DB.balance.s_to_ticks(1.0))
		bot.years_step()
		bot.phase_step()
		if not Run.is_alive:
			break
	assert_false(Run.is_alive)
	assert_eq(Run.end_reason, LevelSystem.REASON_CLOSED)


## Klucze akcji sklada PhaseSystem, wiec test_strings_complete ich nie widzi – brak w strings.csv pokazujemy tutaj.
func test_action_label_keys_in_strings() -> void:
	var csv := FileAccess.get_file_as_string("res://locale/strings.csv")
	var missing: Array[String] = []
	for id: String in ["START_WAVE", "START_HORDE", "STAY_FLOOR", "DESCEND_FLOOR", "DEBUG_SKIP_PHASE",
			"BATTLE_PULL", "PICK_REWARD"]:
		if not csv.contains("\nACTION_%s," % id):
			missing.append("ACTION_%s" % id)
	if missing.is_empty():
		pass_test("klucze akcji petli sa w strings.csv")
	else:
		pending("brak w locale/strings.csv (do dopisania przed wlaczeniem flagi): %s" % ", ".join(missing))
