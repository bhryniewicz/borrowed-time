extends GutTest
# Ekran Ustawień (23.12.2026): wiersze-napisy zapisują przez Settings.set_value, fokus chodzi w kółko i zostaje na
# ekranie po zmianie języka, tylko krój menu i krój licznika czasu.

const SCENE := preload("res://scenes/screens/menu/settings.tscn")

var _old: Dictionary
var _old_persist: bool


func before_each() -> void:
	_old = Settings.to_dict()
	_old_persist = Settings.persist
	Settings.persist = false
	Settings.reset()
	SettingsScreen.last_tab = &"audio"


func after_each() -> void:
	for k: String in _old:
		Settings.set(k, _old[k])
	Settings.apply()
	Settings.persist = _old_persist


func _open(tab: StringName) -> SettingsScreen:
	SettingsScreen.last_tab = tab
	var s := SCENE.instantiate() as SettingsScreen
	add_child_autofree(s)
	return s


func _row(s: SettingsScreen, key: String) -> SettingsRow:
	return s.find_child("Row_" + key, true, false) as SettingsRow


func _press(c: Control, action: StringName) -> void:
	var e := InputEventAction.new()
	e.action = action
	e.pressed = true
	c._gui_input(e)


func test_every_setting_has_a_row() -> void:
	var seen: Array[String] = []
	for t in SettingsScreen.TABS:
		var s := _open(t)
		for r: Node in s.find_children("Row_*", "", true, false):
			seen.append(String(r.name).trim_prefix("Row_"))
		s.free()
	seen.sort()
	var want: Array[String] = ["volume_master", "volume_music", "volume_sfx", "volume_clock", "fullscreen",
		"window_size", "vsync", "scale_mode", "reduce_motion", "screen_shake", "locale", "next_room"]
	want.sort()
	assert_eq(seen, want)


## Powtórka samouczka (27.12.2026): wiersz tylko przy włączonym samouczku, przełącza flagę akcją `tutorial_replay`.
func test_tutorial_replay_row() -> void:
	var was_ui := GameAPI.tutorial_ui
	var was_menu := GameAPI.main_menu_open
	var was_save := Save.enabled
	Save.enabled = false
	Meta.tutorial_replay = false
	GameAPI.main_menu_open = true
	GameAPI.tutorial_ui = false
	var off := _open(&"controls")
	assert_null(_row(off, "tutorial_replay"))
	off.free()
	GameAPI.tutorial_ui = true
	var r := _row(_open(&"controls"), "tutorial_replay")
	assert_not_null(r)
	_press(r, &"ui_left")
	assert_true(Meta.tutorial_replay)
	assert_eq(r.value, true)
	_press(r, &"ui_right")
	assert_false(Meta.tutorial_replay)
	GameAPI.tutorial_ui = was_ui
	GameAPI.main_menu_open = was_menu
	Save.enabled = was_save


func test_slider_steps_and_drags() -> void:
	var r := _row(_open(&"audio"), "volume_music")
	_press(r, &"ui_left")
	assert_almost_eq(Settings.volume_music, 0.9, 0.001)
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	e.position = Vector2(r.track_x(0.3), SettingsRow.MID_Y)
	r._gui_input(e)
	assert_almost_eq(Settings.volume_music, 0.3, 0.001)
	assert_almost_eq(Settings.volume_sfx, 1.0, 0.001, "inne suwaki bez zmian")


func test_toggles_and_lists() -> void:
	var s := _open(&"video")
	_row(s, "reduce_motion").pressed.emit()
	assert_true(Settings.reduce_motion)
	_press(_row(s, "scale_mode"), &"ui_left")
	assert_eq(Settings.scale_mode, &"integer")
	_press(_row(s, "scale_mode"), &"ui_right")
	assert_eq(Settings.scale_mode, &"fractional")
	_press(_row(s, "window_size"), &"ui_right")
	assert_eq(Settings.window_size, "2560x1440")
	_row(s, "fullscreen").pressed.emit()
	assert_true(_row(s, "window_size").disabled, "rozmiar okna tylko w oknie")


func test_focus_loop_skips_locked_row() -> void:
	Settings.fullscreen = true
	var s := _open(&"video")
	var c := s.find_child("Tab_video", true, false) as Control
	var names: Array[String] = []
	for i in 7:
		names.append(String(c.name))
		c = c.get_node(c.focus_neighbor_bottom) as Control
	assert_eq(names, ["Tab_video", "Row_fullscreen", "Row_vsync", "Row_scale_mode", "Row_reduce_motion",
		"Row_screen_shake", "Back"] as Array[String])
	assert_eq(String(c.name), "Tab_video", "w kółko")


func test_language_keeps_focus() -> void:
	var s := _open(&"controls")
	_row(s, "locale").grab_focus()
	_press(_row(s, "locale"), &"ui_right")
	assert_eq(Settings.locale, "pl")
	await wait_process_frames(3)
	var f := get_viewport().gui_get_focus_owner()
	assert_eq(f, _row(s, "locale"))
	assert_eq(_row(s, "locale").text, tr("UI_SETTINGS_LANGUAGE"))


func test_long_captions_fit_and_no_pixel_font() -> void:
	for l in Settings.LOCALES:
		Settings.set_value(&"locale", l)
		for t in SettingsScreen.TABS:
			var s := _open(t)
			for r: SettingsRow in s.find_children("Row_*", "", true, false):
				var w := ScreenBanner.title_font().get_string_size(ScreenBanner.title_case(r.text),
					HORIZONTAL_ALIGNMENT_LEFT, -1, SettingsRow.PX).x
				assert_lt(SettingsRow.LABEL_X + w, SettingsRow.ZONE_X - 30.0, r.text)
			for n: Label in s.find_children("*", "Label", true, false):
				if not n.is_visible_in_tree():
					continue  # dymek przycisku „wróć” – tylko przy blokadzie
				var f := n.get_theme_font(&"font")
				assert_true(f == SettingsRow.caps() or f == ScreenBanner.title_font(), n.text)
			s.free()


func test_block_is_centered_and_back_in_corner() -> void:
	var top := SettingsScreen.BANNER_Y + 10.0  # widoczna góra tkaniny
	var bottom := SettingsScreen.BODY_Y + SettingsScreen.LIST_H - 16.0
	assert_almost_eq((top + bottom) * 0.5, SettingsScreen.DESIGN.y * 0.5, 12.0)
	assert_eq(SettingsScreen.back_at(SettingsScreen.DESIGN), SettingsScreen.BACK_AT)
	assert_eq(SettingsScreen.back_at(Vector2(2560, 1080)), SettingsScreen.BACK_AT - Vector2(320, 0), "róg na szerokim")


func test_knob_states() -> void:
	var r := _row(_open(&"audio"), "volume_music")
	MenuItemButton.by_keys = false
	assert_eq(r.knob_state(), SettingsSlider.State.IDLE)
	MenuItemButton.by_keys = true
	r.grab_focus()
	assert_eq(r.knob_state(), SettingsSlider.State.FOCUS)
	r._drag = true
	assert_eq(r.knob_state(), SettingsSlider.State.GRAB)
	MenuItemButton.by_keys = false
