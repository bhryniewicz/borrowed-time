# Przejście do następnego przystanku (Settings.next_room, scripts/ui/route/go_next.gd): te same fazy i ta sama akcja
# w obu sposobach – strzałka przy zegarze albo świecący następny przystanek na pasku trasy; PLAY przed falą i hordą
# zostaje w obu.
extends GutTest

const FLOW := preload("res://tests/fixtures/phase_flow.gd")
const CELLAR := preload("res://scenes/cellar/cellar.tscn")
const GO_NEXT := preload("res://scripts/ui/route/go_next.gd")
const GATE := preload("res://scripts/ui/route/route_gate.gd")
const BAR := preload("res://scripts/ui/route/route_bar.gd")
const PLAY := preload("res://scripts/ui/j4/play_button.gd")
const DEAL := preload("res://scripts/ui/side_deal/side_deal_screen.gd")
const TARGETS := preload("res://scripts/ui/tutorial/targets.gd")
const PLAN := [[{"kind": "wave", "count": 1}, {"kind": "wave", "count": 1}, {"kind": "horde", "count": 1}]]

var _cellar: Control
var _panel: SidePanelJ4


func before_each() -> void:
	Settings.persist = false
	Settings.reduce_motion = true
	_cellar = CELLAR.instantiate()
	add_child_autofree(_cellar)
	_panel = _cellar.find_children("*", "SidePanelJ4", true, false)[0] as SidePanelJ4
	FLOW.start({"phase.route.random": false, "phase.route.shop_before": ["last"], "ui.route_bar": true,
		"phase.route.event": {"enabled": true, "before": [2]}, "phase.route.firms.from_floor": 1,
		"phase.route.firms.good_chance": 1.0, "phase.route.firms.min_chance": 0.0}, PLAN)


func after_each() -> void:
	FLOW.stop()
	Settings.reduce_motion = false
	Settings.next_room = GO_NEXT.ROUTE


func _use(way: StringName) -> void:
	assert_true(Settings.set_value(&"next_room", way))


func _until(phase: StringName) -> void:
	assert_true(FLOW.until(phase))
	await wait_process_frames(4)
	if phase == PhaseSystem.EVENT:  # druki czekają na zapłatę po fali
		assert_true(await wait_until(func() -> bool: return _deal()._route != null, 15.0), "oferta otwarta")
	_panel.play_button()._process(1.0)


func _click(c: Control) -> void:
	for down: bool in [true, false]:
		var b := InputEventMouseButton.new()
		b.button_index = MOUSE_BUTTON_LEFT
		b.pressed = down
		b.position = c.size * 0.5
		if c is GATE:
			c._gui_input(b)
		else:
			c.gui_input.emit(b)


func _shop_bar() -> BAR:
	return get_tree().root.find_child("RouteStop", true, false).get("bar")


func _deal() -> DEAL:
	return _cellar.find_child("SideDealScreen", true, false) as DEAL


func test_default_and_bad_value_is_the_route() -> void:
	Settings.reset()
	assert_eq(Settings.next_room, GO_NEXT.ROUTE)
	_use(GO_NEXT.ARROW)
	assert_eq(Settings.to_dict()["next_room"], "arrow", "trafia do pliku")
	_use(&"nic")
	assert_eq(Settings.next_room, GO_NEXT.ROUTE)
	Settings.reset()
	Settings.reduce_motion = true


func test_play_stays_in_both_ways() -> void:
	for phase: StringName in [PhaseSystem.PREP_START, PhaseSystem.BREAK, PhaseSystem.HORDE_READY]:
		await _until(phase)
		for way in Settings.NEXT_ROOM_WAYS:
			_use(way)
			_panel.play_button()._process(1.0)
			assert_true(_panel.play_button().ready_to_press(), "%s %s" % [phase, way])
			assert_eq(_panel.play_button().face(), PLAY.BUTTON)
			var hud := _cellar.find_child("PhaseHud", true, false) as PhaseHud
			assert_false(hud.route.gate.is_visible_in_tree(), "pasek nie startuje fali")


