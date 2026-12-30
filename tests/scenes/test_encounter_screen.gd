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


func test_crystal_trade() -> void:
	var s := await _meet("crystal")
	var offers: Array = _met()["data"]["offers"]
	assert_eq(s.view.buttons.size(), offers.size())
	s.view.buttons[1].pressed.emit()
	assert_eq(_met()["result"], offers[1])
	assert_eq(int(Run.crystals[StringName(str(offers[1]["crystal"]))]), 1)
	assert_false(s.view.buttons.any(func(b: Control) -> bool: return b.visible), "jedna wymiana")


func test_crystal_trade_says_why_not() -> void:
	var s := await _meet("crystal", POOR)
	for b: PlaqueButton in s.view.buttons:
		assert_true(b.disabled)
	assert_string_contains(_texts(s), tr("WHY_NO_CURRENCY"))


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
