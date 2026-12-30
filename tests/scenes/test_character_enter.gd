# Wejścia postaci na ekranie wyboru (Grafik, 24.12.2026 – CharArtStage / CharEnter3D): przejście 3D podmienia treść
# i daje się przerwać, w pamięci są tylko taśmy sąsiadów, „Ogranicz ruch” wraca do przenikania, zatwierdzenie idzie
# pod przejściem (stempel / winda).
extends GutTest

const SCENE := preload("res://scenes/screens/character_select/character_select.tscn")
const TAPES_TIMEOUT_S := 20.0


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
	CharEnter3D.style = CharEnter3D.DEFAULT_STYLE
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


## Nazwa klasy na karcie leżącej na wierzchu.
func _title(s: CharacterSelectScreen) -> String:
	return (s._body.get_node(^"About/Title") as Label).text


func test_cut_swaps_content_and_can_be_interrupted() -> void:
	assert_between(CharArtStage.duration(), 0.75, 0.9, "wejście ok. 0,8 s")
	var s := _screen()
	watch_signals(s)
	s.pick(1)
	s.pick(2)  # przerwanie w pierwszej klatce
	assert_signal_emit_count(s, "character_previewed", 2)
	await wait_seconds(CharEnterFx.DURATION + 0.4)
	assert_eq(_title(s), ScreenBanner.title_case(tr("CHAR_PENITENT_NAME")), "treść po wejściu")
	assert_eq(s._info.position.x, float(CharacterSelectScreen.MARGIN), "tabliczka na miejscu")
	assert_eq(s._info.get_child_count(), 1, "stare kartki zniknęły")
	var page := s._info.get_node(^"Page") as Control
	assert_eq(page.position, Vector2.ZERO, "kartka leży równo")
	assert_almost_eq(page.rotation, 0.0, 0.0001)
	assert_eq(s._body, page.get_node(^"Body"), "treść = kartka na wierzchu")
	for l: Label in s._body.find_children("*", "Label", true, false):
		assert_eq(l.modulate.a, 1.0, "liczba dobita: %s" % l.text)
		assert_eq(l.scale, Vector2.ONE)
	assert_false(s._art.busy())


func test_direction_follows_choice() -> void:
	var s := _screen()
	s.pick(2)
	assert_lt(s._art._wind, 0.0, "następna – podmuch w lewo")
	s.pick(1)
	assert_gt(s._art._wind, 0.0, "poprzednia – w prawo")
	var e := InputEventKey.new()
	e.keycode = KEY_LEFT
	e.pressed = true
	s._input(e)
	s._input(e)  # z pierwszej na ostatnią: kierunek klawisza, nie położenie kamieni
	assert_eq(str(s._cur()["id"]), "penitent")
	assert_gt(s._art._wind, 0.0)


func test_rapid_picks_do_not_queue() -> void:
	var s := _screen()
	for i in 12:
		s.pick([1, 2, 0][i % 3])
		await wait_seconds(0.05)
	assert_eq(str(s._cur()["id"]), "condemned")
	await wait_seconds(CharEnterFx.DURATION + 0.4)
	assert_eq(_title(s), ScreenBanner.title_case(tr("CHAR_CONDEMNED_NAME")))
	assert_eq(s._info.get_child_count(), 1, "bez zaległych kartek")
	assert_false(s._art.busy())


func test_3d_tapes_exist_and_match_duration() -> void:
	for c: Dictionary in GameAPI.snapshot()["characters"]:
		var id := CharEnter3D.PREFIX + str(c["id"])
		for part: String in ["", "_mask", "_path"]:
			assert_true(UiAssets.has_file(StringName(id + part)), id + part)
		var e := UiAssets.entry(StringName(id))
		assert_between(float(e["frames"]) / CharEnter3D.FPS, CharEnterFx.DURATION - 0.01, 1.11, id + " – długość z manifestu")
		assert_between(float(e["hit_frame"]), 1.0, float(e["frames"]) - 1.0, id)


