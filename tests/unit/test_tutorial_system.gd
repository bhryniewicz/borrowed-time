extends GutTest

const LegacyBalance := preload("res://tests/fixtures/legacy_balance.gd")

const Recorder := preload("res://tests/fixtures/event_recorder.gd")

var rec: Recorder


func before_each() -> void:
	DB.balance.override("levels.waves.1.1", 0)  # poziom bez konca: bez Kajdan od fal i bez wygranej
	LegacyBalance.apply()  # Z24/Z25/D227 neutralnie – test starej mechaniki
	EventBus.disable_log()
	GameAPI.max_ticks = 0
	Meta.reset()
	Meta.characters_unlocked = [&"condemned", &"butcher"] as Array[StringName]  # bez planszy odblokowania po 1. zyciu
	if Run.demon != null:
		Run.demon.clear()
	rec = Recorder.new(["tutorial_shown", "demon_speech", "demon_speech_ended"])


func after_each() -> void:
	rec.stop()
	GameAPI.end_life(&"test")
	DB.reload()
	Meta.reset()


func test_delayed_trigger_by_ticks() -> void:
	TutorialSystem.entry_of(&"INTRO")["delay_s"] = 1.0  # D250: INTRO bez opoznienia – test opoznienia na kopii wpisu
	GameAPI.start_life({"seed": 1})
	GameAPI.advance(DB.balance.s_to_ticks(1.0) - 1)
	assert_eq(rec.count("tutorial_shown"), 0)
	GameAPI.advance(1)
	assert_eq(rec.count("tutorial_shown"), 1)
	assert_eq(rec.of("tutorial_shown")[0]["flag"], "INTRO")
	assert_eq(rec.of("demon_speech")[0]["key"], "TUT_INTRO_1")
	assert_true(Meta.tutorial_flags["INTRO"])


func test_delay_counts_in_pause() -> void:
	TutorialSystem.entry_of(&"INTRO")["delay_s"] = 1.0
	GameAPI.start_life({"seed": 1})
	Hourglass.push_pause(&"debug")
	GameAPI.advance(DB.balance.s_to_ticks(1.0))
	assert_eq(rec.count("tutorial_shown"), 1, "T2: samouczek nie czeka na koniec pauzy")
	Hourglass.pop_pause(&"debug")


func test_flag_once_per_game() -> void:
	DB.balance.override("hourglass.start_sand", 180)  # bezczynne zycie 3:00 (sekwencja kwestii sprzed D238)
	GameAPI.start_life({"seed": 1})
	GameAPI.advance(DB.balance.s_to_ticks(200.0))
	assert_false(Run.is_alive)
	var flags: Array = rec.of("tutorial_shown").map(func(p: Dictionary) -> String: return p["flag"])
	assert_eq(flags, ["INTRO", "FIRST_WAVE", "FULL_FLOOR", "FIRST_ALARM", "FIRST_DEATH",
		"FIRST_SUMMARY"], "bezczynne zycie: M1 + fala i pelna posadzka (M2) + "
		+ "kwestia podsumowania (M3, target life_summary)")
	assert_eq(rec.of("tutorial_shown")[-1]["target"], "life_summary")
	assert_eq(GameAPI.last_summary["demon_key"], "TUT_FIRST_SUMMARY")
	rec.clear()
	GameAPI.start_life({"seed": 2})
	GameAPI.advance(DB.balance.s_to_ticks(200.0))
	var again: Array = rec.of("tutorial_shown").map(func(p: Dictionary) -> String: return p["flag"])
	assert_true(again.all(func(f: String) -> bool: return f == "FIRST_CHARACTER_UNLOCK"),
		"drugie zycie nie powtarza (nowa moze byc tylko plansza odblokowania postaci – D250 fala 2): %s" % [again])


func test_flags_survive_meta_roundtrip() -> void:
	GameAPI.start_life({"seed": 1})
	GameAPI.advance(DB.balance.s_to_ticks(2.0))
	var first: Array = rec.of("tutorial_shown").map(func(p: Dictionary) -> String: return p["flag"])
	assert_gt(first.size(), 0)
	GameAPI.end_life(&"test")
	var d := Meta.to_dict()
	Meta.reset()
	Meta.load_from_dict(JSON.parse_string(JSON.stringify(d)))
	rec.clear()
	GameAPI.start_life({"seed": 2})
	GameAPI.advance(DB.balance.s_to_ticks(2.0))
	# 21.12.2026: bez „Again. Life n.” demon jest wolny od razu – moze pasc nastepny krok, ale nie juz widziany.
	for p: Dictionary in rec.of("tutorial_shown"):
		assert_false(first.has(p["flag"]), "po restarcie gry kwestia %s juz nie pada" % p["flag"])


func test_skip_all() -> void:
	GameAPI.start_life({"seed": 1})
	Run.demon.clear()
	Run.tutorial.skip_all()
	rec.clear()  # D250: INTRO pada od razu przy starcie (bez opoznienia FIRST_SAND)
	GameAPI.advance(DB.balance.s_to_ticks(200.0))
	assert_eq(rec.count("tutorial_shown"), 0)
	for e: Dictionary in DB.tutorial:
		assert_true(Meta.tutorial_flags[e["flag"]])


func test_death_line_carried_to_next_life() -> void:
	DB.balance.override("hourglass.start_sand", 180)  # smierc w 200 s (sprzed D238)
	GameAPI.start_life({"seed": 1})
	Run.tutorial.trigger(&"INTRO")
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
	# 21.12.2026: demon nie mowi „Again. Life n.” – w kolejce zostaje tylko samouczek.
	for q: Dictionary in Run.demon.queue:
		assert_eq(q["kind"], DemonSystem.KIND_TUTORIAL)


## Q-108: args samouczka z balance.json (TextFmt), --override zmienia tekst. Od 21.12.2026 (oferta schematu
## usunieta) na przykladzie TUT_FIRST_FINE_PRINT {ttl} = envelopes.fine_print_ttl_s.
func test_first_fine_print_ttl_from_balance() -> void:
	GameAPI.start_life({"seed": 1})
	DB.balance.override("envelopes.fine_print_ttl_s", 25)
	Run.demon.clear()
	assert_true(Run.tutorial.trigger(&"FIRST_FINE_PRINT"))
	var shown: Dictionary = rec.of("tutorial_shown").back()
	assert_eq(shown["args"], {"ttl": "25"})
	var said: Dictionary = Run.demon.current if not Run.demon.current.is_empty() else Run.demon.queue.back()
	assert_eq(said["key"], "TUT_FIRST_FINE_PRINT")
	assert_eq(said["args"], {"ttl": "25"})
	assert_false(tr("TUT_FIRST_FINE_PRINT").format(said["args"]).contains("{"), "brak {x} po podstawieniu")


func test_entry_without_args_has_empty_args() -> void:
	assert_eq(TutorialSystem.text_args({"flag": "X", "key": "TUT_FIRST_SAND"}), {})
