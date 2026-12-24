extends GutTest
# 23.12.2026: ekrany w stylu menu głównego (MenuPlateScreen) – ostrzeżenie 18+, twórcy, druk porzucenia (AbandonForm).
# Bez okien-ramek, a klawiatura działa jak dotąd: Enter = wybrana pozycja, Esc = powrót.

const WARNING := preload("res://scenes/screens/menu/content_warning.tscn")
const CREDITS := preload("res://scenes/screens/menu/credits.tscn")


func before_each() -> void:
	EventBus.disable_log()
	Settings.reset()
	Settings.persist = false


func after_each() -> void:
	MenuItemButton.by_keys = false
	Settings.reset()


func test_warning_has_one_item_that_sets_flag() -> void:
	var s := WARNING.instantiate() as ContentWarningScreen
	add_child_autofree(s)
	await wait_process_frames(2)
	_no_windows(s)
	assert_eq(s.find_children("*", "MenuTextButton", true, false).size(), 1, "jedna pozycja")
	assert_true((s.get_node(^"Plate/Ok") as Control).has_focus())
	assert_false(Settings.content_warning_seen)
	_key(KEY_ENTER)
	assert_true(Settings.content_warning_seen, "ROZUMIEM ustawia flagę")


func test_credits_lists_entries() -> void:
	var s := CREDITS.instantiate() as CreditsScreen
	add_child_autofree(s)
	await wait_process_frames(2)
	_no_windows(s)
	var texts: Array = s.find_children("*", "Label", true, false).map(func(l: Node) -> String: return (l as Label).text)
	for line: String in CreditsScreen.FONT_LINES:
		assert_has(texts, line)
	assert_true((s.get_node(^"Plate/Back") as Control).has_focus())


func test_abandon_back() -> void:
	for keys: Array in [[KEY_ENTER], [KEY_ESCAPE]]:
		var f := AbandonForm.ask(_host(), "Job 1")
		var got: Array[bool] = []
		f.answered.connect(func(v: bool) -> void: got.append(v))
		await wait_process_frames(2)
		_no_windows(f)
		assert_true(f.stay.has_focus(), "na start POWRÓT")
		for k: Key in keys:
			_key(k)
		assert_eq(got, [false] as Array[bool], "jedna odpowiedź")
		assert_true(f.is_queued_for_deletion(), "druk znika sam")
		await wait_process_frames(1)


func test_abandon_stamps_before_answer() -> void:
	var f := AbandonForm.ask(_host(), "Job 1")
	var got: Array[bool] = []
	f.answered.connect(func(v: bool) -> void: got.append(v))
	await wait_process_frames(2)
	var stamp := f.get_node(^"Plate/Sheet/Stamp") as Control
	_key(KEY_RIGHT)
	assert_true(f.quit.has_focus() and f.quit.lit())
	await wait_process_frames(2)
	assert_false(stamp.visible, "bez podglądu stempla na wskazanym polu")
	_key(KEY_ENTER)
	_key(KEY_ESCAPE)
	assert_true(f.stamped())
	assert_eq(got.size(), 0, "najpierw stempel; po podbiciu Esc nie cofa")
	await wait_seconds(1.2)
	assert_true(stamp.visible, "odcisk został")
	assert_eq(got, [true] as Array[bool])


func test_menu_shows_abandon_form() -> void:
	MainMenuScreen.skip_intro = true
	GameAPI.enter_main_menu()
	var m := (load("res://scenes/screens/menu/main_menu.tscn") as PackedScene).instantiate() as MainMenuScreen
	add_child_autofree(m)
	await wait_process_frames(2)
	m._show_confirm()
	await wait_process_frames(2)
	assert_false((m.get_node(^"Buttons") as Control).visible, "pozycje menu schowane")
	_key(KEY_ESCAPE)
	await wait_process_frames(1)
	assert_true((m.get_node(^"Buttons") as Control).visible)
	assert_true((m.get_node(^"Buttons/NewLife") as Control).has_focus(), "bez zapisu fokus wraca na NOWE ZLECENIE")
	GameAPI.main_menu_open = false


func _host() -> Control:
	var h := Control.new()
	add_child_autofree(h)
	return h


func _no_windows(n: Node) -> void:
	assert_eq(n.find_children("Window", "", true, false).size(), 0, "bez okien-ramek")


func _key(code: Key) -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = down
		get_viewport().push_input(e)
