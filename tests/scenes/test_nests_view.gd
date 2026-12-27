# Gniazda w Piwnicy (scripts/ui/nests/): widok wszystkich gniazd, wskazywanie miejsca po zakupie, odmowa, rezygnacja bez
# kosztu, przeniesienie, blokada Enter i PLAY, przystanek Sklepu, cel samouczka.
extends GutTest

const FLOW := preload("res://tests/fixtures/phase_flow.gd")
const CELLAR := preload("res://scenes/cellar/cellar.tscn")
const HUB := preload("res://scripts/ui/nests/_hub.gd")
const TARGETS := preload("res://scripts/ui/tutorial/targets.gd")
const PLANS := [[{"kind": "wave", "count": 1}, {"kind": "horde", "count": 1}]]

var _cellar: Control
var _nests: HUB


func before_each() -> void:
	Settings.persist = false
	Settings.reduce_motion = true
	FLOW.start({"phase.paths.enabled": true}, PLANS)
	Run.schematics.grant(&"exorcism_bell", &"debug")
	Run.schematics.grant(&"relic_mill", &"debug")
	Run.earn(&"blood", 1000, &"test")
	Run.earn(&"souls", 1000, &"test")
	Hourglass.add_sand(DB.balance.s_to_ticks(3600.0), &"test")
	_cellar = CELLAR.instantiate()
	add_child_autofree(_cellar)
	await wait_process_frames(2)
	_nests = _cellar.get_node(^"Nests")


func after_each() -> void:
	FLOW.stop()
	Settings.reduce_motion = false


func _key(code: Key) -> void:
	var k := InputEventKey.new()
	k.keycode = code
	k.physical_keycode = code
	k.pressed = true
	_nests.mode._input(k)


func _click(at: Vector2, button := MOUSE_BUTTON_LEFT) -> void:
	var b := InputEventMouseButton.new()
	b.button_index = button
	b.pressed = true
	b.position = at
	_nests.mode._gui_input(b)


func _nest(i: int) -> Vector2:
	return _nests.mode.nest_rect(i).get_center()


func test_all_nests_are_drawn_on_the_floor() -> void:
	assert_eq(_nests.view.cells.size(), 12)
	assert_eq(_nests.view._pads.size(), 12)
	assert_false(_nests.view.is_free(0), "pułapka startowa")
	for i in 12:
		assert_eq(_nests.mode.nest_at(_nests.view.base(i)), i)


func test_click_builds_in_the_nest_and_pays_then() -> void:
	var m := _nests.mode
	m.build(&"exorcism_bell")
	assert_true(m.active())
	var blood := Run.blood
	var souls := Run.souls
	assert_eq(m.radius(), 0.0, "cała sala")
	m.sync(Run.snapshot(), 0.1)
	assert_eq([Run.blood, Run.souls], [blood, souls], "wskazywanie nic nie kosztuje")
	_click(_nest(4))
	assert_false(m.active())
	assert_eq(Run.machines.instances[-1].cells, [4] as Array[int])
	assert_lt(Run.blood + Run.souls, blood + souls, "zapłacone przy gnieździe")


func test_range_circle_has_the_radius_from_the_rules() -> void:
	_nests.mode.build(Run.machines.instances[0].def_id)
	assert_eq(_nests.mode.radius(), float(DB.balance.get_value("phase.paths.range_px.single")))
	_nests.mode._point(4)
	_nests.mode.sync(Run.snapshot(), 0.1)
	assert_true(_nests.mode._range.visible)
	assert_true(_nests.mode._ghost.visible)


func test_taken_nest_refuses_and_stays() -> void:
	var n := Run.machines.instances.size()
	_nests.mode.build(&"exorcism_bell")
	_click(_nest(0))
	assert_true(_nests.mode.active(), "można wskazać inne")
	assert_eq(Run.machines.instances.size(), n)
	assert_eq(_nests.mode._why, tr("WHY_NEST_TAKEN"))


func test_cancel_costs_nothing() -> void:
	var n := Run.machines.instances.size()
	var had := [Run.blood, Run.souls, Run.scrap]
	var m := _nests.mode
	for way: Callable in [_key.bind(KEY_ESCAPE), _click.bind(_nest(4), MOUSE_BUTTON_RIGHT),
			_click.bind(Vector2(4000, 500)), func() -> void: EventBus.emit(&"run_loaded", {})]:
		m.build(&"exorcism_bell")
		assert_true(m.active())
		way.call()
		assert_false(m.active(), str(way))
		assert_false(m.placing(), str(way))
	assert_eq(Run.machines.instances.size(), n)
	assert_eq([Run.blood, Run.souls, Run.scrap], had)


func test_enter_places_only_a_pointed_nest_and_never_starts_the_wave() -> void:
	var m := _nests.mode
	m.build(&"exorcism_bell")
	_key(KEY_ENTER)
	assert_true(m.active())
	assert_eq(Run.phase.phase, PhaseSystem.PREP_START)
	_key(KEY_RIGHT)
	assert_true(m.over() >= 0 and _nests.view.is_free(m.over()), "strzałka wskazuje wolne")
	_key(KEY_ENTER)
	assert_false(m.active())
	assert_eq(Run.machines.instances.size(), 2)


func test_wave_start_ends_placing() -> void:
	_nests.mode.build(&"exorcism_bell")
	assert_true(FLOW.act(&"start_wave"))
	_nests.mode.sync(Run.snapshot(), 1.0)
	assert_false(_nests.mode.active())


func test_move_is_free_and_keeps_the_machine() -> void:
	var inst: Object = Run.machines.instances[0]
	var had := [Run.blood, Run.souls, Run.scrap]
	_nests.mode.move(int(inst.get(&"id")))
	assert_true(_nests.mode.active())
	_click(_nest(9))
	assert_eq(inst.get(&"cells"), [9] as Array[int])
	assert_eq([Run.blood, Run.souls, Run.scrap], had)
	_nests.mode.move(int(inst.get(&"id")))
	_click(_nest(9))
	assert_false(_nests.mode.active(), "własne gniazdo = zostaje")
	assert_eq(inst.get(&"cells"), [9] as Array[int])


func test_supporting_trap_marks_neighbours() -> void:
	_nests.mode.build(&"relic_mill")
	_nests.mode._point(1)
	assert_true((_nests.view.mode["near"] as Array).has(0))
	_nests.mode._point(7)
	assert_eq(_nests.view.mode["near"], [], "skraj bez sąsiadów")


func test_shop_waits_for_the_nest() -> void:
	var tabs := (_cellar.find_children("*", "SidePanelJ4", true, false)[0] as SidePanelJ4).tabs()
	assert_true(FLOW.until(PhaseSystem.SHOP))
	_nests.mode.build(&"exorcism_bell")
	await wait_process_frames(2)
	assert_eq(tabs.open_tab, &"", "Sklep nie zasłania sali")
	_nests.mode.cancel()
	await wait_process_frames(2)
	assert_eq(tabs.open_tab, &"shop", "potem wraca")


func test_tutorial_points_at_free_nests() -> void:
	var t := TARGETS.new()
	t.bind(_cellar)
	var names := ["tab_machines", "permits", "nests"]
	assert_eq(t.spots(names).map(func(s: Dictionary) -> String: return s["name"]), ["tab_machines"])
	_nests.mode.build(&"exorcism_bell")
	var spots := t.spots(names)
	assert_eq(spots.size(), TARGETS.NESTS_MAX)
	assert_true(spots.all(func(s: Dictionary) -> bool: return s["name"] == "nests"))