func _hud() -> PhaseHud:
	return _cellar.find_child("PhaseHud", true, false) as PhaseHud


## Autor 30.12.2026: następny przystanek świeci dopiero po skończonej walce i wtedy klik prowadzi dalej.
func test_cleared_hall_by_route() -> void:
	await _until(PhaseSystem.WAVE)
	assert_has(_hud().route.states(), "event:next")
	assert_false(_hud().route.gate.visible, "w walce nie świeci")
	await _until(PhaseSystem.CLEARED)
	assert_true(_hud().route.gate.is_visible_in_tree())
	assert_false(_panel.play_button().shown(), "bez strzałki")
	_click(_hud().route.gate)
	assert_eq(Run.phase.phase, PhaseSystem.EVENT)
	await wait_process_frames(3)
	assert_false(_hud().route.gate.is_visible_in_tree(), "oferta ma własny pasek")


func test_cleared_hall_by_arrow() -> void:
	_use(GO_NEXT.ARROW)
	await _until(PhaseSystem.CLEARED)
	assert_false(_hud().route.gate.visible, "pasek nie świeci")
	assert_eq(_panel.play_button().face(), PLAY.NEXT)
	assert_true(_panel.play_button().ready_to_press())
	assert_string_contains(_panel.play_button().tip(), tr("UI_CHOICE_EVENT"))
	_click(_panel.play_button().button())
	assert_eq(Run.phase.phase, PhaseSystem.EVENT)


## Przebieg prawdziwych faz: tests/unit/test_advance_room.gd; tu sam odczyt UI.
func test_no_way_on_during_decisions() -> void:
	for phase: StringName in [PhaseSystem.REWARD, PhaseSystem.OFFER, PhaseSystem.CHOICE]:
		Run.phase.phase = phase
		assert_false(GO_NEXT.allowed(), phase)


## Samouczek wskazuje to, w co się klika.
func test_tutorial_points_at_the_way_on() -> void:
	var spots := TARGETS.new()
	assert_true(spots.bind(self))
	await _until(PhaseSystem.CLEARED)
	var at := spots.rects(["route", "play"])
	assert_eq(at.size(), 1)
	assert_true(at[0].is_equal_approx(_hud().route.gate.get_global_rect()), "świecący przystanek")
	_use(GO_NEXT.ARROW)
	await wait_process_frames(3)
	_panel.play_button()._process(1.0)
	assert_eq(spots.rects(["route", "play"]), [_panel.play_button().button().get_global_rect()] as Array[Rect2])


func test_shop_by_arrow() -> void:
	_use(GO_NEXT.ARROW)
	await _until(PhaseSystem.SHOP)
	assert_eq(_panel.play_button().face(), PLAY.NEXT)
	assert_true(_panel.play_button().ready_to_press())
	assert_false(_shop_bar().gate.visible)
	_click(_panel.play_button().button())
	assert_eq(Run.phase.phase, PhaseSystem.HORDE_READY)


func test_shop_by_route() -> void:
	await _until(PhaseSystem.SHOP)
	var bar := _shop_bar()
	assert_false(_panel.play_button().shown(), "bez strzałki")
	assert_false(_panel.play_button().button().visible)
	assert_true(bar.gate.visible)
	assert_eq(bar.gate.mouse_default_cursor_shape, Control.CURSOR_POINTING_HAND)
	assert_eq(bar.gate.get_rect(), bar.node_rect(BAR.spot(Run.phase.route_nodes()) + 1), "tylko następny przystanek")
	_click(bar)
	assert_eq(Run.phase.phase, PhaseSystem.SHOP, "reszta paska nie reaguje")
	_click(bar.gate)
	assert_eq(Run.phase.phase, PhaseSystem.HORDE_READY)


