# Wejścia postaci na ekranie wyboru (Grafik, 21.12.2026 – CharEnterFx): warianty a / b / c podmieniają treść i dają
# się przerwać, „Ogranicz ruch” wraca do przenikania, zasłona po „play life” opóźnia begin_life i da się pominąć.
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
	CharEnterFx.variant = &"fog"
	CharEnterFx.alive = false
	CharEnterFx.confirm_fx = false
	GameAPI.end_life(&"test")
	TutorialSystem.drop_active(&"test")  # okno samouczka z rozpoczętego życia blokowałoby kolejne testy
	GameAPI.pending_unlocks.clear()  # rozliczenie życia mogło otworzyć planszę odblokowania – blokuje begin_life
	GameAPI.between_screen = &""
	Meta.reset()
	Settings.set_value(&"reduce_motion", false)


func _screen() -> CharacterSelectScreen:
	var s: CharacterSelectScreen = SCENE.instantiate()
	s.setup({"selected": "condemned"})
	add_child_autofree(s)
	return s


func test_defaults_keep_fog() -> void:
	assert_eq(CharEnterFx.active(), &"fog")
	assert_false(CharEnterFx.is_alive())
	assert_false(CharEnterFx.confirm_fx)


func test_masks_exist_for_every_character() -> void:
	assert_true(UiAssets.has_file(CharEnterFx.BRUSH_ID))
	for c: Dictionary in GameAPI.snapshot()["characters"]:
		var id := str(c["id"])
		assert_true(UiAssets.has_file(StringName(CharEnterFx.MOTIF_PREFIX + id)), "motyw %s" % id)
		assert_true(CharEnterFx.COL.has(StringName(id)), "kolor %s" % id)


func test_variants_swap_content_and_can_be_interrupted() -> void:
	for v: StringName in [&"a", &"b", &"c"]:
		CharEnterFx.variant = v
		assert_lt(CharArtStage.duration(), 0.61, "wejście %s najwyżej 0,6 s" % v)
		var s := _screen()
		watch_signals(s)
		s.pick(1)
		s.pick(2)  # przerwanie w pierwszej klatce
		assert_signal_emit_count(s, "character_previewed", 2)
		await wait_seconds(1.0)
		assert_eq(s._banner.title_key, "CHAR_PENITENT_NAME", "treść po wejściu %s" % v)
		assert_eq(s._info.position.x, float(CharacterSelectScreen.MARGIN), "tabliczka na miejscu %s" % v)
		assert_eq(s._banner.position.x, 0.0, "sztandar na miejscu %s" % v)
		assert_false(s._art.busy())


func test_reduced_motion_uses_plain_fade() -> void:
	CharEnterFx.variant = &"c"
	CharEnterFx.alive = true
	Settings.set_value(&"reduce_motion", true)
	assert_eq(CharEnterFx.active(), &"fog")
	assert_false(CharEnterFx.is_alive())
	assert_eq(CharArtStage.duration(), CharArtStage.FADE_S)


func test_confirm_curtain_delays_begin_and_can_be_skipped() -> void:
	CharEnterFx.confirm_fx = true
	var s := _screen()
	watch_signals(s)
	s._begin()
	s._begin()  # drugie naciśnięcie nie dokłada zasłony
	assert_signal_emit_count(s, "confirm_fx_started", 1)
	assert_false(Run.is_alive, "życie dopiero po zasłonie")
	s._curtain.skip()
	assert_true(Run.is_alive, "pominięcie – start od razu")


func test_confirm_curtain_finishes_by_itself() -> void:
	CharEnterFx.confirm_fx = true
	var s := _screen()
	s._begin()
	await wait_seconds(CharEnterCurtain.DUR_S + 0.3)
	assert_true(Run.is_alive)
