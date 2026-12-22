extends GutTest
## AKTA PRACOWNIKA (22.12.2026, dawne Drzewo Blizn): dział = kartka bez przewijania, wertowanie, utajnione wpisy,
## zakup jednym kliknięciem, odmowy, reset z oknem.

const SCENE := preload("res://scenes/screens/scar_tree/scar_tree.tscn")

var screen: ScarTreeScreen
var _save_enabled := true
var _persist := true


func before_each() -> void:
	EventBus.disable_log()
	# izolacja: zapisane życie w user:// blokuje buy_perk (run_in_progress), ustawienia autora zmieniają ruch
	_save_enabled = Save.enabled
	_persist = Settings.persist
	Save.enabled = false
	Settings.persist = false
	Settings.reset()
	GameAPI.end_life(&"test")
	Meta.reset()
	Meta.scars = 1000
	screen = SCENE.instantiate() as ScarTreeScreen
	add_child_autofree(screen)
	await wait_process_frames(2)


func after_each() -> void:
	Meta.reset()
	Settings.reset()
	Save.enabled = _save_enabled
	Settings.persist = _persist


func _in_state(st: StringName) -> String:
	for k in screen.tab_keys():
		for id in screen.ids_of(k):
			if ScarTreeSystem.state(StringName(id)) == st:
				return id
	return ""


func _row(id: String) -> StaffFileRow:
	return screen.find_child("Row_" + id, true, false) as StaffFileRow


func _click(id: String) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	_row(id).gui_input.emit(e)


func _page(k: String) -> StaffFilePage:
	return screen._page.pages[k]


func _own_all() -> void:
	for d in ScarTreeSystem.all_defs():
		Meta.perks_owned.append(d.id)
	screen.refresh()


func test_every_perk_on_its_page() -> void:
	var n := 0
	for k in screen.tab_keys():
		assert_not_null(screen.find_child("Tab_" + k, true, false), "języczek %s" % k)
		assert_true(UiAssets.has(StringName("staff_tab_" + k)), "ikona %s" % k)
		assert_ne(StaffFileBits.branch_name(k), "UI_BRANCH_" + k.to_upper(), "nazwa działu %s" % k)
		assert_ne(tr("UI_FILE_TIP_" + k.to_upper()), "UI_FILE_TIP_" + k.to_upper(), "opis działu %s" % k)
		for id in screen.ids_of(k):
			assert_true(_page(k).rows.has(id), id)
			n += 1
	assert_eq(n, ScarTreeSystem.all_defs().size(), "każdy perk dokładnie w jednym dziale")


func test_pages_fit_without_scrolling() -> void:
	var at := TranslationServer.get_locale()
	for loc: String in ["en", "pl"]:
		TranslationServer.set_locale(loc)
		_own_all()
		for k in screen.tab_keys():
			assert_lte(_page(k).shown.size(), StaffFilePage.MAX_ROWS, "%s – liczba wierszy" % k)
			for id in _page(k).shown:
				_check_fit(_row(id), loc)
		Meta.perks_owned.clear()
		screen.refresh()
		for k in screen.tab_keys():
			for id in _page(k).shown:
				_check_fit(_row(id), loc)
	TranslationServer.set_locale(at)


func _check_fit(r: StaffFileRow, loc: String) -> void:
	var at := "%s %s" % [loc, r.id]
	assert_lte(r.text_height(), StaffFileRow.H, at + " – tekst w linijce")
	assert_eq(r._name.get_line_count(), 1, at + " – nazwa w jednym wierszu")
	assert_lte(r._price.get_minimum_size().x, r._price.size.x, at + " – cena")
	var px := r._cell.get_theme_font_size(&"font_size")
	assert_true(StaffFileRow.cell_fits(r._cell.text, px, r._cell.get_theme_font(&"font") == DocFont.BOLD,
		StaffFileRow.CELL - Vector2(16, 0)), at + " – napis pola")


func test_starts_with_open_perk_in_view() -> void:
	var open := _in_state(&"open")
	assert_ne(open, "", "jest perk do kupienia")
	assert_true(_page(screen.tab).shown.has(screen._first_open()), "pierwszy dostępny perk na otwartej kartce")
	assert_true((screen.find_child("Tab_" + screen.tab, true, false) as StaffFileTab).active, "języczek podświetlony")


func test_tab_turns_pages_both_ways() -> void:
	var keys := screen.tab_keys()
	for k: String in [keys[5], keys[1], keys.back(), keys[0]]:
		screen.open_tab(k)
		assert_true(screen._page.moving(), "kartki w ruchu")
		await wait_seconds(0.7)
		assert_false(screen._page.moving())
		for o in keys:
			assert_eq(_page(o).is_visible_in_tree(), o == k, "%s → %s" % [k, o])
		assert_eq(_page(k).get_transform(), Transform2D.IDENTITY, "kartka leży prosto")


