extends GutTest
# M12 §12: TutorialSystem pelny – klucze i teksty, kolejka z priorytetem, oferta ma pierwszenstwo (W2),
# TUTORIAL OFF (bez pokazania i bez zapisu flag), RESET TUTORIAL, raz na gre, hint_target, limit i ttl kolejki.

const Recorder := preload("res://tests/fixtures/event_recorder.gd")

var rec: Recorder


func before_each() -> void:
	EventBus.disable_log()
	GameAPI.max_ticks = 0
	Meta.reset()
	Settings.reset()
	if Run.demon != null:
		Run.demon.clear()
	rec = Recorder.new(["tutorial_shown", "tutorial_hint", "tutorial_queued", "tutorial_dropped", "tutorial_reset"])


func after_each() -> void:
	rec.stop()
	GameAPI.menu_open = false
	if Run.is_alive:
		GameAPI.end_life(&"test")
	if Run.demon != null:
		Run.demon.clear()
	DB.reload()
	Meta.reset()
	Settings.reset()


func _entry(flag: String) -> Dictionary:
	for e: Dictionary in DB.tutorial:
		if str(e["flag"]) == flag:
			return e
	return {}


func _shown() -> Array:
	return rec.of("tutorial_shown").map(func(p: Dictionary) -> String: return p["flag"])


## Zycie bez samouczka startowego (INTRO itd. widziane), demon cichy.
func _quiet_life() -> void:
	GameAPI.start_life({"seed": 1})
	for f: String in ["INTRO", "FIRST_WAVE", "FULL_FLOOR", "FIRST_YEARS"]:
		Meta.tutorial_flags[f] = true
	Run.tutorial.pending.clear()
	Run.demon.clear()
	rec.clear()


func test_all_flags_have_keys_and_strings() -> void:
	var keys := {}
	var f := FileAccess.open("res://locale/strings.csv", FileAccess.READ)
	f.get_csv_line()
	while not f.eof_reached():
		var row := f.get_csv_line()
		if row.size() >= 3:
			keys[row[0]] = row
	assert_gt(DB.tutorial.size(), 40, "kwestie po usunieciu Lat, kart Ocalonych, Zaplecza i Trofeow (22.12.2026)")
	for e: Dictionary in DB.tutorial:
		var k := str(e["key"])
		assert_true(keys.has(k), "klucz %s w strings.csv" % k)
		if keys.has(k):
			assert_ne(str(keys[k][1]).strip_edges(), "", "%s EN" % k)
			assert_ne(str(keys[k][2]).strip_edges(), "", "%s PL" % k)
		assert_true(e.has("priority") and e.has("screen") and e.has("hint_target") and e.has("skippable"),
			"pola M12: %s" % e["flag"])
		assert_eq(str(e.get("once_per", "")), "game", "T1: raz na gre")
	var errs := DB.validate().filter(func(m: String) -> bool: return m.begins_with("tutorial.json"))
	assert_eq(errs, [])


func test_priority_queue() -> void:
	_quiet_life()
	_entry("FIRST_SCAR_FOUND")["priority"] = 5
	_entry("FIRST_RESTOCK")["priority"] = 12
	Run.demon.say(DemonSystem.KIND_TUTORIAL, "TUT_TEST_BUSY", 1.0)
	EventBus.emit(&"scar_found", {"amount": 1, "source": "test", "total": 1})
	EventBus.emit(&"counter_restocked", {})
	assert_eq(rec.count("tutorial_shown"), 0, "trwa kwestia samouczka – kolejne czekaja")
	assert_eq(rec.count("tutorial_queued"), 2)
	GameAPI.advance(DB.balance.s_to_ticks(1.0 + DemonSystem.type_s("TUT_TEST_BUSY")) + 2)
	assert_eq(_shown(), ["FIRST_RESTOCK"], "wyzszy priorytet pierwszy")
	Run.demon.dismiss()
	GameAPI.advance(2)
	assert_eq(_shown(), ["FIRST_RESTOCK", "FIRST_SCAR_FOUND"])
	assert_true(Meta.tutorial_flags["FIRST_SCAR_FOUND"], "flaga przy pokazaniu")


