# Karta stojącej Maszyny (MachinePanel, 27.12.2026): otwiera się tylko dla stojącej sztuki, nie ma pola budowy, gniazda
# kryształów są na druku; klik w oprawę wysuwa zasobnik, klik w kryształ osadza i zamyka, Esc zamyka bez zmian.
# Karta to osobny ekran: powrót, Esc i rozbiórka prowadzą zawsze do Piwnicy (także po wejściu ze spisu).
extends GutTest

const CELLAR := "res://scenes/cellar/cellar.tscn"

var _ms: MachinesScreen
var _floor: FloorView


func before_each() -> void:
	Save.enabled = false
	Settings.reduce_motion = false
	GameAPI.start_life({"seed": 3})


func after_each() -> void:
	if Run.is_alive:
		GameAPI.decide({"id": "debug_end_life"})


func _stand(def: StringName) -> int:
	Run.schematics.grant(def, &"debug")
	return Run.machines.build(def, true).id


func _open(def: StringName, inst: int) -> MachinePanel:
	_ms = MachinesScreen.new()
	_ms.setup({"machine": String(def), "inst": inst})
	_ms.size = Vector2(1920, 1080)
	add_child_autofree(_ms)
	await get_tree().process_frame
	_ms.refresh()
	return _ms.panel()


func _press(key: Key) -> void:
	var e := InputEventKey.new()
	e.keycode = key
	e.physical_keycode = key
	e.pressed = true
	get_viewport().push_input(e)


func _click(c: Control) -> void:
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		c.gui_input.emit(e)


func test_only_for_standing_machine() -> void:
	var p := MachinePanel.new()
	add_child_autofree(p)
	watch_signals(p)
	p.open(Vector2(1401, 1080), {"def": DB.machine(&"exorcism_bell"), "sheet_no": 3, "inst": {}, "inserts": {},
		"dismantle": {}, "stock": {}})
	assert_false(p.visible, "bez stojącej sztuki karty nie ma")
	await get_tree().process_frame
	assert_signal_emitted(p, "back_requested", "…tylko prośba o powrót")


func test_sheet_has_no_building_and_shows_sockets() -> void:
	var id := _stand(&"exorcism_bell")
	var p := await _open(&"exorcism_bell", id)
	assert_not_null(p, "setup ze stojącą Maszyną otwiera kartę")
	for n: String in ["Build", "Stamp", "Why", "Cost_0", "Arm"]:
		assert_null(p.find_child(n, true, false), "bez: %s" % n)
	var back := p.find_child("Back", true, false) as Control
	assert_eq(back.position, SettingsScreen.BACK_AT + Vector2(0, p.size.y - 1080), "powrót w lewym dolnym rogu")
	assert_eq(p.sheet().find_children("Socket_*", "", true, false).size(), 1, "tyle opraw, ile gniazd")
	assert_false(p._tray.visible, "zasobnik schowany")
	for n in [2, 3]:
		var s := MachineSheet.new()
		add_child_autofree(s)
		s.setup(DB.machine(&"exorcism_bell") as MachineDef, 3, {"crystal_slots": n, "crystals": ["garnet"]})
		assert_eq(s.find_children("Socket_*", "", true, false).size(), n)
		assert_true(s.sockets.occupied(0))
		assert_eq(s.sockets.next_free(), 1, "następny kryształ – do pierwszej wolnej")