func test_offer_by_arrow() -> void:
	_use(GO_NEXT.ARROW)
	await _until(PhaseSystem.EVENT)
	var s := _deal()
	assert_false(s._route.gate.visible)
	(s.find_child("ClockArrow", true, false).get("button") as Button).pressed.emit()
	s.hurry()
	assert_ne(Run.phase.phase, PhaseSystem.EVENT)
	assert_eq(Run.side_deals.signed.size(), 0)


func test_offer_by_route_at_doors_and_papers() -> void:
	await _until(PhaseSystem.EVENT)
	var s := _deal()
	assert_null(s.find_child("ClockArrow", true, false))
	assert_true(s._route.gate.visible, "przy drzwiach")
	s._enter("nimbus")
	await wait_process_frames(3)
	assert_false(s.at_doors())
	assert_true(s._route.gate.visible, "przy drukach")
	_click(s._route.gate)
	await wait_process_frames(2)
	assert_true(s.locked())
	assert_false(s._route.gate.visible, "drugi klik nic nie robi")
	s.hurry()
	assert_ne(Run.phase.phase, PhaseSystem.EVENT)


func test_switch_rebuilds_an_open_offer() -> void:
	await _until(PhaseSystem.EVENT)
	_use(GO_NEXT.ARROW)
	await wait_process_frames(3)
	assert_not_null(_deal().find_child("ClockArrow", true, false))
	assert_false(_deal()._route.gate.visible)


func test_menu_closes_the_gate() -> void:
	await _until(PhaseSystem.SHOP)
	assert_true(FLOW.act(&"open_menu"))
	await wait_seconds(GATE.POLL_S * 2.0)
	assert_false(_shop_bar().gate.visible)


func test_no_route_bar_brings_the_arrow_back() -> void:
	DB.balance.override("ui.route_bar", false)
	assert_false(GO_NEXT.by_route())


func test_tints() -> void:
	var want := {"battle": Pal.ALARM, "mini_boss": Pal.BLOOD, "boss": Pal.BLOOD, "shop": Pal.GOLD,
		"choice": Pal.BONE, "mystery": GATE.VIOLET}
	for k: String in want:
		assert_eq(GATE.tint({"kind": k}), want[k], k)
	assert_eq(GATE.tint({"kind": "event", "firm": "nimbus", "door": ""}), Pal.VOLT)
	assert_eq(GATE.tint({"kind": "event", "firm": "sulphur", "door": ""}), Pal.VOID_DEEP)
	assert_true(GATE.is_metal({"kind": "event", "firm": "", "door": "sulphur"}), "Siarka: czerń w stalowym rancie")
	assert_false(GATE.is_metal({"kind": "event", "firm": "nimbus", "door": ""}))
	assert_false(GATE.is_metal({"kind": "battle", "firm": "sulphur"}))


func test_mystery_look() -> void:
	assert_eq(GATE.mystery_look, GATE.LOOK_VIOLET, "domyślnie fioletowy")
	assert_eq(GATE.tint({"kind": "mystery"}), GATE.VIOLET)
	assert_eq(GATE.tint({"kind": "shop"}), Pal.GOLD)
	for state: String in ["current", "next", "locked", "done"]:
		var id := BAR.node_id({"kind": "mystery", "state": state, "mystery": true})
		assert_eq(String(id).ends_with("_violet"), state in ["current", "next"], state)
	GATE.mystery_look = GATE.LOOK_GOLD
	assert_eq(GATE.tint({"kind": "mystery"}), Pal.GOLD, "stary wariant")
	GATE.mystery_look = GATE.LOOK_VIOLET


func test_pulse_stops_with_reduced_motion() -> void:
	var g := GATE.new()
	assert_eq(g.glow(), 1.0)
	Settings.reduce_motion = false
	assert_eq(g.glow(), 0.0)
	g._t = GATE.PULSE_S * 0.5
	assert_almost_eq(g.glow(), 1.0, 0.001)
	g.free()
