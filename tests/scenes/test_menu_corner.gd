extends GutTest
# Ikona menu (3 kreski, 19.12.2026) w prawym górnym rogu prawego panelu (HudMenuCorner) = to samo menu pauzy co Esc.
# Klik w ikonę → `open_menu` (piasek stoi, pauza `menu`) → PauseMenuScreen: przyciemniony cały ekran, płyta na
# środku (sztandar + pozycje jak w menu głównym); Esc (main.gd) → `resume` (piasek rusza); klik w
# przyciemnienie = `resume`; pozycje listy wołają te same akcje co dotąd
# (resume, main_menu, quit; SETTINGS – ekran ustawień).

const MAIN := preload("res://scenes/main/main.tscn")


func before_each() -> void:
	EventBus.disable_log()
	GameAPI.max_ticks = 0
	Meta.reset()
	Settings.reset()
	Settings.persist = false
	Settings.content_warning_seen = true
	Settings.intro_seen = true
	Settings.tutorial_skip = true
	Save.enabled = false
	GameAPI.start_life({"seed": 4})


func after_each() -> void:
	GameAPI.menu_open = false
	GameAPI.main_menu_open = false
	if Run.is_alive:
		GameAPI.end_life(&"test")
	Save.enabled = true
	Meta.reset()
	Settings.reset()


func _main() -> Node:
	var m := MAIN.instantiate()
	add_child_autofree(m)
	await get_tree().process_frame
	await get_tree().process_frame
	return m


func _corner() -> HudMenuCorner:
	return get_tree().get_first_node_in_group(HudMenuCorner.GROUP) as HudMenuCorner


func _pause() -> PauseMenuScreen:
	for n in get_tree().root.find_children("*", "PauseMenuScreen", true, false):
		if not n.is_queued_for_deletion():
			return n as PauseMenuScreen
	return null


func _click(c: Control) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	e.position = c.size * 0.5
	c._gui_input(e)


func test_corner_click_opens_pause_and_esc_resumes() -> void:
	var m := await _main()
	var c := _corner()
	assert_not_null(c, "klepsydra menu w prawym panelu")
	if c == null:
		return
	c._refresh()
	assert_true(c.visible, "w życiu przycisk widoczny (open_menu aktywne)")
	assert_false(Hourglass.is_paused_by(&"menu"), "przed klikiem piasek płynie")
	_click(c)
	await get_tree().process_frame
	await get_tree().process_frame
	assert_true(GameAPI.menu_open, "klik = open_menu")
	assert_true(Hourglass.is_paused_by(&"menu"), "piasek stoi (pauza menu)")
	assert_not_null(_pause(), "menu pauzy pokazane (to samo co pod Esc)")
	c._refresh()
	assert_false(c.visible, "przy otwartym menu przycisk w rogu schowany – ikonę rysuje menu pauzy")
	var esc := InputEventAction.new()
	esc.action = &"ui_cancel"
	esc.pressed = true
	m._unhandled_input(esc)
	await get_tree().process_frame
	await get_tree().process_frame
	assert_false(GameAPI.menu_open, "Esc = resume")
	assert_false(Hourglass.is_paused_by(&"menu"), "piasek rusza")
	assert_null(_pause(), "menu pauzy zdjęte")


func test_rows_call_same_actions() -> void:
	await _main()
	GameAPI.decide({"id": "open_menu"})
	await get_tree().process_frame
	await get_tree().process_frame
	var p := _pause()
	assert_not_null(p)
	if p == null:
		return
	var names: Array[String] = []
	for r in p.rows():
		names.append(String(r.name))
	for r in p.rows():
		assert_true(r is MenuTextButton, "pozycja jak w menu głównym: %s" % r.name)
	assert_eq(names, ["Resume", "Settings", "MainMenu", "Quit"] as Array[String], "pozycje jak w dawnym menu pauzy")
	assert_eq(tr("UI_PAUSE_MAIN_MENU").find("&"), -1, "bez „&” w napisie")
	var mm := p.rows()[2]
	var a := MenuBits.find(&"main_menu")
	assert_eq(mm.disabled, a.is_empty() or not bool(a.get("enabled", false)), "SAVE · MAIN MENU wg available_actions")
	assert_false(MenuBits.find(&"quit").is_empty(), "QUIT na liście akcji menu")
	p.rows()[0].pressed.emit()  # RESUME
	await get_tree().process_frame
	assert_false(GameAPI.menu_open, "RESUME = resume")
	assert_false(Hourglass.is_paused_by(&"menu"), "piasek rusza")


func test_plate_centered_on_screen_and_icon_strip() -> void:
	await _main()
	var tex := UiAssets.texture(HudMenuCorner.ICON_ID)
	assert_eq(Vector2(tex.get_size()), Vector2(HudMenuCorner.SIZE.x * 3, HudMenuCorner.SIZE.y), "taśma 3 stanów ikony")
	GameAPI.decide({"id": "open_menu"})
	for i in 3:
		await get_tree().process_frame
	var p := _pause()
	assert_not_null(p)
	if p == null:
		return
	p._t = 1.0
	p._apply_t()
	var vp := p.size
	var r := p.plate().get_rect()
	assert_almost_eq(r.get_center().x, vp.x * 0.5, 1.0, "płyta na środku ekranu (x)")
	assert_almost_eq(r.get_center().y, vp.y * 0.5, 1.0, "płyta na środku ekranu (y)")
	assert_eq(p.get_rect().size, vp, "przyciemnienie na cały ekran")
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	e.position = Vector2(40, vp.y - 40)
	p._gui_input(e)
	await get_tree().process_frame
	assert_false(GameAPI.menu_open, "klik w przyciemnienie = resume")
	await get_tree().create_timer(0.3).timeout
	assert_eq(get_tree().root.find_children("PauseMenuOut", "", true, false).size(), 0, "duch wyjścia sam znika")


## Pierwsza strzałka tylko odsłania fokus (jak w menu głównym), ruch myszy go chowa.
func test_first_arrow_reveals_focus() -> void:
	await _main()
	GameAPI.decide({"id": "open_menu"})
	for i in 3:
		await get_tree().process_frame
	MenuItemButton.by_keys = false
	var p := _pause()
	var key := InputEventKey.new()
	key.keycode = KEY_DOWN
	key.pressed = true
	p._input(key)
	assert_true(MenuItemButton.by_keys, "strzałka odsłania fokus")
	assert_true(p.rows()[0].has_focus(), "fokus zostaje na RESUME")
	p._input(InputEventMouseMotion.new())
	assert_false(MenuItemButton.by_keys, "mysz chowa fokus")