func test_click_socket_then_crystal_sets_it_and_closes() -> void:
	var id := _stand(&"exorcism_bell")
	Run.add_crystal(&"garnet", 2, &"test")
	var p := await _open(&"exorcism_bell", id)
	var sockets := p.sheet().sockets
	_click(sockets.find_child("Socket_0", true, false) as Control)
	assert_true(p.tray_open(), "klik w oprawę wysuwa zasobnik")
	assert_eq(sockets.active, 0, "oprawa zaznaczona")
	_click(p.find_child("Crystal_onyx", true, false) as Control)
	assert_true(p.tray_open(), "kryształu bez zapasu nie ma")
	assert_eq(Run.machines.get_inst(id).crystals().size(), 0)
	_click(p.find_child("Crystal_garnet", true, false) as Control)
	await wait_seconds(MachinePanel.FLY_S + 0.15)
	assert_eq(Run.machines.get_inst(id).crystal, &"garnet", "insert_crystal")
	assert_eq(Run.crystal_count(&"garnet"), 1, "zapas −1")
	assert_false(p.tray_open(), "zasobnik sam się chowa")
	await wait_seconds(1.0)
	assert_true(sockets.occupied(0), "oprawa zajęta")
	var gem := sockets.find_child("Gem", true, false) as TextureRect
	assert_true(gem != null and gem.get_child(0) is CrystalGlint, "osadzony kamień mieni się w oprawie")
	_click(sockets.find_child("Socket_0", true, false) as Control)
	assert_true(p.tray_open() and p._tray.locked, "zajęta: zasobnik mówi, że na stałe")
	_click(p.find_child("Crystal_garnet", true, false) as Control)
	assert_eq(Run.crystal_count(&"garnet"), 1, "zamiany nie ma")


func test_escape_and_outside_click_close_tray_without_change() -> void:
	var id := _stand(&"exorcism_bell")
	Run.add_crystal(&"garnet", 1, &"test")
	var p := await _open(&"exorcism_bell", id)
	var socket := p.sheet().sockets.find_child("Socket_0", true, false) as Control
	_click(socket)
	_press(KEY_ESCAPE)
	assert_false(p.tray_open(), "Esc chowa zasobnik")
	assert_not_null(_ms.panel(), "…a karta zostaje")
	_click(socket)
	_click(p._catch)
	assert_false(p.tray_open(), "klik obok chowa zasobnik")
	assert_eq(Run.crystal_count(&"garnet"), 1, "zapas bez zmian")
	_press(KEY_ESCAPE)
	assert_null(_ms.panel(), "Esc bez zasobnika – koniec karty")


func test_leaving_during_flight_keeps_choice() -> void:
	var id := _stand(&"exorcism_bell")
	Run.add_crystal(&"garnet", 1, &"test")
	var p := await _open(&"exorcism_bell", id)
	_click(p.sheet().sockets.find_child("Socket_0", true, false) as Control)
	_click(p.find_child("Crystal_garnet", true, false) as Control)
	assert_eq(Run.crystal_count(&"garnet"), 1, "w locie jeszcze nie zapisany")
	_ms.close_panel()
	assert_eq(Run.machines.get_inst(id).crystal, &"garnet", "wybór gracza nie ginie")


func test_reduced_motion_sets_at_once() -> void:
	Settings.reduce_motion = true
	var id := _stand(&"exorcism_bell")
	Run.add_crystal(&"garnet", 1, &"test")
	var p := await _open(&"exorcism_bell", id)
	_click(p.sheet().sockets.find_child("Socket_0", true, false) as Control)
	_click(p.find_child("Crystal_garnet", true, false) as Control)
	assert_null(p.find_child("FlyingGem", true, false), "bez lotu")
	assert_eq(Run.machines.get_inst(id).crystal, &"garnet")
	Settings.reduce_motion = false


func test_nav_only_between_standing() -> void:
	var first: Object = Run.machines.instances[0]
	var p := await _open(first.get(&"def_id"), int(first.get(&"id")))
	var nav := p.find_child("Nav", true, false) as MachinePanelNav
	assert_false(nav.visible, "stoi jedna – nawigacji nie ma")
	Run.schematics.grant(&"exorcism_bell", &"debug")  # schemat jest, Maszyny nie ma
	_ms.refresh()
	_press(KEY_RIGHT)
	assert_eq(p.def().id, first.get(&"def_id"), "strzałka nie prowadzi do niezbudowanych")
	assert_false(nav.visible, "sam schemat strzałek nie daje")
	var a := _stand(&"exorcism_bell")
	var b := _stand(&"horn_crusher")
	_ms.refresh()
	assert_true(nav.visible)
	assert_eq(nav.count(), 3)
	assert_eq(nav.get_child_count(), 2, "tylko dwie strzałki, bez miniatur")
	_click(nav.find_child("Prev", true, false) as Control)
	assert_eq(int(p.inst()["id"]), b, "w lewo z pierwszej – ostatnia (w kółko)")
	_press(KEY_LEFT)
	assert_eq(int(p.inst()["id"]), a, "klawisz – sąsiednia stojąca")
	_click(nav.find_child("Next", true, false) as Control)
	_click(nav.find_child("Next", true, false) as Control)
	assert_eq(int(p.inst()["id"]), int(first.get(&"id")), "w prawo z ostatniej – pierwsza")
	var seen := {}
	for i in 6:  # dwa pełne okrążenia
		_press(KEY_RIGHT)
		seen[int(p.inst()["id"])] = true
		assert_not_null(Run.machines.get_inst(int(p.inst()["id"])), "zawsze zbudowana")
	assert_eq(seen.size(), Run.machines.instances.size(), "…i każda z nich")


