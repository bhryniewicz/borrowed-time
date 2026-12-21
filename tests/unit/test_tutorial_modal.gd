extends GutTest
# D250 (mechaniki/14 §11): okno samouczka – pauza tutorial_modal, kroki (tutorial_step), tutorial_next, zamkniecie
# (tutorial_closed + flaga), kolejka okien po kolei bez przepadania, blokada innych akcji (why tutorial_modal),
# akcja, ktora wyzwolila okno, konczy sie normalnie, okna miedzy zyciami (trigger_meta), TUTORIAL OFF, zapis zycia
# (okno sie nie zapisuje), niemodalne wpisy jak dawniej, bot zamyka okno.

const Recorder := preload("res://tests/fixtures/event_recorder.gd")

var rec: Recorder
var _modal_was: bool
var _intro_steps: Array = []


func before_each() -> void:
	_modal_was = TutorialSystem.modal_enabled
	TutorialSystem.modal_enabled = true
	EventBus.disable_log()
	GameAPI.max_ticks = 0
	Meta.reset()
	Meta.characters_unlocked = [&"condemned", &"butcher"] as Array[StringName]  # bez planszy odblokowania po 1. zyciu
	# Start zycia bez kwestii fali/podlogi/roku (licza czas takze w pauzie okna INTRO – T2).
	for f: String in ["FIRST_WAVE", "FULL_FLOOR", "FIRST_YEARS"]:
		Meta.tutorial_flags[f] = true
	# Fala 2: INTRO ma wiele krokow – testy silnika na jednym kroku (DB.reload w after_each przywraca dane);
	# prawdziwe kroki INTRO sprawdza test_intro_real_steps.
	_intro_steps = TutorialSystem.entry_of(&"INTRO")["steps"]
	TutorialSystem.entry_of(&"INTRO")["steps"] = [_intro_steps[0]]
	Settings.reset()
	if Run.demon != null:
		Run.demon.clear()
	rec = Recorder.new(["tutorial_shown", "tutorial_step", "tutorial_closed", "tutorial_dropped", "demon_speech",
		"tutorial_queued"])


func after_each() -> void:
	rec.stop()
	GameAPI.menu_open = false
	if Run.is_alive:
		GameAPI.end_life(&"test")
	TutorialSystem.drop_active(&"test")
	TutorialSystem.waiting.clear()
	TutorialSystem.modal_enabled = _modal_was
	DB.reload()
	Meta.reset()
	Settings.reset()


func _ids() -> Array:
	return GameAPI.available_actions().map(func(a: Dictionary) -> String: return String(a["id"]))


func _next() -> Dictionary:
	return GameAPI.decide({"id": "tutorial_next"})


## Fala 2: zamyka cale biezace okno (wszystkie kroki) – wynik ostatniego tutorial_next.
func _close() -> Dictionary:
	var r := _next()
	while bool(r.get("ok", false)) and not bool(r["result"].get("closed", true)):
		r = _next()
	return r


## Zycie z oknem INTRO zamknietym i reszta startu widziana (demon cichy).
func _quiet_life() -> void:
	GameAPI.start_life({"seed": 1})
	_close()
	for f: String in ["FIRST_WAVE", "FULL_FLOOR", "FIRST_YEARS"]:
		Meta.tutorial_flags[f] = true
	Run.tutorial.pending.clear()
	Run.demon.clear()
	rec.clear()


func test_intro_opens_modal_with_pause() -> void:
	GameAPI.start_life({"seed": 1})
	assert_true(Hourglass.is_paused_by(&"tutorial_modal"), "okno pauzuje piasek")
	assert_eq(rec.count("tutorial_shown"), 1)
	assert_true(bool(rec.of("tutorial_shown")[0]["modal"]))
	assert_eq(rec.count("demon_speech"), 0, "okno nie idzie przez demon.say")
	var st: Dictionary = rec.of("tutorial_step")[0]
	assert_eq(st, {"flag": "INTRO", "index": 0, "count": 1, "key": "TUT_INTRO_1",
		"args": TutorialSystem.text_args(TutorialSystem.entry_of(&"INTRO")), "hint_target": "hourglass", "target": ""})
	assert_eq(GameAPI.tutorial_active(), st, "odczyt dla UI = ostatni krok")
	assert_false(bool(Meta.tutorial_flags.get("INTRO", false)), "flaga dopiero przy zamknieciu")
	var sand := Hourglass.sand_s()
	GameAPI.advance(DB.balance.s_to_ticks(5.0))
	assert_eq(Hourglass.sand_s(), sand, "piasek stoi przy oknie")
	var r := _close()
	assert_true(bool(r["ok"]))
	assert_true(bool(r["result"]["closed"]))
	assert_eq(rec.of("tutorial_closed"), [{"flag": "INTRO", "count": 1, "reason": "next"}])
	assert_false(Hourglass.is_paused_by(&"tutorial_modal"))
	assert_true(bool(Meta.tutorial_flags["INTRO"]))
	assert_eq(GameAPI.tutorial_active(), {})


