extends GutTest
# M8 §12: Reka – 2 sloty (Deeper Pockets 3, D18), pelna – czeka na wybor, zagranie od razu (summon → Zsyp,
# pact → demon), czyszczenie przy smierci, okno nie pauzuje.

const Recorder := preload("res://tests/fixtures/event_recorder.gd")
const Fx := preload("res://tests/fixtures/envelope_fixtures.gd")

var rec: Recorder = null


func before_each() -> void:
	EventBus.disable_log()
	GameAPI.max_ticks = 0
	Meta.reset()
	Fx.install()
	GameAPI.start_life({"seed": 3})
	Run.tutorial.skip_all()
	Run.demon.clear()


func after_each() -> void:
	if rec != null:
		rec.stop()
		rec = null
	GameAPI.end_life(&"test")
	DB.reset_overrides()
	Meta.reset()


func test_2_slots_and_deeper_pockets() -> void:
	assert_eq(Run.hand.slots(), 2)
	Run.effects.add_mod(&"hand_slots", &"add", 1, &"perk:deeper_pockets")
	assert_eq(Run.hand.slots(), 3)
	Run.effects.add_mod(&"hand_slots", &"add", 5, &"test")
	assert_eq(Run.hand.slots(), 3, "max 3 (D18)")
	assert_eq(int(Run.snapshot()["hand"]["max_slots"]), 3)


func test_add_full_pending() -> void:
	assert_true(Run.hand.add(Fx.entry(&"shuffle_the_line", 1)))
	assert_true(Run.hand.add(Fx.entry(&"call_the_wicked", 2)))
	assert_false(Run.hand.add(Fx.entry(&"last_trial", 3)), "pełna")


func test_play_summon_sets_next_victim() -> void:
	rec = Recorder.new(["card_played", "victim_summoned"])
	Run.hand.add(Fx.entry(&"call_the_wicked", 1))
	var r := GameAPI.decide({"id": "play_card", "params": {"index": 0}})
	assert_true(bool(r["ok"]))
	assert_eq(rec.of("card_played")[0]["target"], "chute")
	assert_eq(rec.of("card_played")[0]["id"], "call_the_wicked")
	assert_eq(Run.chute.summons.size(), 1)
	assert_eq(Run.hand.cards.size(), 0)


func test_play_pact() -> void:
	rec = Recorder.new(["card_played"])
	Run.hand.add(Fx.entry(&"demons_loan", 1))
	var s0 := Run.sand_ticks
	GameAPI.decide({"id": "play_card", "params": {"index": 0}})
	assert_eq(rec.of("card_played")[0]["target"], "demon")
	assert_eq(Run.sand_ticks - s0, DB.balance.s_to_ticks(120.0))


func test_hand_window_no_pause() -> void:
	assert_true(bool(GameAPI.decide({"id": "open_hand"})["ok"]))
	assert_false(Hourglass.is_paused(), "okno Ręki nie pauzuje")
	assert_true(bool(Run.snapshot()["hand"]["open"]))
	GameAPI.decide({"id": "close_hand"})
	assert_false(bool(Run.snapshot()["hand"]["open"]))


func test_clear_on_death() -> void:
	Run.hand.add(Fx.entry(&"call_the_wicked", 1))
	var s := GameAPI.end_life(&"test")
	assert_eq(s["hand_unplayed"], ["call_the_wicked"], "metryka niezagranych")
	GameAPI.start_life({"seed": 4})
	assert_eq(Run.hand.cards.size(), 0, "Ręka znika ze śmiercią")


func test_play_disabled_without_card() -> void:
	var r := GameAPI.decide({"id": "play_card", "params": {"index": 0}})
	assert_eq(r["reason"], "not_available")


# Recenzja M8 uwaga 3: niepowodzenie apply_card -> karta zostaje na tym samym slocie, okno bez zmian,
# decide zwraca odrzucenie (card_failed), bez card_played.
func test_play_failed_keeps_card() -> void:
	DB.override_def("fate_cards/demons_loan", "effects", [{"type": "free_envelope", "value": 0}])
	rec = Recorder.new(["card_played"])
	Run.hand.add(Fx.entry(&"call_the_wicked", 1))
	Run.hand.add(Fx.entry(&"demons_loan", 2))
	GameAPI.decide({"id": "open_hand"})
	var r := GameAPI.decide({"id": "play_card", "params": {"index": 1}})
	assert_false(bool(r["ok"]))
	assert_eq(r["reason"], String(HandSystem.WHY_CARD_FAILED))
	assert_eq(Run.hand.cards.size(), 2, "karta wraca do Ręki")
	assert_eq(Run.hand.cards[1]["card"], &"demons_loan", "ten sam slot")
	assert_eq(int(Run.hand.cards[1]["uid"]), 2)
	assert_true(Run.hand.window_open, "okno bez zmian")
	assert_eq(rec.of("card_played").size(), 0, "zdarzenie tylko przy sukcesie")
	assert_false(Run.hand.played.has("demons_loan"))


# Karta bez efektu implemented: play_card wyszarzone z why_disabled = card_not_ready.
func test_play_disabled_when_card_cannot_work() -> void:
	DB.override_def("fate_cards/demons_loan", "effects", [{"type": "no_such_effect"}])
	Run.hand.add(Fx.entry(&"demons_loan", 1))
	var found := false
	for a: Dictionary in GameAPI.available_actions():
		if a["id"] == &"play_card":
			found = true
			assert_false(bool(a["enabled"]))
			assert_eq(a["why_disabled"], HandSystem.WHY_CARD_NOT_READY)
	assert_true(found)
	var r := GameAPI.decide({"id": "play_card", "params": {"index": 0}})
	assert_eq(r["reason"], "not_available")
	assert_eq(Run.hand.cards.size(), 1)
