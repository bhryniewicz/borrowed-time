extends GutTest
# DemonSystem po 21.12.2026 (decyzja autora – demon nie mowi do gracza poza samouczkiem): kolejka tylko kwestii
# samouczka i zadania Daniny; zdarzenia gry (Waga, rzadka ofiara, karta Losu, ostatnia minuta) nie dodaja kwestii;
# stare zapisy z dymkami usunietych rodzajow wczytuja sie bez nich.

const Recorder := preload("res://tests/fixtures/event_recorder.gd")

var rec: Recorder
var demon: DemonSystem


func before_each() -> void:
	EventBus.disable_log()
	GameAPI.max_ticks = 0
	Meta.reset()
	GameAPI.start_life({"seed": 1})
	Run.demon.clear()
	Run.tutorial.skip_all()
	demon = Run.demon
	rec = Recorder.new(["demon_speech", "demon_speech_ended"])


func after_each() -> void:
	rec.stop()
	GameAPI.end_life(&"test")
	DB.reset_overrides()
	Meta.reset()


func test_tutorial_fifo() -> void:
	demon.say(DemonSystem.KIND_TUTORIAL, "A")
	demon.say(DemonSystem.KIND_TUTORIAL, "B")
	assert_eq(demon.current["key"], "A")
	demon.dismiss()
	assert_eq(demon.current["key"], "B")


func test_tribute_preempts_tutorial() -> void:
	demon.say(DemonSystem.KIND_TUTORIAL, "A")
	demon.say(DemonSystem.KIND_TRIBUTE, "T", 5.0, {}, {"id": "pay_tribute"})
	assert_eq(demon.current["key"], "T", "zadanie Daniny wypiera kwestie")
	assert_eq(rec.of("demon_speech_ended")[0]["reason"], "preempted")
	demon.withdraw_kind(DemonSystem.KIND_TRIBUTE)
	assert_eq(demon.current["key"], "A", "wyparta kwestia wraca pierwsza")


func test_ttl_expires() -> void:
	demon.say(DemonSystem.KIND_TUTORIAL, "A", 1.0)
	demon.say(DemonSystem.KIND_TUTORIAL, "B", 1.0)
	GameAPI.advance(DB.balance.s_to_ticks(1.0))
	assert_eq(demon.current["key"], "B")
	assert_eq(rec.of("demon_speech_ended")[0]["reason"], "expired")


func test_tutorial_ttl_runs_in_pause_tribute_does_not() -> void:
	demon.say(DemonSystem.KIND_TUTORIAL, "A", 1.0)
	Hourglass.push_pause(&"debug")
	GameAPI.advance(DB.balance.s_to_ticks(1.0))
	assert_true(demon.current.is_empty(), "pauza nie zatrzymuje dymka (AC M1)")
	demon.say(DemonSystem.KIND_TRIBUTE, "T", 1.0)
	GameAPI.advance(DB.balance.s_to_ticks(5.0))
	assert_eq(demon.current["key"], "T", "Danina stoi w pauzie")
	Hourglass.pop_pause(&"debug")


## Z11: czas dymka = ui.demon_hold_s + pisanie (tekst EN / ui.demon_type_cps); klucz bez tekstu – sam hold.
func test_default_ttl_from_balance() -> void:
	demon.say(DemonSystem.KIND_TUTORIAL, "A")
	var hold := float(DB.balance.get_value("ui.demon_hold_s"))
	assert_almost_eq(float(rec.of("demon_speech")[0]["ttl_s"]), hold, 0.051)
	demon.dismiss()
	demon.say(DemonSystem.KIND_TUTORIAL, "TUT_FIRST_KEY")
	var text := String(TranslationServer.get_translation_object("en").get_message(&"TUT_FIRST_KEY"))
	assert_gt(text.length(), 0)
	var exp := hold + text.length() / float(DB.balance.get_value("ui.demon_type_cps"))
	assert_almost_eq(float(rec.of("demon_speech")[1]["ttl_s"]), exp, 0.051, "pisanie + 4 s")
	assert_almost_eq(float(rec.of("demon_speech")[1]["type_s"]), exp - hold, 0.001)


