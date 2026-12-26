extends GutTest
# Oferta „postaw premie” (24.12.2026): losowe wydarzenie po rozliczeniu, cala premia, Udzialy w kursie dopiero po
# decyzji, wyjscie bez decyzji = odmowa (dokladnie raz), odblokowania po ostatecznej kwocie.

const TMP := preload("res://tests/tmp_paths.gd")
const EventRecorder := preload("res://tests/fixtures/event_recorder.gd")
const Flow := preload("res://tests/fixtures/flow.gd")
const FOUND := 10
## Prog miedzy premia a podwojona premia (premia testu = FOUND).
const TRACK := {"levels": [{"at": 15, "unlocks": [{"kind": "person", "id": "butcher"}]}]}

var _path: String


func before_each() -> void:
	EventBus.disable_log()
	GameAPI.end_life(&"test")
	GameAPI.max_ticks = 0
	Flow.reset_between()
	Meta.reset()
	DB.share_track = TRACK.duplicate(true)
	_path = Save.path


func after_each() -> void:
	Save.enabled = false
	Save.delete_save()
	Save.path = _path
	GameAPI.end_life(&"test")
	GameAPI.main_menu_open = false
	Flow.reset_between()
	DB.reset_overrides()
	DB.reload()
	Meta.reset()


## Zlecenie z premia dokladnie FOUND; offer / win – szanse 0 albo 1.
func _settle(offer: float, win := 0.0) -> Dictionary:
	DB.balance.override("share_gamble.offer_chance_lost", offer)
	DB.balance.override("share_gamble.win_chance", win)
	DB.balance.override("life.first_bonuses", [])
	GameAPI.start_life({"seed": 4})
	Run.life.scars_found = FOUND
	return GameAPI.end_life(&"test")


func _gamble(accept: bool) -> Dictionary:
	return GameAPI.decide({"id": "gamble_shares", "params": {"accept": accept}})


func _listed() -> Array:
	return GameAPI.available_actions().filter(func(a: Dictionary) -> bool: return a["id"] == &"gamble_shares")


func test_no_offer_pays_at_once() -> void:
	var s := _settle(0.0)
	assert_eq(s["gamble"], {})
	assert_eq([Meta.scars, Meta.shares_pending, s["scars_gained"]], [FOUND, 0, FOUND])
	assert_eq(_listed().size(), 0)
	assert_eq(_gamble(true)["reason"], "not_available")
	assert_eq(Meta.scars, FOUND)


func test_offer_holds_shares() -> void:
	var rec := EventRecorder.new(["share_gamble_offered", "scars_changed", "life_settled"])
	var s := _settle(1.0)
	rec.stop()
	assert_eq(s["gamble"], {"state": "open", "stake": FOUND, "win": FOUND * 2, "chance": 0.0, "gained": 0,
		"side": ""})
	assert_eq([Meta.scars, Meta.shares_pending], [0, FOUND], "premia jeszcze poza kursem")
	assert_eq(rec.events.map(func(e: Dictionary) -> StringName: return e["e"]), [&"share_gamble_offered", &"life_settled"])
	assert_eq(_listed().size(), 2)
	assert_eq(_listed()[0]["preview"], {"stake": FOUND, "win": FOUND * 2, "chance": 0.0})
	assert_eq(GameAPI.snapshot()["summary"]["gamble"]["state"], "open")


func test_decline() -> void:
	_settle(1.0, 1.0)
	var rec := EventRecorder.new(["share_gamble_resolved", "coin_tossed"])
	assert_true(bool(_gamble(false)["ok"]))
	rec.stop()
	assert_eq(Meta.scars, FOUND)
	assert_eq(rec.of("share_gamble_resolved"), [{"accepted": false, "state": "declined", "side": "", "stake": FOUND,
		"gained": FOUND, "source": "decision"}] as Array[Dictionary])
	assert_eq(rec.of("coin_tossed").size(), 0, "odmowa = bez rzutu")
	assert_false(bool(_gamble(true)["ok"]), "druga decyzja odrzucona")
	assert_eq(Meta.scars, FOUND)


