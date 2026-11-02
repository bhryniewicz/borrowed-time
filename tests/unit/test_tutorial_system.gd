extends GutTest

const Recorder := preload("res://tests/fixtures/event_recorder.gd")

var rec: Recorder


func before_each() -> void:
	EventBus.disable_log()
	GameAPI.max_ticks = 0
	Meta.reset()
	if Run.demon != null:
		Run.demon.clear()
	rec = Recorder.new(["tutorial_shown", "demon_speech", "demon_speech_ended"])


func after_each() -> void:
	rec.stop()
	GameAPI.end_life(&"test")
	DB.reload()
	Meta.reset()


func test_delayed_trigger_by_ticks() -> void:
	GameAPI.start_life({"seed": 1})
	GameAPI.advance(DB.balance.s_to_ticks(1.0) - 1)
	assert_eq(rec.count("tutorial_shown"), 0)
	GameAPI.advance(1)
	assert_eq(rec.count("tutorial_shown"), 1)
	assert_eq(rec.of("tutorial_shown")[0]["flag"], "FIRST_SAND")
	assert_eq(rec.of("demon_speech")[0]["key"], "TUT_FIRST_SAND")
	assert_true(Meta.tutorial_flags["FIRST_SAND"])


func test_delay_counts_in_pause() -> void:
	GameAPI.start_life({"seed": 1})
	Hourglass.push_pause(&"debug")
	GameAPI.advance(DB.balance.s_to_ticks(1.0))
	assert_eq(rec.count("tutorial_shown"), 1, "T2: samouczek nie czeka na koniec pauzy")
	Hourglass.pop_pause(&"debug")


func test_flag_once_per_game() -> void:
	GameAPI.start_life({"seed": 1})
	GameAPI.advance(DB.balance.s_to_ticks(200.0))
	assert_false(Run.is_alive)
	var flags: Array = rec.of("tutorial_shown").map(func(p: Dictionary) -> String: return p["flag"])
	assert_eq(flags, ["FIRST_SAND", "FIRST_WAVE", "FULL_FLOOR", "FIRST_ALARM", "FIRST_DEATH", "FIRST_SUMMARY"],
		"bezczynne zycie: M1 + fala i pelna posadzka (M2) + kwestia podsumowania (M3, target life_summary)")
	assert_eq(rec.of("tutorial_shown")[-1]["target"], "life_summary")
	assert_eq(GameAPI.last_summary["demon_key"], "TUT_FIRST_SUMMARY")
	rec.clear()
	GameAPI.start_life({"seed": 2})
	GameAPI.advance(DB.balance.s_to_ticks(200.0))
	assert_eq(rec.count("tutorial_shown"), 0, "drugie zycie nie powtarza")


func test_flags_survive_meta_roundtrip() -> void:
	GameAPI.start_life({"seed": 1})
	GameAPI.advance(DB.balance.s_to_ticks(2.0))
	GameAPI.end_life(&"test")
	var d := Meta.to_dict()
	Meta.reset()
	Meta.load_from_dict(JSON.parse_string(JSON.stringify(d)))
	rec.clear()
	GameAPI.start_life({"seed": 2})
	GameAPI.advance(DB.balance.s_to_ticks(2.0))
	assert_eq(rec.count("tutorial_shown"), 0, "po restarcie gry kwestia juz nie pada")


func test_skip_all() -> void:
	GameAPI.start_life({"seed": 1})
	Run.demon.clear()
	Run.tutorial.skip_all()
	GameAPI.advance(DB.balance.s_to_ticks(200.0))
	assert_eq(rec.count("tutorial_shown"), 0)
	for e: Dictionary in DB.tutorial:
		assert_true(Meta.tutorial_flags[e["flag"]])


func test_death_line_carried_to_next_life() -> void:
	GameAPI.start_life({"seed": 1})
	Run.tutorial.trigger(&"FIRST_SAND")
	Run.demon.dismiss()
	GameAPI.advance(DB.balance.s_to_ticks(200.0))
	assert_eq(Run.demon.current.get("key"), "TUT_FIRST_DEATH")
	rec.clear()
	GameAPI.start_life({"seed": 2})
	assert_eq(Run.demon.current.get("key"), "TUT_FIRST_DEATH", "kwestia smierci przechodzi na nowe zycie")
	# Q-034b: w starym zyciu konczy sie (carried), w nowym wraca z carried = true.
	assert_eq(rec.of("demon_speech_ended")[0]["reason"], "carried")
	var again: Array = rec.of("demon_speech").filter(func(p: Dictionary) -> bool:
		return p["key"] == "TUT_FIRST_DEATH")
	assert_eq(again.size(), 1)
	assert_true(again[0]["carried"])
	assert_eq(rec.count("tutorial_shown"), 0, "flaga nie pada drugi raz")
	assert_eq(Run.demon.queue.back()["key"], "DEMON_LIFE_RESTART")
	assert_eq(Run.demon.queue.back()["args"], {"n": 2})