func test_both_styles_have_tapes_and_share_paths() -> void:
	assert_eq(CharEnter3D.style, CharEnter3D.DEFAULT_STYLE)
	CharEnter3D.style = "b"
	for c: Dictionary in GameAPI.snapshot()["characters"]:
		var id := str(c["id"])
		for part: StringName in [&"sheet", &"mask"]:
			var key := CharEnter3D.part_id(id, part)
			var soft := StringName(CharEnter3D.PREFIX + id + "_b" + String(CharEnter3D.PARTS[part]))
			assert_eq(key == soft, UiAssets.has_file(soft), "wersja B, gdy jest; inaczej jedyna taśma: %s" % key)
			assert_true(UiAssets.has_file(key), String(key))
		assert_eq(CharEnter3D.part_id(id, &"path"), StringName(CharEnter3D.PREFIX + id + "_path"))


func test_3d_enter_plays_under_card_and_hits_once() -> void:
	var s := _screen()
	await wait_seconds(0.6)
	watch_signals(s._art._fx)
	s.pick(1)
	await wait_seconds(CharEnterFx.DURATION + 0.4)
	assert_signal_emit_count(s._art._fx, "missed", 0, "taśma sąsiada czekała gotowa")
	assert_signal_emit_count(s._art._fx, "hit", 1)
	assert_signal_emit_count(s._art._fx, "finished", 1)
	assert_false(s._art._fx.visible)
	assert_lt(s._art.get_index(), s._info.get_index(), "karta nad przejściem")
	assert_lt(s._art.get_index(), s._stones.get_index(), "kamienie nad przejściem")


## Taśmy wczytują się w tle, a na obciążonej maszynie trwa to dłużej – czekamy na stan, nie na sekundy.
func _held_tapes(s: CharacterSelectScreen, want: Array) -> Array:
	var held := func() -> Array:
		var keys := s._art._fx._tapes.keys()
		keys.sort()
		return keys
	await wait_until(func() -> bool: return held.call() == want, TAPES_TIMEOUT_S)
	return held.call()


func test_only_neighbour_tapes_stay_in_memory() -> void:
	Meta.characters_unlocked = [&"condemned", &"butcher", &"penitent", &"gambler", &"clockmaker"] as Array[StringName]
	var s := _screen()
	assert_eq(await _held_tapes(s, ["butcher", "clockmaker"]), ["butcher", "clockmaker"])
	s.pick(1)
	assert_eq(await _held_tapes(s, ["condemned", "penitent"]), ["condemned", "penitent"])


func test_missing_tape_falls_back_to_fade() -> void:
	var s := _screen()
	await wait_seconds(0.6)
	s._art._fx.play("nobody", s._art.texture, s._art.texture, Vector4.ONE, Vector4.ONE)
	await wait_seconds(CharEnter3D.WAIT_S + CharArtStage.FADE_S + 0.2)
	assert_false(s._art.busy())
	assert_eq(s._art._p, 1.0)


func test_reduced_motion_uses_plain_fade() -> void:
	CharEnterFx.alive = true
	Settings.set_value(&"reduce_motion", true)
	assert_false(CharEnterFx.cuts())
	assert_false(CharEnterFx.is_alive())
	assert_eq(CharArtStage.duration(), CharArtStage.FADE_S)


func test_reduced_motion_shows_one_still_readout_for_penitent() -> void:
	Settings.set_value(&"reduce_motion", true)
	var s := _screen()
	s.pick(1)
	assert_null(s._art._still, "inne postacie bez odczytu")
	s.pick(2)
	assert_true(s._art._still.visible)
	var at := s._art._still.position
	await wait_seconds(0.3)
	assert_eq(s._art._still.position, at, "stoi w miejscu")
	await wait_seconds(CharEnterFx.DURATION)
	assert_false(s._art._still.visible, "znika po czasie przejścia")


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
