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
	# mechanika kolejki bez limitu speech_gap_s (Z11 – osobne testy nizej)
	DB.balance.override("demon.gap_kinds", [])
	rec = Recorder.new(["demon_speech", "demon_speech_ended"])


func after_each() -> void:
	rec.stop()
	GameAPI.end_life(&"test")
	DB.reset_overrides()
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


## Z11: czas dymka = ui.demon_hold_s + pisanie (tekst EN / ui.demon_type_cps); klucz bez tekstu – sam hold.
func test_default_ttl_from_balance() -> void:
	demon.say(&"dialog", "A")
	var hold := float(DB.balance.get_value("ui.demon_hold_s"))
	assert_almost_eq(float(rec.of("demon_speech")[0]["ttl_s"]), hold, 0.051)
	demon.dismiss()
	demon.say(&"dialog", "DEMON_LAST_MINUTE")
	var text := String(TranslationServer.get_translation_object("en").get_message(&"DEMON_LAST_MINUTE"))
	assert_gt(text.length(), 0)
	var exp := hold + text.length() / float(DB.balance.get_value("ui.demon_type_cps"))
	assert_almost_eq(float(rec.of("demon_speech")[1]["ttl_s"]), exp, 0.051, "pisanie + 4 s")
	assert_almost_eq(float(rec.of("demon_speech")[1]["type_s"]), exp - hold, 0.001)


## Z11 (D212): poza zdarzeniami dialogi/komentarze najwyzej raz na demon.speech_gap_s – czekaja w kolejce.
func test_speech_gap_for_dialogs() -> void:
	DB.balance.override("demon.gap_kinds", ["dialog", "comment"])
	demon.say(&"dialog", "A")
	demon.say(&"dialog", "B")
	demon.dismiss()
	assert_true(demon.current.is_empty(), "B czeka – limit 45 s")
	demon.say(&"tutorial", "T")
	assert_eq(demon.current["key"], "T", "samouczek poza limitem (gap_kinds)")
	demon.dismiss()
	var gap := DB.balance.s_to_ticks(float(DB.balance.get_value("demon.speech_gap_s")))
	GameAPI.advance(gap)
	assert_eq(demon.current["key"], "B", "po speech_gap_s")


## Z11: kwestie przy zdarzeniach (cause) poza limitem; kazda przyczyna najwyzej co demon.event_cooldown_s.
func test_event_causes() -> void:
	DB.balance.override("demon.gap_kinds", ["dialog", "comment"])
	EventBus.emit(&"scales_changed", {"scales": "bloody", "prev": "even"})
	assert_eq(demon.current["key"], "DEMON_ZONE_BLOODY")
	assert_eq(rec.of("demon_speech")[0]["cause"], "zone")
	assert_eq(rec.of("demon_speech")[0]["kind"], "event")
	EventBus.emit(&"scales_changed", {"scales": "even", "prev": "bloody"})
	assert_eq(demon.queue.size(), 0, "cooldown przyczyny zone")
	demon.dismiss()
	EventBus.emit(&"victim_arrived", {"rare": true, "rare_kind": "innocent"})
	assert_eq(demon.current["key"], "DEMON_RARE_INNOCENT")
	demon.dismiss()
	EventBus.emit(&"victim_arrived", {"rare": false})
	assert_true(demon.current.is_empty(), "zwykla ofiara – cisza")
	EventBus.emit(&"card_applied", {"ok": true, "is_bad": true})
	assert_eq(demon.current["key"], "DEMON_CARD_BAD")
	assert_eq(demon.current_json()["cause"], "fate_card")
	demon.dismiss()
	var limit := DB.balance.s_to_ticks(float(DB.balance.get_value("demon.last_minute_s")))
	Run.sand_ticks = limit + 2
	GameAPI.advance(1)
	assert_true(demon.current.is_empty())
	GameAPI.advance(2)
	assert_eq(demon.current["key"], "DEMON_LAST_MINUTE", "piasek spadl ponizej minuty")
	assert_eq(demon.current_json()["cause"], "last_minute")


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
