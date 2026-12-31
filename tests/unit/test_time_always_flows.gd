extends GutTest
## D237 (14.11.2026): czas leci zawsze – ekrany decyzji (build, counter) nie pauzuja piasku.
## Pauza zostaje tylko dla menu, shackles, demon_scene, game_end, debug.


func before_each() -> void:
	EventBus.disable_log()
	GameAPI.max_ticks = 0
	Meta.reset()
	DB.balance.override("phase.clock.runs_in_prep", true)  # zegar leci przed fala (stojacy zegar: test_play_wait)
	GameAPI.start_life({"seed": 21})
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


func test_menu_still_pauses() -> void:
	assert_true(bool(GameAPI.decide({"id": "open_menu", "params": {}})["ok"]))
	assert_true(Hourglass.is_paused_by(&"menu"))
	var s := Run.sand_ticks
	GameAPI.advance(40)
	assert_eq(Run.sand_ticks, s, "menu: piasek stoi")


func test_pause_reasons_only_overlays_menu_debug() -> void:
	# decyzja autora 23.12.2026: automat nie pauzuje (krecenie, pokaz, bonus, wizyta kontrolera kosztuja czas);
	# reels_survivor_anim = otwarte druki losu Ocalonego (decyzja), shackles = takze oferta kontrolera;
	# jackpot = wybor perka po jackpocie (po pokazie nagrody);
	# encounter = ekran spotkania na trasie (decyzja, jak side_deal); oprozniona sala (cleared) stoi na wave_ready
	var expected: Array[StringName] = [&"shackles", &"menu", &"debug", &"reels_survivor_anim",
		&"floor_sign", &"phase_offer", &"phase_reward", &"transition", &"side_deal", &"tutorial", &"boss_card",
		&"clock_start", &"wave_ready", &"phase_choice", &"boss_hold", &"encounter", &"jackpot"]
	expected.sort()
	var got := Hourglass.PAUSE_REASONS.duplicate()
	got.sort()
	assert_eq(got, expected)


func test_animation_markers_never_pause() -> void:
	for r in Hourglass.FLOWING_ANIMS:
		assert_false(Hourglass.PAUSE_REASONS.has(r), String(r))
		Hourglass.push_pause(r)
		assert_true(Hourglass.anim_running(r))
		_assert_flows(String(r))
		Hourglass.pop_pause(r)
		assert_false(Hourglass.anim_running(r))


func test_old_save_screen_pause_dropped() -> void:
	# Zapis zycia sprzed D237 moze miec pauze ekranu – nikt jej nie zdejmie, wiec wczytanie ja usuwa.
	Hourglass._pauses[&"build"] = 1
	Hourglass._pauses[&"debug"] = 1
	Hourglass.drop_unknown_pauses()
	assert_false(Hourglass.is_paused_by(&"build"))
	assert_true(Hourglass.is_paused_by(&"debug"))
	Hourglass.pop_pause(&"debug")
	assert_false(Hourglass.is_paused())
