# Kupno Maszyny z wyborem miejsca (01.01.2027): (A) klik w puste gniazdo → spis „dla tego miejsca” → pieczątka kupuje;
# (B) pieczątka → biała poświata wolnych gniazd → klik w gniazdo kupuje. Rezygnacja w obu nic nie kosztuje.
extends GutTest

const FLOW := preload("res://tests/fixtures/phase_flow.gd")
const CELLAR := preload("res://scenes/cellar/cellar.tscn")
const HUB := preload("res://scripts/ui/nests/_hub.gd")
const PLANS := [[{"kind": "wave", "count": 1}, {"kind": "horde", "count": 1}]]
const BELL := &"exorcism_bell"

var _cellar: Control
var _nests: HUB
var _tabs: PanelTabs


func before_each() -> void:
	Settings.persist = false
	Settings.reduce_motion = true
	FLOW.start({"phase.paths.enabled": true}, PLANS)
	Run.schematics.grant(BELL, &"debug")
	Run.earn(&"blood", 1000, &"test")
	Run.earn(&"souls", 1000, &"test")
	Hourglass.add_sand(DB.balance.s_to_ticks(3600.0), &"test")
	_cellar = CELLAR.instantiate()
	add_child_autofree(_cellar)
	await wait_process_frames(2)
	_nests = _cellar.get_node(^"Nests")
	_tabs = (_cellar.find_children("*", "SidePanelJ4", true, false)[0] as SidePanelJ4).tabs()


func after_each() -> void:
	FLOW.stop()
	Settings.reduce_motion = false


func _mouse_on_nest(i: int) -> void:
	var b := InputEventMouseButton.new()
	b.button_index = MOUSE_BUTTON_LEFT
	b.pressed = true
	(_nests.view._pads[i]["hit"] as Control).gui_input.emit(b)


func _screen() -> MachinesScreen:
	var ms := _tabs.find_child("MachinesScreen", true, false) as MachinesScreen
	ms.refresh()
	return ms


func _money() -> Array:
	return [Run.blood, Run.souls, Run.scrap]


func test_empty_nest_opens_the_list_for_that_place_and_buys_there() -> void:
	var n := Run.machines.instances.size()
	var had := _money()
	_mouse_on_nest(4)
	assert_eq(_tabs.open_tab, &"machines")
	assert_eq(_nests.view.picked, 4, "gniazdo zaznaczone")
	var ms := _screen()
	assert_eq(ms.target, 4)
	assert_not_null(ms.find_child("SiteCard", true, false), "wycinek z gniazdem i polecenie")
	assert_eq(_money(), had, "samo wejście nic nie kosztuje")
	watch_signals(ms)
	ms.build(BELL)
	ms.finish_stamp()
	assert_signal_not_emitted(ms, "place_requested")
	assert_eq(Run.machines.instances.size(), n + 1)
	assert_eq(Run.machines.instances[-1].cells, [4] as Array[int])
	assert_ne(_money(), had, "zapłacone")
	assert_eq(_tabs.open_tab, &"", "powrót do sali")
	assert_false(_nests.mode.active(), "bez ponownego wskazywania")
	assert_eq(_nests.view.picked, -1)


func test_picked_place_can_be_dropped() -> void:
	var n := Run.machines.instances.size()
	var had := _money()
	var esc := InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.physical_keycode = KEY_ESCAPE
	esc.pressed = true
	var right := InputEventMouseButton.new()
	right.button_index = MOUSE_BUTTON_RIGHT
	right.pressed = true
	var left := InputEventMouseButton.new()
	left.button_index = MOUSE_BUTTON_LEFT
	left.pressed = true
	for way in 3:
		_mouse_on_nest(4)
		assert_eq(_nests.view.picked, 4)
		var ms := _screen()
		if way < 2:
			ms._input(esc if way == 0 else right)
		else:  # ponowny klik w gniazdo
			ms._site_card._gui_input(left)
		assert_eq(_tabs.open_tab, &"", "droga %d" % way)
		assert_eq(_nests.view.picked, -1, "droga %d" % way)
		await wait_process_frames(2)
	assert_eq(Run.machines.instances.size(), n)
	assert_eq(_money(), had)