func test_only_tutorial_next_available() -> void:
	GameAPI.start_life({"seed": 1})
	assert_eq(_ids(), ["tutorial_next", "open_menu"])
	var a: Dictionary = GameAPI.available_actions()[0]
	assert_eq(a["kind"], TutorialSystem.KIND_ACTION)
	assert_eq(a["preview"]["flag"], "INTRO")
	var r := GameAPI.decide({"id": "noop"})
	assert_false(bool(r["ok"]))
	assert_eq(r["reason"], "not_available")
	assert_eq(r["result"]["why_disabled"], "tutorial_modal")
	_close()
	assert_false(GameAPI.decide({"id": "tutorial_next"})["ok"], "bez okna tutorial_next niedostepne")
	assert_true(_ids().has("noop"))


func test_multi_step_entry() -> void:
	TutorialSystem.entry_of(&"INTRO")["steps"] = [{"key": "TUT_INTRO_1", "hint_target": "hourglass"},
		{"key": "TUT_FIRST_WAVE", "hint_target": "chute"}, {"key": "TUT_FIRST_PLACE", "hint_target": "machine"}]
	GameAPI.start_life({"seed": 1})
	assert_eq(rec.count("tutorial_step"), 1)
	assert_false(bool(_next()["result"]["closed"]))
	assert_false(bool(_next()["result"]["closed"]))
	var steps := rec.of("tutorial_step")
	assert_eq(steps.map(func(p: Dictionary) -> int: return int(p["index"])), [0, 1, 2])
	assert_eq(steps.map(func(p: Dictionary) -> String: return str(p["hint_target"])), ["hourglass", "chute", "machine"])
	assert_eq(int(steps[2]["count"]), 3)
	assert_true(Hourglass.is_paused_by(&"tutorial_modal"), "okno trwa do ostatniego kroku")
	assert_eq(rec.count("tutorial_closed"), 0)
	assert_true(bool(_next()["result"]["closed"]))
	assert_eq(rec.of("tutorial_closed")[0]["count"], 3)
	assert_eq(rec.count("tutorial_shown"), 1, "tutorial_shown raz na okno")


func test_queued_modals_one_after_another_without_expiry() -> void:
	GameAPI.start_life({"seed": 1})
	EventBus.emit(&"key_gained", {"count": 1, "keys": 1, "source": "test"})
	EventBus.emit(&"crystal_gained", {"crystal": "quartz", "source": "test"})
	assert_eq(String(GameAPI.tutorial_active()["flag"]), "INTRO", "drugie okno czeka")
	GameAPI.advance(DB.balance.s_to_ticks(float(DB.balance.get_value("tutorial.queue_ttl_s", 0.0)) + 5.0))
	assert_eq(rec.count("tutorial_dropped"), 0, "okna nie przepadaja po queue_ttl_s")
	_close()
	assert_eq(String(GameAPI.tutorial_active().get("flag", "")), "FIRST_KEY", "nastepne okno od razu po zamknieciu")
	assert_true(Hourglass.is_paused_by(&"tutorial_modal"))
	_close()
	assert_eq(String(GameAPI.tutorial_active().get("flag", "")), "FIRST_CRYSTAL", "po kolei, wg zgloszenia")
	_close()
	var closed := rec.of("tutorial_closed").map(func(p: Dictionary) -> String: return str(p["flag"]))
	assert_eq(closed, ["INTRO", "FIRST_KEY", "FIRST_CRYSTAL"])