func test_win_doubles_and_unlocks_by_final_amount() -> void:
	_settle(1.0, 1.0)
	assert_false(CharacterSystem.is_unlocked(&"butcher"))
	var r: Dictionary = _gamble(true)["result"]
	assert_eq([r["state"], r["gained"], Meta.scars], ["won", FOUND * 2, FOUND * 2])
	assert_eq(r["share_unlocks"].map(func(u: Dictionary) -> String: return u["id"]), ["butcher"])
	assert_eq(r["unlocks"], ["butcher"])
	assert_true(CharacterSystem.is_unlocked(&"butcher"))
	var s: Dictionary = GameAPI.snapshot()["summary"]
	assert_eq([s["gamble"]["state"], s["scars_total"], s["scars_gained"], s["scars_after"]],
		["won", FOUND, FOUND * 2, FOUND * 2])
	assert_eq(s["share_unlocks"].size(), 1)


func test_loss_gives_nothing() -> void:
	_settle(1.0, 0.0)
	var r: Dictionary = _gamble(true)["result"]
	assert_eq([r["state"], r["gained"], Meta.scars, Meta.shares_pending], ["lost", 0, 0, 0])
	GameAPI.decide({"id": "open_share_track"})
	assert_eq(Meta.scars, 0, "przegrana premia nie wraca")


func test_coin_side_matches_result() -> void:
	for win: float in [1.0, 0.0]:
		Meta.reset()
		_settle(1.0, win)
		var rec := EventRecorder.new(["coin_tossed", "share_gamble_resolved"])
		var r: Dictionary = _gamble(true)["result"]
		rec.stop()
		var side := "demon" if win > 0.0 else "controller"
		assert_eq([r["side"], GameAPI.snapshot()["summary"]["gamble"]["side"]], [side, side])
		assert_eq(rec.events.map(func(e: Dictionary) -> StringName: return e["e"]),
			[&"coin_tossed", &"share_gamble_resolved"])
		assert_eq(rec.of("coin_tossed"),
			[{"place": "bonus", "side": side, "won": win > 0.0, "chance": win}] as Array[Dictionary])
		assert_eq(rec.of("share_gamble_resolved")[0]["side"], side)


func test_leaving_report_is_decline_once() -> void:
	for id: String in ["open_share_track", "next_life", "main_menu", "begin_life"]:
		GameAPI.main_menu_open = false
		Flow.reset_between()
		Meta.scars = 0
		_settle(1.0, 1.0)
		assert_true(bool(GameAPI.decide({"id": id})["ok"]), id)
		assert_eq([Meta.scars, Meta.shares_pending], [FOUND, 0], id)


func test_quit_during_offer_is_decline_after_reload() -> void:
	Save.path = TMP.path("test_gamble.json")
	Save.enabled = true
	_settle(1.0, 1.0)
	for i in 2:  # drugie wczytanie niczego nie dolicza
		Meta.reset()
		Flow.reset_between()
		assert_true(Save.load_meta())
		assert_eq([Meta.scars, Meta.shares_pending], [FOUND, 0], "wczytanie %d" % i)
		assert_eq(_listed().size(), 0)


func test_result_is_saved_at_once() -> void:
	Save.path = TMP.path("test_gamble.json")
	Save.enabled = true
	_settle(1.0, 0.0)
	_gamble(true)
	Meta.scars = 999
	assert_true(Save.load_meta())
	assert_eq([Meta.scars, Meta.shares_pending], [0, 0], "wyjscie w trakcie animacji nie cofa przegranej")


func test_same_seed_same_result() -> void:
	var got: Array = []
	for i in 2:
		Meta.reset()
		_settle(1.0, 0.5)
		got.append(_gamble(true)["result"]["state"])
	assert_eq(got[0], got[1])


func test_bot_declines_or_gambles() -> void:
	for on: bool in [false, true]:
		Meta.reset()
		_settle(1.0, 1.0)
		var bot := BotBase.new(1)
		bot.gamble = on
		bot.between_step()
		assert_eq(Meta.scars, FOUND * 2 if on else FOUND)
