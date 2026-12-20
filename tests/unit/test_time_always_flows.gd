extends GutTest
## D237 (14.11.2026): czas leci zawsze – ekrany decyzji (build, counter, drafting, offer, upgrade_tree, envelope)
## nie pauzuja piasku. Pauza zostaje tylko dla menu, tutorial_modal, shackles, demon_scene, game_end, debug.


func before_each() -> void:
	EventBus.disable_log()
	GameAPI.max_ticks = 0
	Meta.reset()
	GameAPI.start_life({"seed": 21})
	Run.tutorial.skip_all()
	Run.demon.clear()
	Run.blood = 5000
	Run.souls = 5000


func after_each() -> void:
	GameAPI.end_life(&"test")
	DB.reload()
	Meta.reset()


func _assert_flows(label: String) -> void:
	assert_false(Hourglass.is_paused(), "%s: brak pauzy" % label)
	var s := Run.sand_ticks
	var t := Run.life_time_ticks
	GameAPI.advance(40)
	assert_eq(Run.sand_ticks, s - 40, "%s: piasek leci" % label)
	assert_eq(Run.life_time_ticks, t + 40, "%s: czas zycia leci" % label)


func _open_and_check(id: String, screen: StringName) -> void:
	var r := GameAPI.decide({"id": id, "params": {}})
	assert_true(bool(r["ok"]), id)
	assert_eq(Run.screen(), screen)
	_assert_flows(id)
	assert_true(bool(GameAPI.decide({"id": "close_screen", "params": {}})["ok"]))
	assert_false(Hourglass.is_paused())


func test_build_does_not_pause() -> void:
	_open_and_check("open_build", &"build")


func test_counter_does_not_pause() -> void:
	_open_and_check("open_counter", &"counter")


func test_drafting_does_not_pause() -> void:
	_open_and_check("open_drafting", &"drafting")


func test_upgrade_tree_does_not_pause() -> void:
	_open_and_check("open_upgrade_tree", &"upgrade_tree")


func test_offer_does_not_pause() -> void:
	Run.schematics.make_offer()
	assert_true(Run.schematics.has_offer())
	_open_and_check("open_offer", &"offer")


func test_envelope_session_does_not_pause() -> void:
	var r := GameAPI.decide({"id": "buy_envelope", "params": {"envelope": "grey"}})
	assert_true(bool(r["ok"]), "buy_envelope")
	assert_true(Run.envelopes.busy(), "sesja otwarta")
	_assert_flows("envelope")


func test_menu_still_pauses() -> void:
	assert_true(bool(GameAPI.decide({"id": "open_menu", "params": {}})["ok"]))
	assert_true(Hourglass.is_paused_by(&"menu"))
	var s := Run.sand_ticks
	GameAPI.advance(40)
	assert_eq(Run.sand_ticks, s, "menu: piasek stoi")


func test_pause_reasons_only_overlays_menu_tutorial_debug() -> void:
	# reels_bonus / reels_survivor: tryb bonus i wybor losu Ocalonego z automatu (zyczenie autora 16–17.12.2026;
	# logika ReelPause, nie w zapisie zycia); *_anim: pauzy animacji UI automatu (nie w zapisie zycia)
	var expected: Array[StringName] = [&"shackles", &"demon_scene", &"game_end", &"menu", &"tutorial_modal", &"debug",
		&"reels_bonus", &"reels_survivor", &"reels_bonus_anim", &"reels_survivor_anim"]
	assert_eq(Hourglass.PAUSE_REASONS, expected)


func test_old_save_screen_pause_dropped() -> void:
	# Zapis zycia sprzed D237 moze miec pauze ekranu – nikt jej nie zdejmie, wiec wczytanie ja usuwa.
	Hourglass._pauses[&"build"] = 1
	Hourglass._pauses[&"debug"] = 1
	Hourglass.drop_unknown_pauses()
	assert_false(Hourglass.is_paused_by(&"build"))
	assert_true(Hourglass.is_paused_by(&"debug"))
	Hourglass.pop_pause(&"debug")
	assert_false(Hourglass.is_paused())
