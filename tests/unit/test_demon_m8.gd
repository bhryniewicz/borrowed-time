extends GutTest
# M8 §12 (DemonSystem): oferty z typem (demon_offer_shown/expired), withdraw tylko danego typu, druga oferta czeka
# z pelnym ttl, komentarze co >= 180 s, nie przy ofercie, nie w pauzie.

const Recorder := preload("res://tests/fixtures/event_recorder.gd")

var rec: Recorder
var demon: DemonSystem


func before_each() -> void:
	EventBus.disable_log()
	GameAPI.max_ticks = 0
	Meta.reset()
	GameAPI.start_life({"seed": 2})
	Run.demon.clear()
	Run.tutorial.skip_all()
	demon = Run.demon
	Run.schematics.next_offer_tick = 0
	Run.envelopes.fp_next_tick = 0
	rec = Recorder.new(["demon_offer_shown", "demon_offer_expired", "demon_comment"])


func after_each() -> void:
	rec.stop()
	GameAPI.end_life(&"test")
	DB.reset_overrides()
	Meta.reset()


func test_offer_priority_over_dialog() -> void:
	demon.say(&"dialog", "A")
	demon.say(&"offer", "FP", 20.0, {}, {"id": "open_offer", "type": "fine_print"})
	assert_eq(demon.current["key"], "FP")
	assert_eq(rec.of("demon_offer_shown")[0]["type"], "fine_print")
	assert_eq(Run.snapshot()["demon"]["offer"]["type"], "fine_print")


func test_two_offers_queue_second_full_ttl() -> void:
	demon.say(&"offer", "S", 20.0, {}, {"id": "open_offer"})
	demon.say(&"offer", "FP", 20.0, {}, {"id": "open_offer", "type": "fine_print"})
	assert_eq(demon.current["key"], "S")
	demon.withdraw_offers(&"schematic")
	assert_eq(demon.current["key"], "FP", "druga po zamknięciu pierwszej")
	assert_eq(int(demon.current["left_ticks"]), DB.balance.s_to_ticks(20.0), "z pełnym ttl")
	demon.withdraw_offers(&"fine_print")
	assert_true(demon.current.is_empty())


func test_comment_cooldown_180s() -> void:
	DB.balance.override("demon.comment_chance", 1.0)
	Hourglass.add_sand(DB.balance.s_to_ticks(900.0), &"debug")
	var times: Array = []
	for i in 60:
		GameAPI.advance(DB.balance.s_to_ticks(10.0))
		demon.dismiss()
		if rec.count("demon_comment") > times.size():
			times.append(float(rec.of("demon_comment").back()["life_time_s"]))
	assert_gt(times.size(), 1)
	for k in range(1, times.size()):
		assert_gte(float(times[k]) - float(times[k - 1]), 180.0, "co ≥ 3 min")
	assert_gte(float(times[0]), 180.0)


func test_no_comment_during_offer() -> void:
	DB.balance.override("demon.comment_chance", 1.0)
	Hourglass.add_sand(DB.balance.s_to_ticks(900.0), &"debug")
	Run.life_time_ticks = DB.balance.s_to_ticks(400.0)
	demon.say(&"offer", "S", 600.0, {}, {"id": "open_offer"})
	GameAPI.advance(DB.balance.s_to_ticks(60.0))
	assert_eq(rec.count("demon_comment"), 0)
