extends GutTest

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
	Meta.reset()


func test_dialog_fifo() -> void:
	demon.say(&"dialog", "A")
	demon.say(&"dialog", "B")
	assert_eq(demon.current["key"], "A")
	demon.dismiss()
	assert_eq(demon.current["key"], "B")


func test_offer_before_dialog() -> void:
	demon.say(&"dialog", "A")
	demon.say(&"dialog", "B")
	demon.say(&"offer", "OFFER")
	assert_eq(demon.current["key"], "OFFER", "oferta wypiera dialog")
	assert_eq(rec.of("demon_speech_ended")[0]["reason"], "preempted")
	demon.dismiss()
	assert_eq(demon.current["key"], "A", "wyparty dialog wraca pierwszy")
	demon.dismiss()
	assert_eq(demon.current["key"], "B")


func test_no_two_offers() -> void:
	demon.say(&"offer", "O1")
	demon.say(&"dialog", "D")
	demon.say(&"offer", "O2")
	assert_eq(demon.current["key"], "O1")
	assert_eq(demon.queue[0]["key"], "O2", "druga oferta czeka, przed dialogami")
	demon.dismiss()
	assert_eq(demon.current["key"], "O2")
	demon.dismiss()
	assert_eq(demon.current["key"], "D")


func test_ttl_expires() -> void:
	demon.say(&"dialog", "A", 1.0)
	demon.say(&"dialog", "B", 1.0)
	GameAPI.advance(DB.balance.s_to_ticks(1.0))
	assert_eq(demon.current["key"], "B")
	assert_eq(rec.of("demon_speech_ended")[0]["reason"], "expired")


func test_dialog_ttl_runs_in_pause_offer_does_not() -> void:
	demon.say(&"dialog", "A", 1.0)
	Hourglass.push_pause(&"debug")
	GameAPI.advance(DB.balance.s_to_ticks(1.0))
	assert_true(demon.current.is_empty(), "pauza nie zatrzymuje dymka (AC M1)")
	demon.say(&"offer", "O", 1.0)
	GameAPI.advance(DB.balance.s_to_ticks(5.0))
	assert_eq(demon.current["key"], "O", "oferta stoi w pauzie")
	Hourglass.pop_pause(&"debug")


func test_default_ttl_from_balance() -> void:
	demon.say(&"dialog", "A")
	assert_almost_eq(float(rec.of("demon_speech")[0]["ttl_s"]), float(DB.balance.get_value("demon.speech_ttl_s")), 0.001)


func test_dismiss() -> void:
	var a := _find(&"dismiss_speech")
	assert_false(a["enabled"])
	assert_eq(a["why_disabled"], &"no_speech")
	demon.say(&"dialog", "A")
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