func test_quick_turns_end_on_last_choice() -> void:
	for d in 5:
		screen._step_tab(1)
	screen._step_tab(-1)
	await wait_seconds(0.7)
	assert_eq(screen._page.key, screen.tab)
	assert_eq(screen.tab, screen.tab_keys()[4])
	assert_true(_page(screen.tab).is_visible_in_tree())


func test_reduced_motion_swaps_at_once() -> void:
	Settings.reduce_motion = true
	screen.open_tab("pact")
	assert_false(screen._page.moving())
	assert_eq(_page("pact").position, Vector2.ZERO, "bez przesuwania")
	assert_false(_page("hourglass").is_visible_in_tree())


func test_hidden_items_keep_the_secret() -> void:
	for k in screen.tab_keys():
		var veiled := _page(k).shown.filter(func(id: String) -> bool: return _row(id).state == &"locked")
		assert_lte(veiled.size(), StaffFileBits.MAX_VEILED, k)
		for id: String in veiled:
			assert_false(_row(id)._name.visible, "%s – nazwa zasłonięta" % id)
			assert_eq(_row(id)._price.text, str(ScarTreeSystem.price(StringName(id))), "cena zawsze widoczna")
			var said := _row(id)._cell.text + _row(id)._note.text
			for o in ScarTreeSystem.all_defs():
				if ScarTreeSystem.state(o.id) == &"locked":
					assert_false(said.contains(tr(o.name_key)), "%s nie zdradza %s" % [id, o.id])
	assert_eq(_page("hourglass").shown, ["sand_reserve", "slow_grains"] as Array[String], "tylko następna")


func test_veil_says_only_no_clearance() -> void:
	var at := TranslationServer.get_locale()
	for loc: String in ["en", "pl"]:
		TranslationServer.set_locale(loc)
		assert_ne(tr("UI_FILE_VEIL"), "UI_FILE_VEIL", loc)
		screen.refresh()
		for k in screen.tab_keys():
			for id in _page(k).shown:
				var r := _row(id)
				assert_false((tr("UI_FILE_VEIL") + r._cell.text + r._note.text).contains("?"), "„?” tylko w polu ikony")
	TranslationServer.set_locale(at)
	var v := _row("slow_grains")._veil
	v.open(0.0, 0.1)
	await wait_seconds(0.3)
	assert_false(v.visible, "odsłonięcie")
	v.cover()


func test_tabs_have_own_torn_shape() -> void:
	var used: Array[int] = []
	for k in screen.tab_keys():
		used.append((screen.find_child("Tab_" + k, true, false) as StaffFileTab).shape)
	assert_eq(used, range(used.size()) as Array[int])
	assert_lte(used.size(), StaffFileTab.SHAPES)


func test_buying_uncovers_next() -> void:
	Settings.reduce_motion = true
	_click("sand_reserve")
	assert_true(_row("slow_grains")._name.visible)
	assert_false(_row("slow_grains")._veil.visible, "zasłona zdjęta")
	assert_eq(_page("hourglass").shown.size(), 3, "kolejna utajniona")


func test_uncovered_on_other_page_waits() -> void:
	for id: StringName in [&"slow_grains", &"borrowed_minute", &"quartz_seed"]:
		Meta.perks_owned.append(id)
	screen.refresh()
	assert_true(_row("clockwork_heart")._veil.visible, "czeka na otwarcie kartki")
	screen.open_tab("junction")
	await wait_seconds(1.8)
	assert_false(_row("clockwork_heart")._veil.visible)


func test_eyelets_never_move() -> void:
	await wait_seconds(1.5)  # koniec wjazdu ekranu
	var at := (screen._page._eyelets.get_child(0) as Control).global_position
	for k: String in ["pact", "machines"]:
		screen.open_tab(k)
		for i in 4:
			await wait_seconds(0.1)
			assert_true(screen._page._eyelets.is_visible_in_tree(), "oczka widać także w ruchu")
			assert_eq((screen._page._eyelets.get_child(0) as Control).global_position, at, "oczka stoją")
		await wait_seconds(0.4)


func test_columns_line_up() -> void:
	assert_eq(screen._photo.position.y, ScarTreeScreen.PAPER.position.y, "góra zdjęcia = góra kartki")
	var a := _row("sand_reserve")
	var b := _row("slow_grains")
	assert_eq(b.state, &"locked")
	for part: String in ["_name", "_price", "_coin", "_cell"]:
		assert_eq((a.get(part) as Control).position, (b.get(part) as Control).position, part)


func test_reset_tip_tells_refund() -> void:
	_click(_in_state(&"open"))
	screen._on_reset_point(true)
	var texts := screen._tip.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)
	assert_true(texts.has(tr("UI_FILE_RESET_TIP_FMT").format({"n": 1000 - Meta.scars})))
	screen._on_reset_point(false)
	assert_null(screen._tip)