func test_switch_shows_ready_backdrop_and_one_sheet() -> void:
	var id := _stand(&"exorcism_bell")
	Run.add_crystal(&"garnet", 1, &"test")
	var p := await _open(&"exorcism_bell", id)
	assert_eq(p._bg.texture, UiAssets.texture(MachinePanel.backdrop_of(&"exorcism_bell")),
		"wejście: tło od razu gotowe")
	assert_null(p._bg.material, "bez malowania pędzlem")
	_click(p.sheet().sockets.find_child("Socket_0", true, false) as Control)
	assert_true(p.tray_open())
	_click(p.find_child("Next", true, false) as Control)
	assert_eq(p._bg.texture, UiAssets.texture(MachinePanel.backdrop_of(p.def().id)))
	assert_false(p.tray_open(), "zasobnik się zamyka")
	assert_eq(p.sheet().def, p.def())
	await wait_seconds(0.45)
	assert_eq(p._sheets.get_child_count(), 1, "stary druk zjechał")
	assert_eq(p.sheet()._body.position, Vector2.ZERO, "nowy leży na miejscu")


## Pułapki nie mają (jeszcze) własnych ilustracji tła: karta i druk biorą posadzkę Piwnicy bez ostrzeżeń.
func test_missing_backdrop_falls_back_to_cellar_floor() -> void:
	assert_eq(MachinePanel.backdrop_of(&"no_such_trap"), MachinePanel.FALLBACK_BG)
	assert_true(UiAssets.has_file(MachinePanel.FALLBACK_BG))
	for d: Resource in DB.all(&"machines"):
		assert_true(UiAssets.has_file(MachinePanel.backdrop_of(StringName(str(d.get("id"))))), str(d.get("id")))


func test_dismantle_asks_then_ends_card() -> void:
	var id := _stand(&"exorcism_bell")
	var p := await _open(&"exorcism_bell", id)
	var row := p.sheet().dismantle
	assert_true(row.visible, "pozycja na druku")
	_click(row.find_child("Field", true, false) as Control)
	assert_true(row.asking)
	assert_not_null(Run.machines.get_inst(id), "pierwszy klik tylko pyta")
	_press(KEY_ESCAPE)
	assert_false(row.asking, "Esc cofa pytanie")
	assert_not_null(_ms.panel(), "…a karta zostaje")
	_click(row.find_child("Field", true, false) as Control)
	_click(row.find_child("No", true, false) as Control)
	assert_false(row.asking)
	assert_not_null(Run.machines.get_inst(id), "NIE – stoi dalej")
	_click(row.find_child("Field", true, false) as Control)
	_click(row.find_child("Yes", true, false) as Control)
	_ms.refresh()
	assert_null(Run.machines.get_inst(id), "rozebrana")
	assert_null(_ms.panel(), "po rozbiórce – koniec karty")


# --- w prawdziwej Piwnicy ---------------------------------------------------------------------------------------------

func _cellar() -> PanelTabs:
	var cellar := (load(CELLAR) as PackedScene).instantiate()
	add_child_autofree(cellar)
	await get_tree().process_frame
	_floor = cellar.find_child("Floor", true, false) as FloorView
	return cellar.find_children("*", "PanelTabs", true, false)[0] as PanelTabs


