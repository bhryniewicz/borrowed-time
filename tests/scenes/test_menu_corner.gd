extends GutTest
# Ikona menu (3 kreski, 19.12.2026) w prawym górnym rogu prawego panelu (HudMenuCorner) = to samo menu pauzy co Esc.
# Klik w ikonę → `open_menu` (piasek stoi, pauza `menu`) → PauseMenuScreen: przyciemniony cały ekran, płyta na
# środku (sztandar + pozycje jak w menu głównym); Esc (main.gd) → `resume` (piasek rusza); klik w
# przyciemnienie = `resume`; pozycje listy wołają te same akcje co dotąd
# (resume, main_menu, quit; SETTINGS – ekran ustawień). Stamtąd też cała droga porzucenia: wprost z pauzy (druk nad
# pauzą) albo przez menu główne → druk → `abandon_run` → od razu wybór postaci (bez raportu).

const MAIN := preload("res://scenes/main/main.tscn")
const Flow := preload("res://tests/fixtures/flow.gd")


func before_each() -> void:
	EventBus.disable_log()
	GameAPI.max_ticks = 0
	Meta.reset()
	Settings.reset()
	Settings.persist = false
	Save.enabled = false
	GameAPI.start_life({"seed": 4})


func after_each() -> void:
	GameAPI.menu_open = false
	GameAPI.main_menu_open = false
	if Run.is_alive:
		GameAPI.end_life(&"test")
	Save.clear_run(&"test")
	Flow.reset_between()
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
	assert_eq(names, ["Resume", "Settings", "AbandonRun", "MainMenu", "Quit"] as Array[String])
	assert_false(p.rows()[2].disabled, "PORZUĆ ZLECENIE dostępne w życiu")
	assert_eq(tr("UI_PAUSE_MAIN_MENU").find("&"), -1, "bez „&” w napisie")
	var mm := p.rows()[3]
	var a := MenuBits.find(&"main_menu")
	assert_eq(mm.disabled, a.is_empty() or not bool(a.get("enabled", false)), "SAVE · MAIN MENU wg available_actions")
	assert_false(MenuBits.find(&"quit").is_empty(), "QUIT na liście akcji menu")
	p.rows()[0].pressed.emit()  # RESUME
	await get_tree().process_frame
	assert_false(GameAPI.menu_open, "RESUME = resume")
	assert_false(Hourglass.is_paused_by(&"menu"), "piasek rusza")


## WYJDŹ: ostatnia pozycja; zlecenie zapisane (jak przy ZAPISZ · MENU), zanim pójdzie `quit_requested`.
## Bez main.tscn – to main.gd zamyka na ten sygnał grę (tu zamknąłby testy).
func test_quit_saves_run_before_closing() -> void:
	Save.enabled = true
	Save.clear_run(&"test")
	GameAPI.decide({"id": "open_menu"})
	var p := (load("res://scenes/screens/menu/pause_menu.tscn") as PackedScene).instantiate() as PauseMenuScreen
	add_child_autofree(p)
	await wait_process_frames(2)
	var row := p.rows().back() as Button
	assert_eq([String(row.name), row.text, row.disabled], ["Quit", tr("UI_MENU_QUIT"), false])
	assert_false(Save.has_run(), "przed wyjściem bez zapisu")
	var seen: Array = []
	var on_quit := func(d: Dictionary) -> void: seen.append([d.get("saved_run"), Save.has_run()])
	EventBus.quit_requested.connect(on_quit)
	row.pressed.emit()
	EventBus.quit_requested.disconnect(on_quit)
	assert_eq(seen, [[true, true]], "zapis gotowy, zanim gra się zamknie")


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


