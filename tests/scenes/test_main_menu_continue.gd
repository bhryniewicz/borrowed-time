extends GutTest
# Z16 (D211): ekran startowy – tabliczka CONTINUE tylko przy zapisie życia i z prawdziwym stanem zapisu
# (`LIFE n · postać · m:ss`, bez słowa „sand”); bez zapisu pierwsza i wyróżniona jest NEW LIFE.
# Kolejność tabliczek (runda 2, decyzja autora 14.11): CONTINUE, NEW LIFE, SCAR TREE, SETTINGS, QUIT – bez CREDITS
# i stopki PEGI / buildu.

const TMP := preload("res://tests/tmp_paths.gd")
const MENU := preload("res://scenes/screens/menu/main_menu.tscn")

var _old: Dictionary = {}


func before_each() -> void:
	EventBus.disable_log()
	GameAPI.max_ticks = 0
	Meta.reset()
	Settings.reset()
	_old = {"enabled": Save.enabled, "path": Save.path, "run_path": Save.run_path}
	Save.enabled = true
	Save.path = TMP.path("test_save_menu_z16.json")
	Save.run_path = TMP.path("test_run_menu_z16.json")
	Save.clear_run(&"test")


func after_each() -> void:
	GameAPI.menu_open = false
	GameAPI.main_menu_open = false
	if Run.is_alive:
		GameAPI.end_life(&"test")
	Save.enabled = true
	Save.clear_run(&"test")
	Save.delete_save()
	Save.enabled = bool(_old["enabled"])
	Save.path = str(_old["path"])
	Save.run_path = str(_old["run_path"])
	DB.reset_overrides()
	Meta.reset()
	Settings.reset()


func _menu() -> MainMenuScreen:
	var m := MENU.instantiate() as MainMenuScreen
	add_child_autofree(m)
	await get_tree().process_frame
	await get_tree().process_frame
	return m


func _names(m: MainMenuScreen) -> Array[String]:
	var out: Array[String] = []
	for c in m.get_node(^"Buttons").get_children():
		if not c.is_queued_for_deletion():
			out.append(String(c.name))
	return out


func test_continue_hidden_without_save() -> void:
	GameAPI.enter_main_menu()
	assert_false(Save.has_run(), "brak zapisu")
	var m: MainMenuScreen = await _menu()
	assert_eq(_names(m), ["NewLife", "ScarTree", "Settings", "Quit"] as Array[String], "bez zapisu – bez CONTINUE")
	var nl := m.get_node(^"Buttons/NewLife") as PlaqueButton
	assert_true(nl.primary, "NEW LIFE wyróżniona, gdy nie ma zapisu")
	assert_eq(nl.text, tr("UI_MENU_NEW_LIFE"))


func test_continue_shows_saved_life() -> void:
	GameAPI.start_life({"seed": 4})
	GameAPI.advance(DB.balance.s_to_ticks(5.0))
	GameAPI.decide({"id": "open_menu"})
	var mm := GameAPI.decide({"id": "main_menu"})
	assert_true(bool(mm.get("ok", false)), str(mm))
	assert_true(Save.has_run(), "jest zapis")
	var info := Save.run_info()
	var m: MainMenuScreen = await _menu()
	assert_eq(_names(m), ["Continue", "NewLife", "ScarTree", "Settings", "Quit"] as Array[String])
	var c := m.get_node(^"Buttons/Continue") as PlaqueButton
	assert_true(c.visible and c.primary, "CONTINUE widoczne i wyróżnione")
	assert_false((m.get_node(^"Buttons/NewLife") as PlaqueButton).primary, "NEW LIFE zwykła przy zapisie")
	var expected := tr("UI_LIFE_FMT").format({"n": int(info["life"])})
	assert_string_contains(c.sub, expected)
	assert_string_contains(c.sub, MenuBits.mmss(float(info["sand_s"])))
	var cd := CharacterSystem.def_of(StringName(str(info["character"])))
	if cd != null:
		assert_string_contains(c.sub, tr(cd.name_key))
	assert_false(c.sub.to_lower().contains("sand"), "bez słowa „sand”")
	assert_eq(c.sub, MainMenuScreen.save_line(info), "linia z nagłówka zapisu")


## Runda 2: SCAR TREE z menu otwiera Drzewo, `< MENU` (`close_scar_tree`) wraca do menu głównego.
func test_scar_tree_from_menu_and_back() -> void:
	GameAPI.enter_main_menu()
	var m: MainMenuScreen = await _menu()
	var b := m.get_node(^"Buttons/ScarTree") as PlaqueButton
	assert_true(b.visible and not b.disabled, "SCAR TREE aktywne w menu")
	b.pressed.emit()
	assert_eq(String(GameAPI.between_screen), "scar_tree", "Drzewo Blizn otwarte")
	GameAPI.decide({"id": "close_scar_tree"})
	assert_eq(GameAPI.state, GameAPI.STATE_MENU, "powrót do menu głównego")
	assert_true(GameAPI.main_menu_open, "menu główne otwarte")


## 22.12.2026: każdy wariant przycisków ma te same pozycje; świeci tylko jedna, pierwsza strzałka odsłania fokus.
func test_button_styles_and_key_focus() -> void:
	GameAPI.enter_main_menu()
	MainMenuScreen.skip_intro = true
	for style in [1, 2, 3, 4]:
		MainMenuScreen.btn_style = style
		MenuItemButton.by_keys = false
		var m: MainMenuScreen = await _menu()
		assert_eq(_names(m), ["NewLife", "ScarTree", "Settings", "Quit"] as Array[String], "wariant %d" % style)
		var first := m.get_node(^"Buttons/NewLife") as MenuItemButton
		assert_true(first.has_focus(), "fokus na pierwszej")
		assert_false(first._hovered(), "bez klawiatury fokus nie świeci")
		_key(KEY_DOWN)
		assert_true(first.has_focus() and first._hovered(), "pierwsza strzałka tylko odsłania fokus")
		_key(KEY_DOWN)
		var second := m.get_node(^"Buttons/ScarTree") as MenuItemButton
		assert_true(second._hovered() and not first._hovered(), "druga strzałka schodzi niżej")
		m.queue_free()
		await get_tree().process_frame
	MainMenuScreen.btn_style = 3
	MenuItemButton.by_keys = false


func _key(code: Key) -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = down
		get_viewport().push_input(e)