func test_triggering_action_completes() -> void:
	_quiet_life()
	var r := GameAPI.decide({"id": "open_backroom", "params": {}})
	assert_true(bool(r["ok"]), "akcja, ktora wyzwolila okno, konczy sie normalnie")
	assert_eq(Run.screen(), &"backroom")
	assert_eq(String(GameAPI.tutorial_active()["flag"]), "FIRST_BACKROOM")
	assert_true(Hourglass.is_paused_by(&"tutorial_modal"), "D237: Zaplecze nie pauzuje – stoi tylko okno samouczka")
	assert_false(Hourglass.is_paused_by(&"backroom"))
	assert_false(GameAPI.decide({"id": "close_screen", "params": {}})["ok"])
	_close()
	assert_true(bool(GameAPI.decide({"id": "close_screen", "params": {}})["ok"]))
	assert_false(Hourglass.is_paused())


func test_screen_gate_waits_for_screen() -> void:
	_quiet_life()
	var e := TutorialSystem.entry_of(&"FIRST_KEY")
	e["screen"] = "backroom"
	EventBus.emit(&"key_gained", {"count": 1, "keys": 1, "source": "test"})
	GameAPI.advance(DB.balance.s_to_ticks(60.0))
	assert_eq(GameAPI.tutorial_active(), {}, "okno ekranu Zaplecza czeka na Zaplecze")
	Meta.tutorial_flags["FIRST_BACKROOM"] = true
	GameAPI.decide({"id": "open_backroom", "params": {}})
	GameAPI.advance(1)
	assert_eq(String(GameAPI.tutorial_active().get("flag", "")), "FIRST_KEY")


func test_menu_blocks_and_skip_closes() -> void:
	_quiet_life()
	GameAPI.decide({"id": "open_menu"})
	EventBus.emit(&"key_gained", {"count": 1, "keys": 1, "source": "test"})
	GameAPI.advance(5)
	assert_eq(GameAPI.tutorial_active(), {}, "menu pauzy – okno czeka")
	GameAPI.decide({"id": "resume"})
	GameAPI.advance(1)
	assert_eq(String(GameAPI.tutorial_active().get("flag", "")), "FIRST_KEY")
	assert_true(bool(GameAPI.decide({"id": "open_menu"})["ok"]), "Esc w trakcie okna")
	assert_true(bool(GameAPI.decide({"id": "skip_tutorial"})["ok"]))
	assert_eq(GameAPI.tutorial_active(), {}, "TUTORIAL OFF zamyka okno")
	assert_eq(rec.of("tutorial_closed").back()["reason"], "skipped")
	assert_false(Hourglass.is_paused_by(&"tutorial_modal"))
	assert_false(bool(Meta.tutorial_flags.get("FIRST_KEY", false)))
	GameAPI.decide({"id": "resume"})
	assert_false(Hourglass.is_paused())


func test_tutorial_off_shows_nothing() -> void:
	Settings.tutorial_skip = true
	GameAPI.start_life({"seed": 1})
	assert_eq(GameAPI.tutorial_active(), {})
	assert_false(Hourglass.is_paused())


func test_between_lives_modal() -> void:
	_quiet_life()
	GameAPI.end_life(&"test")
	assert_eq(String(GameAPI.tutorial_active().get("flag", "")), "FIRST_SUMMARY")
	assert_eq(String(GameAPI.tutorial_active()["target"]), "life_summary")
	assert_eq(_ids(), ["tutorial_next", "quit", "skip_tutorial", "reset_tutorial"])
	assert_false(GameAPI.decide({"id": "open_scar_tree"})["ok"])
	_close()
	assert_true(bool(Meta.tutorial_flags["FIRST_SUMMARY"]))
	var r := GameAPI.decide({"id": "open_scar_tree"})
	assert_true(bool(r["ok"]))
	assert_eq(r["result"]["tutorial_key"], "TUT_FIRST_SCAR_TREE")
	assert_eq(String(GameAPI.tutorial_active()["flag"]), "FIRST_SCAR_TREE")
	assert_eq(String(GameAPI.tutorial_active()["target"]), "scar_tree")
	_close()
	assert_eq(GameAPI.decide({"id": "close_scar_tree"})["ok"], true)
	assert_eq(GameAPI.decide({"id": "open_scar_tree"})["result"]["tutorial_key"], "", "raz na gre")


func test_between_lives_waiting_queue() -> void:
	_quiet_life()
	GameAPI.end_life(&"test")
	assert_eq(TutorialSystem.trigger_meta(&"FIRST_PERK"), "TUT_FIRST_PERK", "czeka za FIRST_SUMMARY")
	assert_eq(String(GameAPI.tutorial_active()["flag"]), "FIRST_SUMMARY")
	_close()
	assert_eq(String(GameAPI.tutorial_active()["flag"]), "FIRST_PERK")
	_close()
	assert_eq(GameAPI.tutorial_active(), {})