## Ustawienia i twórcy otwarte z pauzy: pod spodem gra, przyciemniona tylko raz (przez pauzę); z menu – biuro.
func test_settings_from_pause_show_the_game() -> void:
	var m := await _main()
	GameAPI.decide({"id": "open_menu"})
	for i in 3:
		await get_tree().process_frame
	for id: StringName in [&"settings", &"credits"]:
		m.show_screen(id)
		await get_tree().create_timer(SettingsScreen.IN_S + 0.1).timeout
		var s := get_tree().root.find_children("*", String(id).capitalize() + "Screen", true, false).back() as Control
		assert_true(_pause().is_visible_in_tree(), "pod spodem przyciemniona gra: %s" % id)
		assert_eq(s.find_children("*", "MenuBackdrop", true, false).size(), 0, "bez tła biura: %s" % id)
		assert_eq((s.get_node(^"Dim") as ColorRect).color.a, 0.0, "bez drugiego przyciemnienia: %s" % id)
		m.close_screen()
		await get_tree().process_frame
	GameAPI.decide({"id": "resume"})
	await get_tree().process_frame
	var menu_side := (load("res://scenes/screens/menu/settings.tscn") as PackedScene).instantiate() as Control
	add_child_autofree(menu_side)
	assert_eq(menu_side.find_children("*", "MenuBackdrop", true, false).size(), 1, "z menu głównego – jego tło")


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


## Pauza → SAVE · MAIN MENU → NOWE ZLECENIE → PORZUĆ: `abandon_run`, od razu wybór postaci.
func test_abandon_from_main_menu_goes_to_character_select() -> void:
	var m := await _main()
	Save.enabled = true
	MainMenuScreen.skip_intro = true
	GameAPI.decide({"id": "open_menu"})
	await wait_process_frames(2)
	_pause().rows()[3].pressed.emit()
	await wait_process_frames(2)
	assert_true(Save.has_run(), "zlecenie zapisane")
	var menu := _on_screen("MainMenuScreen") as MainMenuScreen
	(menu.get_node(^"Buttons/NewLife") as BaseButton).pressed.emit()
	assert_not_null(menu._confirm, "druk porzucenia")
	var shares := Meta.scars
	menu._confirm.answered.emit(true)
	await _assert_new_job(m, shares)


## Pauza → PORZUĆ ZLECENIE: ten sam druk nad pauzą; Esc i klik obok papieru wracają do pauzy, życie trwa.
func test_abandon_form_back_to_pause() -> void:
	await _main()
	var p := await _open_form()
	for how: String in ["esc", "obok"]:
		assert_false(p.plate().visible, "pozycje pauzy schowane pod drukiem")
		if how == "esc":
			for down: bool in [true, false]:
				var e := InputEventKey.new()
				e.keycode = KEY_ESCAPE
				e.physical_keycode = KEY_ESCAPE
				e.pressed = down
				get_viewport().push_input(e)
		else:
			var paper := p._confirm._sheet.get_global_rect()
			_click_dim(p._confirm, paper.get_center())
			assert_not_null(p._confirm, "klik w papier poza polem nic nie robi")
			_click_dim(p._confirm, paper.end + Vector2(40, 40))
		await wait_process_frames(2)
		assert_null(p._confirm, how)
		assert_eq(p.find_children("*", "AbandonForm", true, false).size(), 0)
		assert_eq(_pause(), p, "pauza została")
		assert_true(p.plate().visible and p.rows()[2].has_focus(), "fokus wraca na PORZUĆ ZLECENIE")
		assert_true(Run.is_alive and GameAPI.menu_open and Hourglass.is_paused_by(&"menu"))
		p.rows()[2].pressed.emit()
		await wait_process_frames(2)


## Stempel na druku z pauzy: bez raportu i Udziałów, od razu wybór postaci; pauza zdjęta.
func test_abandon_from_pause_goes_to_character_select() -> void:
	var m := await _main()
	MainMenuScreen.skip_intro = true
	var shares := Meta.scars
	var p := await _open_form()
	p._confirm.seal.pressed.emit()
	assert_true(Run.is_alive, "najpierw stempel")
	await wait_seconds(1.3)
	assert_null(_pause(), "ekran pauzy zdjęty")
	assert_false(GameAPI.menu_open or Hourglass.is_paused_by(&"menu"), "pauza czasu zdjęta")
	await _assert_new_job(m, shares)


