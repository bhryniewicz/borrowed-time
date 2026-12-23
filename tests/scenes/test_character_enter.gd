# Wejścia postaci na ekranie wyboru (Grafik, 21.12.2026 – CharEnterFx): cięcie w motywie postaci podmienia treść
# i daje się przerwać, „Ogranicz ruch” wraca do przenikania, zasłona opóźnia choose_character i da się pominąć.
extends GutTest

const SCENE := preload("res://scenes/screens/character_select/character_select.tscn")


func before_each() -> void:
	EventBus.disable_log()
	GameAPI.end_life(&"test")
	GameAPI.allow_locked = false
	Meta.reset()
	Meta.lives_played = 2
	Meta.characters_unlocked = [&"condemned", &"butcher", &"penitent"] as Array[StringName]
	Settings.set_value(&"reduce_motion", false)


func after_each() -> void:
	CharEnterFx.alive = true
	CharEnterFx.confirm_fx = true
	GameAPI.end_life(&"test")
	GameAPI.pending_unlocks.clear()  # rozliczenie życia mogło otworzyć planszę odblokowania – blokuje begin_life
	GameAPI.between_screen = &""
	Meta.reset()
	Settings.set_value(&"reduce_motion", false)


func _screen() -> CharacterSelectScreen:
	var s: CharacterSelectScreen = SCENE.instantiate()
	s.setup({"selected": "condemned"})
	add_child_autofree(s)
	return s


func test_defaults_cut_alive_and_curtain() -> void:
	assert_true(CharEnterFx.cuts())
	assert_true(CharEnterFx.is_alive())
	assert_true(CharEnterFx.confirm_fx)


func test_masks_exist_for_every_character() -> void:
	for c: Dictionary in GameAPI.snapshot()["characters"]:
		var id := str(c["id"])
		assert_true(UiAssets.has_file(StringName(CharEnterFx.MOTIF_PREFIX + id)), "motyw %s" % id)
		assert_true(CharEnterFx.COL.has(StringName(id)), "kolor %s" % id)


func test_cut_swaps_content_and_can_be_interrupted() -> void:
	assert_between(CharArtStage.duration(), 0.9, 1.1, "wejście ok. 1 s")
	var hold := (CharEnterFx.OPEN_AT - CharEnterFx.COVER_END) * CharEnterFx.DURATION
	assert_between(hold, 0.25, 0.35, "motyw stoi cały przez chwilę")
	var s := _screen()
	watch_signals(s)
	s.pick(1)
	s.pick(2)  # przerwanie w pierwszej klatce
	assert_signal_emit_count(s, "character_previewed", 2)
	await wait_seconds(CharEnterFx.DURATION + 0.2)
	assert_eq(s._banner.title_key, "CHAR_PENITENT_NAME", "treść po wejściu")
	assert_eq(s._info.position.x, float(CharacterSelectScreen.MARGIN), "tabliczka na miejscu")
	assert_eq(s._info.get_child_count(), 1, "stare kartki zniknęły")
	var page := s._info.get_node(^"Page") as Control
	assert_eq(page.position, Vector2.ZERO, "kartka leży równo")
	assert_almost_eq(page.rotation, 0.0, 0.0001)
	assert_eq(s._body, page.get_node(^"Body"), "treść = kartka na wierzchu")
	for l: Label in s._body.find_children("*", "Label", true, false):
		assert_eq(l.modulate.a, 1.0, "liczba dobita: %s" % l.text)
		assert_eq(l.scale, Vector2.ONE)
	assert_almost_eq((page.get_node(^"Stamp") as Control).modulate.a, CharInfoBody.STAMP_A, 0.001, "pieczątka")
	assert_eq(s._banner.position.x, 0.0, "sztandar na miejscu")
	assert_false(s._banner.busy())
	assert_false(s._art.busy())


func test_direction_follows_choice() -> void:
	var s := _screen()
	s.pick(2)
	assert_eq(s._art._mat.get_shader_parameter(&"dir"), 1.0, "następna – z prawej")
	s.pick(1)
	assert_eq(s._art._mat.get_shader_parameter(&"dir"), -1.0, "poprzednia – z lewej")
	var e := InputEventKey.new()
	e.keycode = KEY_LEFT
	e.pressed = true
	s._input(e)
	s._input(e)  # z pierwszej na ostatnią: kierunek klawisza, nie położenie kamieni
	assert_eq(str(s._cur()["id"]), "penitent")
	assert_eq(s._art._mat.get_shader_parameter(&"dir"), -1.0)


func test_rapid_picks_do_not_queue() -> void:
	var s := _screen()
	for i in 12:
		s.pick([1, 2, 0][i % 3])
		await wait_seconds(0.05)
	assert_eq(str(s._cur()["id"]), "condemned")
	await wait_seconds(CharEnterFx.DURATION + 0.1)
	assert_eq(s._banner.title_key, "CHAR_CONDEMNED_NAME")
	assert_eq(s._info.get_child_count(), 1, "bez zaległych kartek")
	assert_false(s._art.busy())


func test_reduced_motion_uses_plain_fade() -> void:
	CharEnterFx.alive = true
	Settings.set_value(&"reduce_motion", true)
	assert_false(CharEnterFx.cuts())
	assert_false(CharEnterFx.is_alive())
	assert_eq(CharArtStage.duration(), CharArtStage.FADE_S)


func test_confirm_curtain_delays_begin_and_can_be_skipped() -> void:
	CharEnterFx.confirm_fx = true
	var s := _screen()
	watch_signals(s)
	s._begin()
	s._begin()  # drugie naciśnięcie nie dokłada zasłony
	assert_signal_emit_count(s, "confirm_fx_started", 1)
	assert_ne(GameAPI.between_screen, GameAPI.SCREEN_LEVEL_SELECT, "teczki dopiero po zasłonie")
	s._curtain.skip()
	assert_eq(GameAPI.between_screen, GameAPI.SCREEN_LEVEL_SELECT, "pominięcie – od razu")


func test_confirm_curtain_finishes_by_itself() -> void:
	CharEnterFx.confirm_fx = true
	var s := _screen()
	s._begin()
	await wait_seconds(CharEnterCurtain.DUR_S + 0.3)
	assert_eq(GameAPI.between_screen, GameAPI.SCREEN_LEVEL_SELECT)


func test_failed_begin_removes_curtain() -> void:
	CharEnterFx.confirm_fx = true
	var s := _screen()
	s.pick(1)
	s._begin()
	Meta.characters_unlocked.erase(&"butcher")  # w trakcie zasłony start przestaje być legalny
	s._curtain.skip()
	assert_ne(GameAPI.between_screen, GameAPI.SCREEN_LEVEL_SELECT)
	assert_null(s._curtain, "zasłona nie zostaje nad ekranem")
	s.pick(0)
	assert_eq(str(s._cur().get("id", "")), "condemned", "wybór znowu działa")