func test_life_end_drops_open_modal() -> void:
	GameAPI.start_life({"seed": 1})
	GameAPI.end_life(&"test")
	assert_eq(rec.of("tutorial_dropped")[0]["flag"], "INTRO")
	assert_false(bool(Meta.tutorial_flags.get("INTRO", false)), "kwestia wroci")
	assert_false(Hourglass.is_paused_by(&"tutorial_modal"))


func test_save_load_does_not_keep_modal() -> void:
	GameAPI.start_life({"seed": 1})
	assert_eq(GameMenu.save_block(), &"", "okno nie blokuje zapisu")
	var d := Save.run_to_dict()
	var hg: Dictionary = (JSON.to_native(d["state"]) as Dictionary)["hourglass"]
	assert_false((hg["_pauses"] as Dictionary).has("tutorial_modal"), "pauza okna poza zapisem")
	GameAPI.resume_from_save(d)
	assert_false(Hourglass.is_paused_by(&"tutorial_modal"), "po wczytaniu brak pauzy okna")
	assert_false(bool(Meta.tutorial_flags.get("INTRO", false)))
	GameAPI.advance(1)
	assert_eq(String(GameAPI.tutorial_active().get("flag", "")), "INTRO", "kwestia wraca po wczytaniu")


func test_non_modal_entry_uses_speech() -> void:
	_quiet_life()
	assert_true(Run.tutorial.trigger(&"FIRST_SACRIFICE"))
	assert_eq(GameAPI.tutorial_active(), {})
	assert_eq(rec.count("tutorial_step"), 0)
	assert_eq(rec.of("demon_speech")[0]["key"], "TUT_FIRST_SACRIFICE")
	assert_true(bool(Meta.tutorial_flags["FIRST_SACRIFICE"]))


func test_bot_closes_modal() -> void:
	GameAPI.start_life({"seed": 1})
	var bot := BotBase.new()
	assert_eq(bot.tutorial_step(), 1)
	assert_eq(GameAPI.tutorial_active(), {})


func test_modal_entries_schema() -> void:
	var nonmodal := ["FIRST_ALARM", "FIRST_DEATH", "FIRST_PLAY_CARD", "FIRST_SACRIFICE", "FIRST_RARITY_7",
		"FIRST_TRAY_FULL", "FIRST_AUTO_CHOIR"]
	for e: Dictionary in DB.tutorial:
		assert_eq(bool(e.get("modal", true)), not nonmodal.has(str(e["flag"])), "modal %s" % e["flag"])
		assert_false(TutorialSystem.steps_of(e).is_empty())
	assert_true(TutorialSystem.entry_of(&"FIRST_SAND").is_empty(), "INTRO zastapilo FIRST_SAND")
	for k in ["TIME", "PARTS", "CRYSTAL", "CURRENCY", "BOON", "YEARS", "SUMMON", "PACT"]:
		assert_false(TutorialSystem.entry_of(StringName("FIRST_CARD_" + k)).is_empty(), k)


## Fala 2 (D250): prawdziwe INTRO – kilkanascie krokow, kazdy z tekstem PL (ta sama tresc w en i pl) i celem
## z rejestru; zamyka sie po `count` razy tutorial_next.
func test_intro_real_steps() -> void:
	TutorialSystem.entry_of(&"INTRO")["steps"] = _intro_steps
	assert_gte(_intro_steps.size(), 10, "INTRO uczy petli w wielu krokach")
	var targets := {}
	for s: Dictionary in _intro_steps:
		assert_ne(tr(str(s["key"])), str(s["key"]), "tekst %s" % s["key"])
		targets[str(s["hint_target"])] = true
	assert_gte(targets.size(), 8, "rozne cele podswietlenia")
	GameAPI.start_life({"seed": 1})
	var n := _intro_steps.size()
	for i in n - 1:
		assert_false(bool(_next()["result"]["closed"]), "krok %d" % i)
	assert_true(bool(_next()["result"]["closed"]))
	assert_eq(int(rec.of("tutorial_closed")[0]["count"]), n)
	assert_false(str(rec.of("tutorial_step")[0]["args"].get("sand", "")).is_empty(), "{sand} z args")