## 21.12.2026: dawne przyczyny kwestii (Z11) – cisza; zadnego demon_speech poza samouczkiem.
func test_game_events_do_not_speak() -> void:
	EventBus.emit(&"scales_changed", {"scales": "bloody", "prev": "even"})
	EventBus.emit(&"victim_arrived", {"rare": true, "rare_kind": "innocent"})
	EventBus.emit(&"card_applied", {"ok": true, "is_bad": true})
	Run.sand_ticks = DB.balance.s_to_ticks(30.0)
	Hourglass.add_sand(DB.balance.s_to_ticks(900.0), &"debug")
	GameAPI.advance(DB.balance.s_to_ticks(400.0))
	assert_true(demon.current.is_empty() and demon.queue.is_empty())
	assert_eq(rec.count("demon_speech"), 0)


## 21.12.2026: oferta schematu / Drobnego Druku bez dymka; stan oferty (run.demon.offer) z systemow – przyciski ofert.
func test_offers_without_speech() -> void:
	var offers := Recorder.new(["demon_offer_shown", "demon_offer_expired"])
	Run.schematics.make_offer()
	assert_true(demon.current.is_empty(), "bez dymka")
	assert_eq(rec.count("demon_speech"), 0)
	var o: Dictionary = Run.snapshot()["demon"]["offer"]
	assert_eq(o["type"], "schematic")
	assert_almost_eq(float(o["ttl_s"]), float(DB.balance.get_value("schematics.offer_ttl_s")), 0.001)
	assert_eq(offers.of("demon_offer_shown")[0]["type"], "schematic")
	assert_true(GameAPI.decide({"id": "open_offer"})["ok"], "przycisk oferty dziala")
	offers.stop()


func test_fine_print_offer_state() -> void:
	var offers := Recorder.new(["demon_offer_shown", "demon_offer_expired"])
	Run.envelopes.make_fine_print_offer()
	assert_true(demon.current.is_empty())
	assert_eq(Run.snapshot()["demon"]["offer"]["type"], "fine_print")
	GameAPI.advance(DB.balance.s_to_ticks(float(DB.balance.get_value("envelopes.fine_print_ttl_s"))) + 2)
	assert_eq(Run.snapshot()["demon"]["offer"], {}, "po czasie oferta znika")
	assert_eq(offers.of("demon_offer_expired")[0]["type"], "fine_print")
	assert_eq(rec.count("demon_speech"), 0)
	offers.stop()


## Stary zapis: dymki usunietych rodzajow (dialog, comment, event, offer) znikaja przy wczytaniu, samouczek zostaje.
func test_after_load_drops_removed_kinds() -> void:
	demon.current = {"kind": &"comment", "key": "DEMON_RUN_EVEN_1", "args": {}, "ttl_ticks": 80, "left_ticks": 40,
		"action": {}, "cause": ""}
	demon.queue.assign([
		{"kind": &"dialog", "key": "DEMON_RESUME", "args": {}, "ttl_ticks": 80, "left_ticks": 80, "action": {}},
		{"kind": &"tutorial", "key": "TUT_FIRST_KEY", "args": {}, "ttl_ticks": 80, "left_ticks": 80, "action": {}},
		{"kind": &"offer", "key": "OFFER_SAY_1", "args": {}, "ttl_ticks": 80, "left_ticks": 80, "action": {}},
	])
	demon.after_load()
	assert_eq(demon.current["key"], "TUT_FIRST_KEY")
	assert_true(demon.queue.is_empty())
	assert_true(demon.current_json().has("kind"))


func test_carried_entries_of_removed_kinds_dropped() -> void:
	var d := DemonSystem.new([{"kind": "dialog", "key": "X"}, {"kind": "tutorial", "key": "T"}])
	assert_eq(d.queue.size(), 1)
	assert_eq(d.queue[0]["key"], "T")


func test_dismiss() -> void:
	var a := _find(&"dismiss_speech")
	assert_false(a["enabled"])
	assert_eq(a["why_disabled"], &"no_speech")
	demon.say(DemonSystem.KIND_TUTORIAL, "A")
	var r := GameAPI.decide({"id": "dismiss_speech"})
	assert_true(r["ok"])
	assert_true(demon.current.is_empty())
	assert_eq(rec.of("demon_speech_ended")[0]["reason"], "dismissed")
	assert_false(GameAPI.decide({"id": "dismiss_speech"})["ok"])


func test_mood_neutral() -> void:
	assert_eq(demon.mood(), &"neutral")


func _find(id: StringName) -> Dictionary:
	for a in GameAPI.available_actions():
		if a["id"] == id:
			return a
	return {}
