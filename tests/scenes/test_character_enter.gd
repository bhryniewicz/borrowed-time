# Wejścia postaci na ekranie wyboru (Grafik, 21.12.2026 – CharEnterFx): cięcie w motywie postaci podmienia treść
# i daje się przerwać, „Ogranicz ruch” wraca do przenikania, zatwierdzenie idzie pod przejściem (stempel / winda).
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


func test_defaults_cut_alive_and_confirm() -> void:
	assert_true(CharEnterFx.cuts())
	assert_true(CharEnterFx.is_alive())
	assert_true(CharEnterFx.confirm_fx)


func test_masks_exist_for_every_character() -> void:
	for c: Dictionary in GameAPI.snapshot()["characters"]:
		var id := str(c["id"])
		assert_true(UiAssets.has_file(StringName(CharEnterFx.MOTIF_PREFIX + id)), "motyw %s" % id)
		assert_true(CharEnterFx.COL.has(StringName(id)), "kolor %s" % id)


func test_cut_swaps_content_and_can_be_interrupted() -> void:
	assert_between(CharArtStage.duration(), 0.75, 0.9, "wejście ok. 0,8 s")
	var hold := (CharEnterFx.OPEN_AT - CharEnterFx.COVER_END) * CharEnterFx.DURATION
	assert_between(hold, 0.2, 0.3, "motyw stoi cały przez chwilę")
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


## Bez ekranu (headless) przejście od razu woła podmianę – decyzja pada raz, pod przejściem.
func test_confirm_starts_life_once() -> void:
	var s := _screen()
	watch_signals(s)
	s._begin()
	assert_signal_emit_count(s, "confirm_fx_started", 1)
	assert_true(Run.is_alive)


func test_failed_begin_leaves_screen_usable() -> void:
	var s := _screen()
	s.pick(1)
	Meta.characters_unlocked.erase(&"butcher")  # w trakcie przejścia start przestaje być legalny
	s._on_covered("butcher")
	assert_false(Run.is_alive)
	assert_false(s._passage.active(), "nowe przejście czeka")
	s.pick(0)
	assert_eq(str(s._cur().get("id", "")), "condemned", "wybór znowu działa")


func test_passage_lift_only_when_going_deeper() -> void:
	var was := LevelEnterFlow.last_started
	LevelEnterFlow.last_started = {}
	assert_eq(LevelEnterFlow.passage_kind(), SceneTransition3D.STAMP, "pierwszy start w sesji")
	LevelEnterFlow.last_started = {"circle": 1, "level": 1}
	assert_eq(LevelEnterFlow.passage_kind(), SceneTransition3D.STAMP, "ten sam poziom")
	assert_true(LevelEnterFlow._deeper({"circle": 1, "level": 2}, {"circle": 1, "level": 1}))
	assert_true(LevelEnterFlow._deeper({"circle": 2, "level": 1}, {"circle": 1, "level": 3}))
	assert_false(LevelEnterFlow._deeper({"circle": 1, "level": 3}, {"circle": 2, "level": 1}))
	LevelEnterFlow.last_started = {"circle": 0, "level": 1}
	assert_eq(LevelEnterFlow.passage_kind(), SceneTransition3D.LIFT, "głębiej – winda")
	LevelEnterFlow.last_started = was