## 21.12.2026 (decyzja autora – demon nie mowi poza samouczkiem): oferta Drobnego Druku nie zajmuje
## dymka, wiec nie opoznia niemodalnego kroku samouczka.
func test_offer_does_not_block_tutorial() -> void:
	_quiet_life()
	Meta.tutorial_flags["FIRST_FINE_PRINT"] = true
	Run.envelopes.make_fine_print_offer()
	assert_true(Run.demon.current.is_empty(), "oferta bez dymka")
	EventBus.emit(&"scar_found", {"amount": 1, "source": "test", "total": 1})
	assert_eq(_shown(), ["FIRST_SCAR_FOUND"], "krok samouczka od razu")


## 21.12.2026: zdarzenia, przy ktorych demon kiedys mowil (Waga, rzadka ofiara, karta Losu, ostatnia minuta,
## Borrowed Minute), nie zajmuja dymka – niemodalny krok samouczka wychodzi w tym samym ticku.
func test_former_demon_lines_do_not_delay_tutorial() -> void:
	_quiet_life()
	for e: Dictionary in DB.tutorial:
		if str(e["flag"]) != "FIRST_SCAR_FOUND":
			Meta.tutorial_flags[str(e["flag"])] = true
	var speech := Recorder.new(["demon_speech"])
	EventBus.emit(&"scales_changed", {"scales": "bloody", "prev": "even"})
	EventBus.emit(&"victim_arrived", {"rare": true, "rare_kind": "innocent"})
	EventBus.emit(&"card_applied", {"ok": true, "is_bad": true})
	Run.sand_ticks = DB.balance.s_to_ticks(30.0)
	GameAPI.advance(2)
	assert_true(Run.demon.current.is_empty() and Run.demon.queue.is_empty(), "demon milczy")
	EventBus.emit(&"scar_found", {"amount": 1, "source": "test", "total": 1})
	assert_true(_shown().has("FIRST_SCAR_FOUND"), "krok samouczka bez opoznienia")
	for p: Dictionary in speech.of("demon_speech"):
		assert_eq(p["kind"], "tutorial", "poza samouczkiem demon_speech nie pada")
	speech.stop()


func test_immediate_priority_goes_straight_to_demon() -> void:
	_quiet_life()
	Run.demon.say(DemonSystem.KIND_TUTORIAL, "TUT_TEST_BUSY", 3.0)
	EventBus.emit(&"alarm_started", {"sand_s": 29.0, "threshold_s": 30.0})
	assert_eq(_shown(), ["FIRST_ALARM"], "alarm (priorytet 20) bez czekania")


func test_skip_setting_hides_without_saving() -> void:
	Settings.tutorial_skip = true
	GameAPI.start_life({"seed": 1})
	GameAPI.advance(DB.balance.s_to_ticks(200.0))
	assert_eq(rec.count("tutorial_shown"), 0)
	assert_eq(Meta.tutorial_flags, {}, "TUTORIAL OFF: flagi nie zapisane")
	assert_eq(TutorialSystem.trigger_meta(&"FIRST_SUMMARY"), "", "ekrany miedzy zyciami tez milcza")


func test_skip_tutorial_action() -> void:
	GameAPI.start_life({"seed": 1})
	GameAPI.decide({"id": "open_menu"})
	assert_true(bool(GameAPI.decide({"id": "skip_tutorial"})["ok"]))
	assert_true(Settings.tutorial_skip)
	var a: Array = GameAPI.available_actions().filter(func(x: Dictionary) -> bool: return x["id"] == &"skip_tutorial")
	assert_false(bool(a[0]["enabled"]))
	assert_eq(a[0]["why_disabled"], GameAPI.WHY_TUTORIAL_OFF)
	GameAPI.decide({"id": "resume"})