func test_taken_nest_and_closed_phase_do_not_react() -> void:
	assert_false((_nests.view._pads[0]["hit"] as Control).visible, "pod Maszyną startową")
	assert_false(_nests.can_pick(0))
	assert_true(_nests.can_pick(4))
	_nests.mode.build(BELL)
	assert_false(_nests.can_pick(4), "trwa już wskazywanie")
	_nests.mode.cancel()
	assert_true(FLOW.act(&"start_wave"))
	if BattleReelSystem.active():
		assert_false(_nests.can_pick(4), "w walce zakładek nie ma")
	assert_true(FLOW.until(PhaseSystem.SHOP))
	_mouse_on_nest(4)
	assert_eq(_nests.view.picked, -1, "przystanek na trasie")


func test_list_first_lights_free_nests_and_buys_on_click() -> void:
	_tabs.open(&"machines")
	var ms := _screen()
	assert_eq(ms.target, -1)
	assert_null(ms.find_child("SiteCard", true, false))
	var n := Run.machines.instances.size()
	var had := _money()
	ms.build(BELL)
	ms.finish_stamp()
	assert_eq(_tabs.open_tab, &"")
	assert_true(_nests.mode.active())
	assert_eq(_money(), had, "płaci dopiero gniazdo")
	_nests.sync(Run.snapshot(), 0.1)
	assert_eq(_nests.view._pads[4]["glow"].power(), 1.0, "wolne świeci")
	assert_eq(_nests.view._pads[0]["glow"].power(), 0.0, "zajęte nie")
	_nests.mode._point(4)
	_nests.mode.confirm()
	assert_eq(Run.machines.instances.size(), n + 1)
	assert_eq(Run.machines.instances[-1].cells, [4] as Array[int])
	_nests.sync(Run.snapshot(), 0.1)
	assert_eq(_nests.view._pads[5]["glow"].power(), 0.0, "po kupnie gaśnie")


## Po zakupie gra wbudowanie (machine_build_fx.gd): Maszyna czeka ukryta i wraca po nim, a gdy zadziała wcześniej – od
## razu. Maszyna startowa stoi bez animacji.
func test_bought_machine_is_built_in_and_shows_up() -> void:
	var host := _cellar.find_child("SummonFx", true, false)
	assert_not_null(host.get(&"build_fx"), "komponent wbudowania")
	assert_eq(_art(0).self_modulate.a, 1.0, "startowa bez animacji")
	for early: bool in [false, true]:
		_nests.mode.build(BELL)
		_nests.mode._point(5 if early else 4)
		_nests.mode.confirm()
		for i in 5:  # do pierwszej klatki animacji – na wolnej maszynie parę klatek to już jej koniec
			if (host.get(&"_builds") as Dictionary).is_empty():
				await get_tree().process_frame
		var fx: Variant = (host.get(&"_builds") as Dictionary).get(Run.machines.instances[-1].id)
		assert_not_null(fx)
		assert_eq(_art(-1).self_modulate.a, 0.0, "w czasie budowy rysuje ją animacja")
		if early:
			EventBus.emit(&"trap_effect", {"machine": Run.machines.instances[-1].id})
		else:
			await wait_for_signal((fx as Node).get(&"finished"), 4.0)
		assert_eq(_art(-1).self_modulate.a, 1.0)
		await wait_process_frames(2)
		assert_false(is_instance_valid(fx), "animacja znika")


func _art(i: int) -> CanvasItem:
	return (_cellar.find_child("Floor", true, false) as FloorView).view(Run.machines.instances[i].id).art_node()