## Wybór postaci bez raportu po drodze, 0 Udziałów, wstecz = menu główne, wybór = nowe życie.
func _assert_new_job(m: Node, shares: int) -> void:
	await wait_process_frames(2)
	assert_false(Run.is_alive)
	assert_eq(str(GameAPI.last_summary.get("outcome", "")), LevelSystem.OUTCOME_ABANDONED)
	assert_eq(Meta.scars, shares, "0 Udziałów")
	assert_false(Save.has_run(), "zapisu już nie ma")
	assert_null(_on_screen("LifeSummaryScreen"), "bez raportu")
	assert_eq(_on_screen("AbandonForm"), null, "druk zdjęty")
	assert_eq(m.router.current(), GameAPI.SCREEN_CHARACTER_SELECT)
	GameAPI.decide({"id": "back_from_characters"})
	await wait_process_frames(2)
	assert_eq([m.router.current(), m.router.depth()], [&"main_menu", 2], "wstecz = menu główne")
	GameAPI.decide({"id": "next_life"})
	GameAPI.decide({"id": "choose_character", "params": {"character": "condemned"}})
	await wait_process_frames(2)
	assert_true(Run.is_alive)
	assert_eq([m.router.current(), Hourglass.is_paused_by(&"menu")], [&"cellar", false])


## Przegrane do końca zlecenie: raport, a DALEJ prowadzi wprost na Udziały z nową premią do dorysowania.
func test_lost_job_report_leads_to_shares() -> void:
	var m := await _main()
	var seen := Meta.shares_seen
	Run.life_time_ticks = DB.balance.s_to_ticks(600.0)
	GameAPI.end_life(&"sand_out")
	await wait_process_frames(2)
	assert_eq(m.router.current(), &"life_summary")
	var s := _on_screen("LifeSummaryScreen") as LifeSummaryScreen
	s._finish_all()
	s._next_btn.pressed.emit()
	assert_eq(m.router.current(), GameAPI.SCREEN_SHARE_TRACK)
	assert_gt(Meta.scars, seen, "premia już naliczona")
	assert_eq(Meta.shares_seen, seen, "linia dopiero się dorysowuje")
	assert_true((_on_screen("ShareTrackScreen") as ShareTrackScreen).playing())
	GameAPI.decide({"id": "close_share_track"})
	assert_eq(m.router.current(), GameAPI.SCREEN_CHARACTER_SELECT)


func _open_form() -> PauseMenuScreen:
	GameAPI.decide({"id": "open_menu"})
	await wait_process_frames(3)
	var p := _pause()
	p.rows()[2].pressed.emit()
	assert_not_null(p._confirm, "druk porzucenia")
	await wait_seconds(AbandonForm.SLIDE_S + 0.1)
	return p


func _click_dim(f: AbandonForm, at: Vector2) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	e.position = at
	f._dim.gui_input.emit(e)


## Zapis, którego nie da się wczytać, nie blokuje nowego zlecenia.
func test_abandon_broken_save_starts_new_job() -> void:
	var m := await _main()
	Save.enabled = true
	MainMenuScreen.skip_intro = true
	GameAPI.decide({"id": "open_menu"})
	GameAPI.decide({"id": "main_menu"})
	await wait_process_frames(2)
	Save.read_run()["state"] = JSON.from_native(Vector2.ONE)  # słownik, ale nie stan gry
	var menu := _on_screen("MainMenuScreen") as MainMenuScreen
	menu._on_begin()
	menu._confirm.answered.emit(true)
	await wait_process_frames(2)
	assert_eq(m.router.current(), GameAPI.SCREEN_CHARACTER_SELECT)


func _on_screen(cls: String) -> Control:
	for n in get_tree().root.find_children("*", cls, true, false):
		if not n.is_queued_for_deletion():
			return n as Control
	return null
