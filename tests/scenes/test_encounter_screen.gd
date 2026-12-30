# Ekrany spotkań na trasie (EncounterScreen przez PanelTabs): otwierają się same, pasek trasy zostaje, decyzje idą
# przez GameAPI, wyjście klikiem w świecący przystanek; rzut monetą nie zdradza wyniku na liczniku.
extends GutTest

const Flow := preload("res://tests/fixtures/phase_flow.gd")
const PATH := "phase.route.encounters."
const RICH := 900
const POOR := 1

var tabs: PanelTabs
var row: ResourceRowJ4


func before_each() -> void:
	Settings.persist = false
	Settings.reduce_motion = true
	row = ResourceRowJ4.new()
	add_child_autofree(row)
	tabs = PanelTabs.new()
	add_child_autofree(tabs)


func after_each() -> void:
	tabs.close()
	Flow.stop()
	Settings.reduce_motion = false


func _meet(kind: String, money: int = RICH, over: Dictionary = {}) -> EncounterScreen:
	var plan := [{"kind": "wave", "count": 1, "stops": [], "template": "standard"},
		{"kind": "wave", "count": 1, "stops": [kind], "template": "standard"},
		{"kind": "horde", "count": 1, "stops": [], "template": ""}]
	Flow.start(over, [plan, plan])
	assert_true(Flow.until(PhaseSystem.CLEARED))
	Run.blood = money
	Run.souls = money
	Run.scrap = money
	Run.crystals = {}
	Flow.go_on()
	await wait_process_frames(3)
	return tabs._screen as EncounterScreen


func _met() -> Dictionary:
	return Run.phase.encounter.to_json()


func _texts(n: Node) -> String:
	return "\n".join(n.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text))


func test_opens_alone_with_the_route_bar_and_leaves_by_it() -> void:
	for kind: String in EncounterScreen.VIEWS:
		var s := await _meet(kind)
		assert_eq(tabs.open_tab, PanelTabs.ENCOUNTER, kind)
		assert_eq(s.kind, kind)
		var gate: Control = s.get_node("RouteStop").bar.gate
		await wait_process_frames(2)
		assert_true(gate.visible, kind + ": świeci następny przystanek")
		tabs.open(&"machines")
		assert_eq(tabs.open_tab, PanelTabs.ENCOUNTER, "zakładki czekają")
		assert_true(tabs.button(&"machines").disabled)
		gate.emit_signal(&"pressed")
		assert_ne(Run.phase.phase, PhaseSystem.ENCOUNTER)
		await wait_process_frames(2)
		assert_eq(tabs.open_tab, &"")
		assert_false(tabs.button(&"machines").disabled)
		Flow.stop()


func test_crystal_trade_by_clicking_the_card() -> void:
	var s := await _meet("crystal")
	var offers: Array = _met()["data"]["offers"]
	assert_eq([offers.size(), s.view.buttons.size()], [3, 3])
	assert_eq(s.view.find_children("*", "PlaqueButton", true, false).size(), 0, "karta jest przyciskiem")
	var lore := {}
	for i in 3:
		assert_eq(s.view.buttons[i].find_child("Pay", true, false).text, "×%d" % offers[i]["amount"])
		assert_eq(s.view.buttons[i].find_child("Get", true, false).text, "×1")
		assert_not_null(s.view.buttons[i].find_child("StampField", true, false))
		var said: String = s.view.buttons[i].find_child("Lore", true, false).text
		assert_false(said.contains("ENCOUNTER_"), said)
		lore[said] = true
		assert_gt(s.view.buttons[i].size.y, s.view.buttons[i].size.x, "druk pionowy")
	assert_eq(lore.size(), 3, "każdy druk ma inny opis")
	for c: Control in s.view.find_children("*", "Control", true, false):
		assert_eq(c.tooltip_text, "", "druki bez dymków")
	assert_false(_texts(s).contains(MachinePanelTray.name_of(StringName(str(offers[1]["crystal"])))), "bez nazw")
	_click(s.view.buttons[0])  # dalsze zasłania okno GUT
	await wait_process_frames(2)
	assert_eq(_met()["result"], offers[0])
	assert_eq(int(Run.crystals[StringName(str(offers[0]["crystal"]))]), 1)
	assert_not_null(s.view.buttons[0].find_child("Stamp", true, false))
	for i: int in [1, 2]:
		assert_null(s.view.buttons[i].find_child("Stamp", true, false))
	assert_true(s.view.buttons.all(func(b: Button) -> bool: return b.disabled), "jedna wymiana")


func _click(c: Control) -> void:
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = c.get_global_rect().get_center()
		e.global_position = e.position
		get_viewport().push_input(e, true)


## Pełny ekran: panel znika na czas przystanku, pasek trasy stoi na środku ekranu, zasoby i menu są w rogu; pod menu
## pauzy i po wyjściu panel jest z powrotem.
func test_full_screen_hides_the_panel_until_leaving() -> void:
	var panel := SidePanelJ4.new()
	add_child_autofree(panel)
	var own := tabs
	tabs = panel.tabs()
	own.free()
	for kind: String in EncounterScreen.VIEWS:
		await _meet(kind, 77)
		await _check_full(panel, kind)
		Flow.stop()