## Karta sztuki `inst`: ze spisu (karteczka „stoi: n”) albo wprost z posadzki.
func _enter(tabs: PanelTabs, def: StringName, inst: int, from_list: bool) -> MachinePanel:
	if from_list:
		tabs.button(&"machines").pressed.emit()
	else:
		await get_tree().process_frame  # posadzka ustawia świeżo zbudowaną
		(_floor.machine_double_pressed as Signal).emit(inst)
	assert_eq(tabs.open_tab, &"machines")
	_ms = tabs.find_child("MachinesScreen", true, false) as MachinesScreen
	await get_tree().process_frame
	_ms.refresh()
	if from_list:
		assert_false(_ms.is_card(), "spis to nie karta")
		_ms.pick((DB.machine(def) as MachineDef).family)
		_ms.slot(def).card_button().pressed.emit()
	assert_true(_ms.is_card(), "karta otwarta")
	return _ms.panel()


func _in_cellar(tabs: PanelTabs, pauses: Array, how: String) -> void:
	assert_eq(tabs.open_tab, &"", "%s – Piwnica, nie spis" % how)
	assert_false(PanelTabs.is_open(), how)
	assert_false(tabs.button(&"machines").active, "%s – zakładka zgaszona" % how)
	assert_eq(Hourglass.pause_reasons(), pauses, "%s – bez pozostawionej pauzy" % how)
	await get_tree().process_frame
	assert_null(tabs.find_child("MachinesScreen", true, false), "%s – ekran zwolniony" % how)


func test_back_and_escape_lead_to_cellar_from_both_entries() -> void:
	var id := _stand(&"exorcism_bell")
	var tabs := await _cellar()
	var pauses := Hourglass.pause_reasons()
	for from_list: bool in [true, false]:
		for esc: bool in [false, true]:
			var p := await _enter(tabs, &"exorcism_bell", id, from_list)
			assert_eq(Hourglass.pause_reasons(), pauses, "karta nie zatrzymuje piasku")
			if esc:
				_press(KEY_ESCAPE)
			else:
				(p.find_child("Back", true, false) as ArrowButton).pressed.emit()
			await _in_cellar(tabs, pauses, "%s, %s" % ["ze spisu" if from_list else "z posadzki",
				"Esc" if esc else "przycisk"])


func test_dismantle_leads_to_cellar_even_with_other_machines() -> void:
	var tabs := await _cellar()
	var pauses := Hourglass.pause_reasons()
	for from_list: bool in [true, false]:
		var id := _stand(&"exorcism_bell")
		assert_gt(Run.machines.instances.size(), 1, "zostaje sąsiednia Maszyna")
		var p := await _enter(tabs, &"exorcism_bell", id, from_list)
		_click(p.find_child("Field", true, false) as Control)
		_click(p.find_child("Yes", true, false) as Control)
		assert_null(Run.machines.get_inst(id), "rozebrana")
		await get_tree().process_frame
		await get_tree().process_frame
		await _in_cellar(tabs, pauses, "rozbiórka")


func test_last_machine_cannot_be_dismantled() -> void:
	var tabs := await _cellar()
	var last: Object = Run.machines.instances[0]
	assert_eq(Run.machines.instances.size(), 1, "warunek testu")
	var p := await _enter(tabs, last.get(&"def_id"), int(last.get(&"id")), true)
	assert_false(p.sheet().dismantle.enabled(), "ostatnia zostaje – bez niej nie ma jak walczyć")
	assert_eq(Run.machines.can_dismantle(int(last.get(&"id")))["why"], MachineSystem.WHY_LAST_MACHINE)


func test_card_from_floor_keeps_new_schematic_signal() -> void:
	var id := _stand(&"exorcism_bell")
	var tabs := await _cellar()
	Run.schematics.grant(&"relic_mill", &"debug")
	var fresh := Run.schematics.new_ids.duplicate()
	assert_eq(fresh.size(), 2, "warunek testu: Maszyna z karty i ta druga")
	await _enter(tabs, &"exorcism_bell", id, false)
	_press(KEY_ESCAPE)
	await get_tree().process_frame
	assert_eq(Run.schematics.new_ids, [fresh[1]] as Array[StringName], "spisu nie było – nowy schemat dalej nieobejrzany")