func test_reset_clears() -> void:
	GameAPI.start_life({"seed": 1})
	GameAPI.advance(DB.balance.s_to_ticks(2.0))
	assert_true(TutorialSystem.seen_count() > 0)
	Settings.tutorial_skip = true
	GameAPI.decide({"id": "open_menu"})
	assert_true(bool(GameAPI.decide({"id": "reset_tutorial"})["ok"]))
	assert_eq(Meta.tutorial_flags, {})
	assert_false(Settings.tutorial_skip, "RESET TUTORIAL wlacza samouczek")
	assert_eq(rec.count("tutorial_reset"), 1)
	GameAPI.decide({"id": "resume"})


func test_once_per_game_across_lives() -> void:
	GameAPI.start_life({"seed": 1})
	GameAPI.advance(DB.balance.s_to_ticks(30.0))
	var first := rec.count("tutorial_shown")
	assert_gt(first, 0)
	GameAPI.end_life(&"test")
	Run.demon.clear()
	rec.clear()
	GameAPI.start_life({"seed": 1})
	GameAPI.advance(DB.balance.s_to_ticks(30.0))
	assert_eq(rec.count("tutorial_shown"), 0, "drugie zycie nie powtarza kwestii")


func test_hint_target_event() -> void:
	GameAPI.start_life({"seed": 1})
	GameAPI.advance(DB.balance.s_to_ticks(1.0))
	var hints := rec.of("tutorial_hint")
	assert_eq(hints.size(), 1)
	assert_eq(hints[0]["flag"], "INTRO")
	assert_eq(hints[0]["target"], str(_entry("INTRO")["hint_target"]))
	assert_eq(float(hints[0]["ttl_s"]), float(DB.balance.get_value("tutorial.hint_pulse_s", 0.0)))
	assert_eq(rec.of("tutorial_shown")[0]["hint_target"], hints[0]["target"])


func test_queue_cap_and_ttl() -> void:
	_quiet_life()
	Run.demon.say(DemonSystem.KIND_TUTORIAL, "TUT_TEST_BUSY", 200.0)
	EventBus.emit(&"scar_found", {"amount": 1, "source": "test", "total": 1})
	EventBus.emit(&"counter_restocked", {})
	EventBus.emit(&"chute_upgraded", {"path": "crowd"})
	EventBus.emit(&"hand_full", {})
	var cap := int(DB.balance.get_value("tutorial.queue_max", 0))
	assert_eq(Run.tutorial.pending.size(), cap, "max %d oczekujacych" % cap)
	assert_eq(rec.of("tutorial_dropped")[0]["reason"], "queue_full")
	GameAPI.advance(DB.balance.s_to_ticks(float(DB.balance.get_value("tutorial.queue_ttl_s", 0.0)) + 1.0))
	assert_eq(Run.tutorial.pending.size(), 0, "po ttl kolejki przepadaja")
	assert_eq(rec.of("tutorial_dropped").back()["reason"], "expired")
	assert_eq(rec.count("tutorial_shown"), 0)
	assert_false(bool(Meta.tutorial_flags.get("FIRST_SCAR_FOUND", false)), "przepadla kwestia – bez flagi")


func test_screen_entry_waits_for_its_screen() -> void:
	_quiet_life()
	Meta.tutorial_flags["FIRST_ROOM_BUILD"] = true
	var e := _entry("FIRST_SCAR_FOUND")
	e["screen"] = "build"
	EventBus.emit(&"scar_found", {"amount": 1, "source": "test", "total": 1})
	GameAPI.advance(3)
	assert_eq(rec.count("tutorial_shown"), 0, "kwestia ekranu budowy czeka na ten ekran")
	GameAPI.decide({"id": "open_build"})
	GameAPI.advance(2)
	assert_has(_shown(), "FIRST_SCAR_FOUND")
	GameAPI.decide({"id": "close_screen"})


func test_menu_pause_holds_tutorial() -> void:
	_quiet_life()
	GameAPI.decide({"id": "open_menu"})
	EventBus.emit(&"scar_found", {"amount": 1, "source": "test", "total": 1})
	GameAPI.advance(5)
	assert_eq(rec.count("tutorial_shown"), 0, "menu pauzy – samouczek czeka")
	GameAPI.decide({"id": "resume"})
	GameAPI.advance(2)
	assert_eq(_shown(), ["FIRST_SCAR_FOUND"])