func _check_full(panel: SidePanelJ4, kind: String) -> void:
	await wait_process_frames(2)
	var s := tabs._screen
	assert_false(panel.visible, kind)
	assert_eq(s.get_node("Field").size.x, s.size.x, "tło na cały ekran")
	var bg: Control = s.get_node("Field/Background")
	assert_true(bg.get_rect().encloses(Rect2(Vector2.ZERO, s.size)), kind + ": tło zakrywa ekran")
	var stop: Control = s.get_node("RouteStop")
	var bar: Control = stop.bar
	assert_almost_eq(bar.position.x + bar.size.x * bar.scale.x * 0.5, s.size.x * 0.5, 1.0)
	assert_eq(stop.hint.text, tr("ENCOUNTER_GO_ROUTE"))
	assert_true(stop.hint.visible)
	assert_eq(stop.wallet.shown()["blood"], 77)
	assert_not_null(stop.get_node_or_null("MenuCorner"))
	GameAPI.decide({"id": "open_menu"})
	await wait_process_frames(2)
	assert_true(panel.visible, "menu pauzy nad zwykłą Piwnicą")
	GameAPI.decide({"id": "resume"})
	await wait_process_frames(2)
	assert_false(panel.visible)
	bar.gate.emit_signal(&"pressed")
	await wait_process_frames(2)
	assert_eq(tabs.open_tab, &"")
	assert_true(panel.visible, "panel wrócił")


func test_crystal_trade_too_expensive() -> void:
	var s := await _meet("crystal", POOR)
	for b: Button in s.view.buttons:
		assert_true(b.disabled)
		assert_eq((b.find_child("Pay", true, false) as Label).get_theme_color(&"font_color"), Pal.BLOOD)
	_click(s.view.buttons[0])
	assert_false(_met()["done"])


func test_gift_taken() -> void:
	for over: Dictionary in [{}, {PATH + "gift.rewards": {"item": {"weight": 1}}}]:
		var s := await _meet("gift", RICH, over)
		assert_string_contains(_texts(s), s.view.reward_text(_met()["data"]["reward"]))
		assert_eq(_met()["data"]["reward"]["kind"] in ["item", "crystal"], not over.is_empty())
		s.view.buttons[0].pressed.emit()
		assert_true(_met()["done"])
		assert_false(s.view.buttons[0].visible)
		Flow.stop()


func test_wager_shows_the_numbers_and_hides_the_result_until_the_coin_lands() -> void:
	for chance: float in [1.0, 0.0]:
		var s := await _meet("wager", 100, {PATH + "wager.currencies": ["blood"]})
		var d: Dictionary = _met()["data"]
		var all := _texts(s)
		for n: int in [d["amount"], d["have"], d["pct"], roundi(float(d["chance"]) * 100.0)]:
			assert_string_contains(all, str(n))
		Run.phase.encounter.data["chance"] = chance
		s.view.buttons[0].pressed.emit()
		assert_true(s.view.busy())
		assert_ne(Run.blood, 100)
		assert_eq(row.shown(&"blood"), 100, "licznik czeka na monetę")
		s.view.coin.finished.emit()
		assert_false(s.view.busy())
		assert_eq(row.shown(&"blood"), Run.blood)
		assert_string_contains(_texts(s), _verdict(chance > 0.0, int(d["amount"])))
		Flow.stop()


func _verdict(won: bool, n: int) -> String:
	return tr("ENCOUNTER_WAGER_WON_FMT" if won else "ENCOUNTER_WAGER_LOST_FMT").format({
		"n": tr(TextFmt.plural_key("ENCOUNTER_N_BLOOD", n)).format({"n": n})})


func test_wager_refused_and_menu() -> void:
	var s := await _meet("wager", 100)
	GameAPI.decide({"id": "open_menu"})
	await wait_process_frames(2)
	assert_false(s.is_visible_in_tree(), "menu pauzy nad spotkaniem")
	GameAPI.decide({"id": "resume"})
	await wait_process_frames(2)
	assert_true(s.is_visible_in_tree())
	s.view.buttons[1].pressed.emit()
	assert_ne(Run.phase.phase, PhaseSystem.ENCOUNTER)
	assert_eq([Run.blood, Run.souls, Run.scrap], [100, 100, 100])


## Po wczytaniu zapisu w środku spotkania druk od razu ma wynik.
func test_reopened_after_the_decision() -> void:
	await _meet("wager", 100)
	GameAPI.decide({"id": "wager_accept"})
	tabs.close()
	await wait_process_frames(3)
	var s := tabs._screen as EncounterScreen
	assert_not_null(s.view.find_child("Stamp", true, false))
	assert_false(s.view.buttons.any(func(b: Control) -> bool: return b.visible))
