extends GutTest
# DemonSystem po 22.12.2026 (decyzja autora – demon nic nie mowi, samouczek usuniety): tylko odczyt fazy i nastroju.


func before_each() -> void:
	EventBus.disable_log()
	Meta.reset()
	GameAPI.start_life({"seed": 1})


func after_each() -> void:
	GameAPI.end_life(&"test")
	DB.reset_overrides()
	Meta.reset()


func test_mood_neutral() -> void:
	assert_eq(Run.demon.mood(), &"neutral")


func test_snapshot_only_mood_and_phase() -> void:
	assert_eq(Run.snapshot()["demon"], {"mood": "neutral", "phase": 1})


func test_no_speech_or_tutorial_actions() -> void:
	var ids: Array = GameAPI.available_actions().map(func(a: Dictionary) -> String: return String(a["id"]))
	for id: String in ["dismiss_speech", "tutorial_next", "skip_tutorial", "reset_tutorial", "buy_envelope", "play_card",
			"pact_choose"]:
		assert_false(ids.has(id), id)
		assert_false(bool(GameAPI.decide({"id": id})["ok"]), id)
