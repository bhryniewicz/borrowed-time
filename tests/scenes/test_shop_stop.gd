extends GutTest
# Przystanek Sklepu na trasie (PanelTabs): Sklep otwiera sie sam, wyjscie prowadzi do nastepnego wezla.

const Flow := preload("res://tests/fixtures/phase_flow.gd")

var tabs: PanelTabs


func before_each() -> void:
	Flow.start({}, [[{"kind": "wave", "count": 1}, {"kind": "horde", "count": 1}]])
	tabs = PanelTabs.new()
	add_child_autofree(tabs)
	await wait_process_frames(2)


func after_each() -> void:
	tabs.close()
	Flow.stop()


func test_opens_alone_and_leaving_goes_on() -> void:
	assert_eq(tabs.open_tab, &"")
	assert_true(Flow.until(PhaseSystem.SHOP))
	await wait_process_frames(2)
	assert_eq(tabs.open_tab, &"shop")
	tabs.open(&"machines")
	assert_eq(Run.phase.phase, PhaseSystem.SHOP, "inna zakladka nie konczy przystanku")
	tabs._leave()
	await wait_process_frames(2)
	assert_eq(tabs.open_tab, &"shop", "po Maszynach wraca Sklep")
	tabs._screen.emit_signal(&"close_requested")
	assert_eq(Run.phase.phase, PhaseSystem.HORDE_READY)
	await wait_process_frames(2)
	assert_eq(tabs.open_tab, &"")


func test_closes_when_stop_ends_elsewhere() -> void:
	assert_true(Flow.until(PhaseSystem.SHOP))
	await wait_process_frames(2)
	assert_true(Flow.act(&"leave_shop"))
	await wait_process_frames(2)
	assert_eq(tabs.open_tab, &"")


func test_no_shop_outside_the_stop() -> void:
	assert_eq(PanelTabs.TABS.map(func(t: Array) -> StringName: return t[0]), [&"machines", &"alembic", &"journal"])
	assert_null(tabs.button(&"shop"), "Sklep nie ma zakladki")
	tabs.open(&"shop")
	assert_eq(tabs.open_tab, &"")
	assert_eq(Run.phase.phase, PhaseSystem.PREP_START)


## Sklep na pełnym ekranie: panel schowany, wraca po wyjściu; kafelki przedmiotów nie wchodzą pod podpowiedź.
func test_full_screen_and_the_panel_returns() -> void:
	var panel := SidePanelJ4.new()
	add_child_autofree(panel)
	tabs.free()
	tabs = panel.tabs()
	assert_true(Flow.until(PhaseSystem.SHOP))
	await wait_process_frames(3)
	var s := tabs._screen as ShopScreen
	assert_false(panel.visible)
	assert_eq((s.get_node("Field") as Control).size, s.size)
	assert_true((s.get_node("Field/Background") as Control).get_rect().encloses(Rect2(Vector2.ZERO, s.size)))
	var stop: Control = s.get_node("RouteStop")
	assert_eq(stop.hint.text, tr("ENCOUNTER_GO_ROUTE"))
	assert_gte(s._gear.position.y, stop.hint.get_rect().end.y)
	assert_null(stop.find_child("Wallet", true, false), "zasobów nie widać")
	stop.bar.gate.emit_signal(&"pressed")
	assert_eq(Meta.full_stops, 1)
	await wait_process_frames(2)
	assert_eq(tabs.open_tab, &"")
	assert_true(panel.visible, "panel wrócił")
