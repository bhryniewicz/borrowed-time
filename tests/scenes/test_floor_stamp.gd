# Koniec piętra: druk perka i „Co dalej?” dostają odcisk stempla, zanim zapadnie decyzja i ruszy plansza piętra.
extends GutTest

const FLOW := preload("res://tests/fixtures/phase_flow.gd")
const CELLAR := preload("res://scenes/cellar/cellar.tscn")
const HUB := preload("res://scripts/ui/transitions/_hub.gd")

var _hud: PhaseHud
var _hub: HUB


func before_each() -> void:
	Settings.persist = false
	Settings.reduce_motion = false
	var cellar := CELLAR.instantiate()
	add_child_autofree(cellar)
	_hud = cellar.find_child("PhaseHud", true, false) as PhaseHud
	_hub = cellar.find_child("Transitions", true, false) as HUB


func after_each() -> void:
	FLOW.stop()
	Settings.reduce_motion = false


## Klik w druk `i`; do uderzenia stempla nic się nie dzieje, potem odcisk stoi co najmniej pół sekundy.
func _click_and_watch(s: ChoiceFullscreen, i: int, phase: StringName) -> void:
	assert_true(await wait_until(func() -> bool: return s.state == ChoiceFullscreen.St.OPEN, 10.0))
	var f := s.forms()[posmod(i, s.forms().size())]
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	f._gui_input(e)
	assert_true(f._tool.visible, "stempel spada")
	assert_false(f._print.visible, "odcisk dopiero po uderzeniu")
	assert_true(await wait_until(func() -> bool: return f._print.is_visible_in_tree(), 2.0), "odcisk na druku")
	assert_eq(Run.phase.phase, phase, "decyzja czeka na stempel")
	assert_gte(ChoiceFullscreen.REST_S, 0.5, "odcisk widać przed przejściem")
	await wait_seconds(0.4)
	assert_true(f._print.is_visible_in_tree())
	assert_eq(Run.phase.phase, phase)
	assert_false(_hub.title.active(), "plansza dopiero po stemplu")
	await wait_for_signal(s.closed, 4.0)


func test_way_down_is_stamped_before_the_floor_title() -> void:
	FLOW.start({"phase.transitions.floor.pauses_sand": true})
	assert_true(FLOW.until(PhaseSystem.OFFER))
	await _click_and_watch(_hud.offer.screen, -1, PhaseSystem.OFFER)
	assert_eq(Run.phase.depth, 2)
	assert_true(_hub.title.active(), "po stemplu plansza piętra 2")


func test_perk_is_stamped_before_the_pick() -> void:
	FLOW.start({"phase.reward.choices": 3})
	assert_true(FLOW.until(PhaseSystem.REWARD))
	await wait_process_frames(2)
	var id: StringName = Run.phase.reward.choices[1]
	await _click_and_watch(_hud.offer.reward, 1, PhaseSystem.REWARD)
	assert_true(Run.perks.has(id))
	assert_eq(Run.phase.phase, PhaseSystem.OFFER)