func test_tab_tip_hides_total() -> void:
	screen._on_tab_point("victims", true)
	var texts := screen._tip.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)
	assert_true(texts.has(tr("UI_FILE_TIP_OWNED_FMT").format({"n": 0, "max": "?"})))
	screen._on_tab_point("victims", false)
	assert_null(screen._tip)


func test_empty_field_names_the_deal() -> void:
	var id := _in_state(&"open")
	assert_false(_row(id)._cell.text.begins_with("UI_FILE_"), "słowo działu przetłumaczone")
	assert_ne(StaffFileBits.action_word("helpers"), StaffFileBits.action_word("machines"))
	assert_eq(StaffFileBits.action_word("nieznany"), StaffFileBits.action_word("hourglass"), "domyślne słowo")


func test_one_click_buys_and_stamps() -> void:
	var id := _in_state(&"open")
	assert_ne(id, "")
	_click(id)
	assert_true(Meta.perks_owned.has(StringName(id)), "jedno kliknięcie = kupiony")
	assert_eq(_row(id).state, &"carved")
	assert_true(_row(id)._stamp.visible, "odcisk pieczątki")
	var n := Meta.perks_owned.size()
	_click(id)
	assert_eq(Meta.perks_owned.size(), n, "drugi klik nic nie kupuje")


func test_poor_and_locked_buy_nothing() -> void:
	var locked := _in_state(&"locked")
	_click(locked)
	Meta.scars = 0
	screen.refresh()
	var poor := _in_state(&"poor")
	assert_ne(poor, "")
	_click(poor)
	assert_eq(Meta.perks_owned.size(), 0)
	assert_false(_row(poor)._stamp.visible)


func test_locked_row_names_requirement() -> void:
	var id := _in_state(&"locked")
	assert_true(_row(id)._cell.visible, "pole mówi, co najpierw")
	assert_ne(_row(id)._cell.text, tr("WHY_LOCKED"))
	assert_true(_row("pact_of_hours")._note.visible, "kilka wymagań – lista pod zasłoną")


func test_reset_asks_then_refunds() -> void:
	var id := _in_state(&"open")
	_click(id)
	assert_lt(Meta.scars, 1000)
	var ask := screen.find_child("Reset", true, false) as Button
	ask.pressed.emit()
	assert_eq(Meta.perks_owned.size(), 1, "samo RESET tylko pyta")
	assert_eq((screen._modal.find_child("Refund", true, false) as Label).text, "+%d" % (1000 - Meta.scars))
	(screen._modal.find_child("Keep", true, false) as Button).pressed.emit()
	assert_eq(Meta.perks_owned.size(), 1, "ZOSTAW nic nie zmienia")
	assert_null(screen._modal)
	ask.pressed.emit()
	(screen._modal.find_child("Go", true, false) as Button).pressed.emit()
	assert_eq(Meta.perks_owned.size(), 0)
	assert_eq(Meta.scars, 1000, "pełny zwrot")
	assert_ne(_row(id).state, &"carved")


func test_back_closes() -> void:
	var back := screen.find_child("Back", true, false) as ArrowButton
	assert_eq(back.text, "", "sama strzałka")
	assert_eq(back.tip_text(), tr("UI_BACK"), "napis w dymku")
	assert_gt(back.pressed.get_connections().size(), 0)


func test_pact_option_changes_by_click() -> void:
	Meta.perks_owned.append(&"pact_of_the_flock")
	screen.refresh()
	_click("pact_of_the_flock")
	var first := str(Meta.perk_choices.get("pact_of_the_flock", ""))
	assert_ne(first, "", "klik wybiera pomocnika")
	_click("pact_of_the_flock")
	assert_ne(str(Meta.perk_choices["pact_of_the_flock"]), first, "następny klik – druga opcja")


func test_keyboard_moves_and_buys() -> void:
	var before := screen.tab
	var at := ""
	screen._step_row(1)
	at = screen.hover
	assert_ne(at, "", "zaznaczony wiersz")
	screen._step_row(1)
	assert_ne(screen.hover, at, "dół – następny wiersz")
	assert_eq(screen._tab_of(screen._nodes[screen.hover]), screen.tab)
	screen._step_tab(1)
	assert_ne(screen.tab, before, "prawo – następna kartka")
	assert_eq(screen.hover, _page(screen.tab).shown[0], "pierwszy wiersz nowej kartki")


## 22.12.2026: perki bez efektu (status placeholder) nie mają wierszy w aktach.
func test_perks_without_effect_hidden() -> void:
	var hidden := 0
	for r: Resource in DB.all(&"perks"):
		var def := r as PerkDef
		if def.status == &"placeholder":
			hidden += 1
			assert_false(screen._rows.has(String(def.id)), String(def.id))
		else:
			assert_true(screen._rows.has(String(def.id)), String(def.id))
	assert_gt(hidden, 0)
