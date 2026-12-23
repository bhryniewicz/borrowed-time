extends GutTest
# 23.12.2026: ekrany w stylu menu głównego (MenuPlateScreen) – ostrzeżenie 18+, twórcy, pytanie TAK / NIE.
# Bez okien-ramek, a klawiatura działa jak dotąd: Enter = wybrana pozycja, Esc = NIE.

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


func test_confirm_answers() -> void:
	for it: Array in [[[KEY_ENTER], false], [[KEY_ESCAPE], false], [[KEY_LEFT, KEY_ENTER], true]]:
		var c := MenuConfirm.ask(_host(), "Question?", "Body")
		var got: Array[bool] = []
		c.answered.connect(func(v: bool) -> void: got.append(v))
		await wait_process_frames(2)
		_no_windows(c)
		assert_true(c.no.has_focus(), "na start NIE")
		for k: Key in it[0]:
			_key(k)
		assert_eq(got, [it[1]] as Array[bool], "jedna odpowiedź")
		assert_true(c.is_queued_for_deletion(), "pytanie znika samo")
		await wait_process_frames(1)


func test_menu_hides_items_under_question() -> void:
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
	assert_true((m.get_node(^"Buttons/NewLife") as Control).has_focus(), "fokus wraca na NOWE ZLECENIE")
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
