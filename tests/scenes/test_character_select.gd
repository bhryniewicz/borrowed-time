# Wybór postaci (Grafik, 21.12.2026 – ilustracja na cały ekran, sztandar, kamienie postaci): klik w kamień wybiera
# postać (bez strzałek na ekranie), klawiatura przechodzi z zawijaniem, zablokowana nie startuje życia (tabliczka
# wyłączona, sztandar „???”), start woła `begin_life {character}`; plansza odblokowania ma tylko CONTINUE.
extends GutTest

const SCENE := preload("res://scenes/screens/character_select/character_select.tscn")
const UNLOCK := preload("res://scenes/screens/character_unlock/character_unlock.tscn")
const EventRecorder := preload("res://tests/fixtures/event_recorder.gd")


func before_each() -> void:
	EventBus.disable_log()
	GameAPI.end_life(&"test")
	GameAPI.allow_locked = false
	Meta.reset()
	Meta.lives_played = 2
	Meta.characters_unlocked = [&"condemned", &"butcher", &"penitent"] as Array[StringName]
	Settings.set_value(&"reduce_motion", true)


func after_each() -> void:
	GameAPI.end_life(&"test")
	Meta.reset()
	Settings.set_value(&"reduce_motion", false)


func _screen(selected: String) -> CharacterSelectScreen:
	var s: CharacterSelectScreen = SCENE.instantiate()
	s.setup({"selected": selected})
	add_child_autofree(s)
	return s


func _id(s: CharacterSelectScreen) -> String:
	return str(s._cur().get("id", ""))


func _key(s: CharacterSelectScreen, k: Key) -> void:
	var e := InputEventKey.new()
	e.keycode = k
	e.pressed = true
	s._input(e)


func _click_stone(s: CharacterSelectScreen, id: String) -> void:
	var t := s.get_node("Stones/Stone_%s" % id) as Control
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	t.gui_input.emit(e)


func test_snapshot_has_class_power_for_every_character() -> void:
	for c: Dictionary in GameAPI.snapshot()["characters"]:
		var cp: Dictionary = c.get("class_power", {})
		assert_false(cp.is_empty(), "moc klasy: %s" % c["id"])
		assert_gt(int(cp.get("max", 0)), 0)


func test_five_stones_no_arrows() -> void:
	var s := _screen("condemned")
	var row := s.get_node("Stones") as CharStoneRow
	assert_eq(row.tiles().size(), 5, "kamień na każdą postać")
	assert_null(s.get_node_or_null("ArrowLeft"), "bez strzałek")
	assert_null(s.get_node_or_null("ArrowRight"), "bez strzałek")


func test_click_stone_selects_character() -> void:
	var s := _screen("condemned")
	_click_stone(s, "penitent")
	assert_eq(_id(s), "penitent")
	assert_eq((s.get_node("Stones") as CharStoneRow).selected(), 2, "zaznaczony kamień")
	await wait_seconds(CharArtStage.FADE_S + 0.1)  # treść podmienia się w połowie przejścia
	assert_eq(s._banner.title_key, "CHAR_PENITENT_NAME", "sztandar z nazwą postaci")
	_click_stone(s, "gambler")
	await wait_seconds(CharArtStage.FADE_S + 0.1)
	assert_eq(s._banner.title_key, "???", "zablokowana – sztandar ???")


func test_keys_change_selection_with_wrap() -> void:
	var s := _screen("condemned")
	_key(s, KEY_RIGHT)
	assert_eq(_id(s), "butcher")
	_key(s, KEY_LEFT)
	_key(s, KEY_LEFT)
	assert_eq(_id(s), "clockmaker", "← z pierwszej – ostatnia")


func test_character_names_start_with_the() -> void:
	TranslationServer.set_locale("en")
	for c: Dictionary in GameAPI.snapshot()["characters"]:
		assert_true(tr(str(c["name_key"])).begins_with("THE "), "nazwa EN od THE: %s" % c["id"])
	assert_eq(tr("CHAR_CLOCKMAKER_NAME"), "THE CLOCKMASTER")


func test_locked_does_not_begin_life() -> void:
	var s := _screen("gambler")
	var b := s.get_node("BeginLife") as Button
	assert_true(b.disabled, "start zablokowanej wyłączony")
	var rec := EventRecorder.new(["character_selected"])
	_key(s, KEY_ENTER)
	s._begin()
	rec.stop()
	assert_false(Run.is_alive, "zablokowana nie startuje życia")
	assert_eq(rec.events.size(), 0)


func test_begin_life_calls_action_with_character() -> void:
	var s := _screen("condemned")
	_click_stone(s, "butcher")
	var b := s.get_node("BeginLife") as Button
	assert_false(b.disabled)
	var rec := EventRecorder.new(["character_selected"])
	b.pressed.emit()
	rec.stop()
	assert_true(Run.is_alive, "start życia")
	assert_eq(Run.character, &"butcher", "begin_life {character: butcher}")
	assert_eq(rec.events.size(), 1)
	assert_eq(str(rec.events[0]["p"].get("source", "")), "begin_life")


func test_unlock_screen_has_only_continue() -> void:
	var u: CharacterUnlockScreen = UNLOCK.instantiate()
	u.setup({"character": "butcher"})
	add_child_autofree(u)
	var buttons := u.find_children("*", "Button", true, false)
	assert_eq(buttons.size(), 1, "tylko jeden przycisk")
	assert_eq(buttons[0].name, &"Continue")
	assert_eq(u._banner.title_key, "CHAR_BUTCHER_NAME")


func test_unlock_paints_then_continue_skips_first() -> void:
	Settings.set_value(&"reduce_motion", false)
	var u: CharacterUnlockScreen = UNLOCK.instantiate()
	u.setup({"character": "gambler"})
	add_child_autofree(u)
	assert_true(u._art.busy(), "malowanie trwa")
	assert_false(u._banner.visible, "sztandar dopiero pod koniec malowania")
	u._continue()  # pierwsze naciśnięcie – tylko dokończ obraz
	assert_false(u._art.busy(), "pominięcie – obraz gotowy")
	assert_true(u._banner.visible, "sztandar po pominięciu")


func test_paint_variants_have_maps_and_tracks() -> void:
	for v in CharPaintStage.VARIANTS:
		var id := StringName("char_paint_map_" + v)
		assert_true(UiAssets.has_file(id), "mapa malowania %s" % v)
		assert_true(FileAccess.file_exists("res://" + str(UiAssets.entry(id).get("track", ""))), "ścieżki %s" % v)
