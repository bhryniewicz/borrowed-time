# Zasada przechodzenia dalej na trasie (autor 01.01.2027; ui.auto_advance, PlayWait, EncounterScreen): po wyborze, który
# kończy ekran, gra idzie dalej sama i dopiero po pokazaniu wyniku; gdzie wybór nie jest obowiązkowy – klik w pasek.
extends GutTest

const Flow := preload("res://tests/fixtures/phase_flow.gd")
const Route := preload("res://scripts/systems/floor_route.gd")
const MYSTERY := "phase.route.choice.mystery.weights"
const AUTO := "ui.auto_advance."
const MONEY := 900

var tabs: PanelTabs


func before_each() -> void:
	Settings.persist = false
	Settings.reduce_motion = true
	tabs = PanelTabs.new()
	add_child_autofree(tabs)


func after_each() -> void:
	tabs.close()
	Flow.stop()
	Settings.reduce_motion = false


## Ekran spotkania `kind`; czas liczy test, nie klatki.
func _meet(kind: String, over: Dictionary = {}, after: Array = []) -> EncounterScreen:
	var hidden := not kind in Route.OPEN
	var plan := [{"kind": "wave", "count": 1, "stops": [], "template": "standard"},
		{"kind": "wave", "count": 1, "stops": ["mystery" if hidden else kind] + after, "template": "standard"},
		{"kind": "wave", "count": 1, "stops": [], "template": "standard"},
		{"kind": "horde", "count": 1, "stops": [], "template": ""}]
	if hidden:
		over = over.merged({MYSTERY: {kind: 1, "standard": 0.000001}})
	Flow.start(over, [plan, plan])
	assert_true(Flow.until(PhaseSystem.CLEARED))
	for cur: StringName in [&"blood", &"souls", &"scrap"]:
		Run.set(cur, MONEY)
	for _i in 2:
		Run.survivors.brew(Run.survivors.spawn(1))
	Flow.go_on()
	await wait_process_frames(3)
	var s := tabs._screen as EncounterScreen
	s.set_process(false)
	return s


## Pierwszy dostępny wybór spotkania przez tę samą akcję co druk.
func _choose(s: EncounterScreen) -> void:
	for a in Run.phase.encounter.actions():
		if a["enabled"] and a["id"] != PhaseSystem.Encounter.ACTION_LEAVE:
			assert_false(s.decide(a["id"], a["params"]).is_empty())
			return


func _here() -> bool:
	return Run.phase.phase == PhaseSystem.ENCOUNTER


func _s(key: String) -> float:
	return float(DB.balance.get_value(AUTO + key))


func test_every_encounter_has_a_rule() -> void:
	assert_eq(PhaseSystem.PlayWait.validate(), [] as Array[String])
	DB.balance.override(AUTO + "stops.gift", {"required": true, "after": "zaraz"})
	assert_eq(PhaseSystem.PlayWait.validate().size(), 1)
	DB.reset_overrides()


func test_moves_on_alone_only_after_the_result_was_shown() -> void:
	for kind: String in EncounterScreen.VIEWS:
		var s := await _meet(kind, {"phase.route.encounters.contracts.terms.decree.weight": 0.0001})
		s._process(_s("delay_s") * 5.0)
		assert_true(_here(), kind + ": bez wyboru nic się samo nie dzieje")
		_choose(s)
		if Run.phase.encounter.waiting() != "":
			s._process(_s("delay_s") * 5.0)
			assert_true(_here(), "umowa czeka na Rozporządzenie")
			Flow.stop()
			continue
		s._process(_s("delay_s") * 0.9)
		assert_true(_here(), kind + ": wynik stoi na ekranie")
		s._process(_s("delay_s") * 0.2)
		assert_false(_here(), kind + ": gra poszła dalej sama")
		Flow.stop()


func test_result_waits_for_the_menu_and_animation() -> void:
	var s := await _meet("wager")
	s.view.buttons[0].press()
	assert_true(s.view.busy())
	s._process(_s("delay_s") * 5.0)
	assert_true(_here(), "moneta jeszcze leci")
	s.view.coin.finished.emit()
	s._process(_s("delay_s") * 0.9)
	GameAPI.decide({"id": "open_menu"})
	s._process(_s("delay_s") * 5.0)
	assert_true(_here())
	GameAPI.decide({"id": "resume"})
	await wait_process_frames(2)
	s._process(_s("delay_s") * 0.9)
	assert_true(_here(), "po menu wynik widać od nowa")
	s._process(_s("delay_s") * 0.2)
	assert_false(_here())


func test_enter_hurries_but_not_over_the_stamp() -> void:
	var s := await _meet("gift")
	var enter := InputEventAction.new()
	enter.action = &"ui_accept"
	enter.pressed = true
	_choose(s)
	s._process(_s("skip_after_s") * 0.5)
	assert_false(s._hurries(enter), "stempel jeszcze spada")
	s._process(_s("skip_after_s"))
	assert_true(s._hurries(enter))
	s._input(enter)
	assert_false(_here())


## Przystanek na pasku i napis o nim: tylko gdy trzeba kliknąć.
func test_route_bar_asks_for_a_click_only_when_needed() -> void:
	for kind: String in ["gift", "crystal"]:
		var must := kind == "gift"
		var s := await _meet(kind)
		var stop: Control = s.get_node("RouteStop")
		for done: bool in [false, true]:
			if done:
				_choose(s)
			s._process(0.0)
			stop._process(0.0)
			assert_eq(stop.bar.gate.locked, must and not done, kind)
			assert_eq(stop.hint.visible, not must and not done, kind)
		Flow.stop()


func test_click_rule_from_data_keeps_the_screen() -> void:
	var s := await _meet("gift", {AUTO + "stops.gift": {"required": false, "after": "click"}})
	assert_true(Run.phase.play.needs_click())
	_choose(s)
	s._process(_s("delay_s") * 5.0)
	assert_true(_here(), "czeka na klik")
	s.get_node("RouteStop").bar.gate.emit_signal(&"pressed")
	assert_false(_here())


## Po spotkaniu stoi wybór drzwi: samo przejście trafia od razu na niego.
func test_moves_straight_to_the_room_choice() -> void:
	var s := await _meet("gift", {}, ["choice"])
	_choose(s)
	s._process(_s("delay_s") * 1.1)
	assert_eq(Run.phase.phase, PhaseSystem.CHOICE)


## Logika bez zmian: boty wychodzą leave_encounter także przed obowiązkowym wyborem. Licznik napisu rośnie tylko
## po wyjściu klikiem.
func test_leaving_stays_legal_for_bots() -> void:
	for kind: String in ["regroup", "crystal"]:
		await _meet(kind)
		assert_true(Flow.act(PhaseSystem.Encounter.ACTION_LEAVE), kind)
		assert_eq(Meta.full_stops, int(kind == "crystal"))
		Flow.stop()
