extends GutTest
## AKTA PRACOWNIKA (21.12.2026, dawne Drzewo Blizn): wszystko na jednym arkuszu, zakładki-skróty,
## zakup jednym kliknięciem, odmowy, reset.

const SCENE := preload("res://scenes/screens/scar_tree/scar_tree.tscn")

var screen: ScarTreeScreen
var _flags: Dictionary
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
	_flags = Meta.tutorial_flags.duplicate()
	Meta.tutorial_flags = {"FIRST_SCAR_TREE": true, "FIRST_PERK": true}
	Meta.scars = 1000
	screen = SCENE.instantiate() as ScarTreeScreen
	add_child_autofree(screen)
	await wait_process_frames(2)


func after_each() -> void:
	Meta.reset()
	Meta.tutorial_flags = _flags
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


func test_every_perk_on_one_sheet() -> void:
	var seen: Array[String] = []
	for k in screen.tab_keys():
		assert_not_null(screen.find_child("Tab_" + k, true, false), "zakładka %s" % k)
		assert_ne(StaffFileBits.branch_name(k), "UI_BRANCH_" + k.to_upper(), "nazwa zakładki %s" % k)
		seen.append_array(screen.ids_of(k))
	assert_eq(seen.size(), ScarTreeSystem.all_defs().size(), "każdy perk dokładnie w jednym dziale")
	assert_eq(screen._page.order(), seen, "wszystkie wiersze na arkuszu, działami")
	for id in seen:
		assert_not_null(_row(id), id)


func test_starts_with_open_perk_in_view() -> void:
	assert_gt(get_tree().get_nodes_in_group(&"hint_scar_perk_open").size(), 0, "cel samouczka jest na ekranie")
	assert_true((screen.find_child("Tab_" + screen.tab, true, false) as StaffFileTab).active, "zakładka podświetlona")


func test_tab_scrolls_to_section() -> void:
	Settings.reduce_motion = true
	screen.open_tab("helpers")
	assert_eq(screen.tab, "helpers")
	assert_gt(screen._page.offset(), 0.0, "arkusz przewinięty")
	assert_true(screen._page.in_view(screen.ids_of("helpers")[0]), "dział na widoku")
	for r: Node in get_tree().get_nodes_in_group(&"hint_scar_perk_open"):
		assert_true(screen._page.in_view((r as StaffFileRow).id), "cel samouczka tylko z widocznych")


func test_wheel_scrolls_and_moves_tab() -> void:
	Settings.reduce_motion = true
	screen._page.scroll_by(100000.0)
	assert_eq(screen.tab, screen.tab_keys().back(), "na dole – ostatnia zakładka")
	screen._page.scroll_by(-100000.0)
	assert_eq(screen._page.offset(), 0.0)
	assert_eq(screen.tab, screen.tab_keys()[0])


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
	var many := _row("pact_of_hours")
	assert_true(many._note.visible, "kilka wymagań – lista pod opisem")


func test_reset_asks_then_refunds() -> void:
	var id := _in_state(&"open")
	_click(id)
	assert_lt(Meta.scars, 1000)
	(screen.find_child("Reset", true, false) as PlaqueButton).pressed.emit()
	assert_eq(Meta.perks_owned.size(), 1, "samo RESET tylko pyta")
	(screen.find_child("Go", true, false) as PlaqueButton).pressed.emit()
	assert_eq(Meta.perks_owned.size(), 0)
	assert_eq(Meta.scars, 1000, "pełny zwrot")
	assert_ne(_row(id).state, &"carved")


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
	screen._step_tab(1)
	assert_ne(screen.tab, before, "prawo – następny dział")
	assert_ne(screen.hover, "", "zaznaczony wiersz")
	var at := screen.hover
	screen._step_row(1)
	assert_ne(screen.hover, at, "dół – następny wiersz")
	assert_eq(screen.tab, screen._tab_of(screen._nodes[screen.hover]))
