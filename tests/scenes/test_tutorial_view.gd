# Samouczek na ekranie (scripts/ui/tutorial): pytanie, odebranie rozmowy, wskazanie celu ręką i obrysem, ptaszek po
# czynności, pominięcie. Prawdziwa gra (main.tscn); decyzje klikane przyciskami okna albo przez GameAPI.
extends GutTest

const MAIN := preload("res://scenes/main/main.tscn")
const FLOW := preload("res://tests/fixtures/flow.gd")
const VIEWS := preload("res://scripts/ui/tutorial/call_screen.gd").View
const MODES := preload("res://scripts/ui/tutorial/live_window.gd").Mode
const WAIT := 400

var _main: Node
var _hub: Node


func before_each() -> void:
	GameAPI.end_life(&"test")
	FLOW.reset_between()
	Settings.persist = false
	Settings.reduce_motion = true
	Meta.reset()
	MainMenuScreen.skip_intro = true
	_main = MAIN.instantiate()
	add_child_autofree(_main)
	await wait_process_frames(2)
	_hub = get_tree().get_first_node_in_group(&"tutorial_hub")


func after_each() -> void:
	GameAPI.end_life(&"test")
	Run.tutorial.reset()
	GameAPI.main_menu_open = false
	GameAPI.menu_open = false
	Hourglass.reset()
	FLOW.reset_between()
	Settings.reduce_motion = false
	Meta.reset()


func _act(id: StringName) -> bool:
	for a: Dictionary in GameAPI.available_actions():
		if a["id"] == id and bool(a["enabled"]):
			return bool(GameAPI.decide({"id": id, "params": a.get("params", {})})["ok"])
	return false


func _until(ready_now: Callable) -> bool:
	for i in WAIT:
		if ready_now.call():
			return true
		await wait_process_frames(1)
	return false


func _shows(step: String) -> bool:
	return _hub.live.mode == MODES.FULL and _hub._sig.begins_with(step + "|")


## Od menu do pokazanego kroku `clock`.
func _to_job() -> void:
	_act(&"next_life")
	_act(&"tutorial_start")
	_act(&"tutorial_answer_call")
	_act(&"tutorial_next")
	assert_true(await _until(_shows.bind("clock")), "notatka w zleceniu")


func test_question_only_first_time() -> void:
	_act(&"next_life")
	await wait_process_frames(2)
	assert_eq(_hub.call_screen.view, VIEWS.ASK)
	_hub.call_screen.answered.emit(false)
	await wait_process_frames(3)
	assert_eq(_hub.call_screen.view, VIEWS.NONE)
	assert_true(Meta.tutorial_asked)
	assert_eq(GameAPI.between_screen, GameAPI.SCREEN_CHARACTER_SELECT)


func test_answering_the_call() -> void:
	_act(&"next_life")
	await wait_process_frames(2)
	_hub.call_screen.answered.emit(true)
	await wait_process_frames(2)
	assert_eq(_hub.call_screen.view, VIEWS.RING)
	_hub.call_screen.buttons[0].press()
	await wait_process_frames(2)
	assert_eq(_hub.call_screen.view, VIEWS.CALL)
	assert_eq(_hub.call_screen.bubble._text, tr("TUT_HELLO"))
	_hub.call_screen.bubble.next.press()
	await wait_process_frames(2)
	assert_true(Run.is_alive)


func test_hand_points_at_lever_and_action_ticks() -> void:
	await _to_job()
	assert_true(_hub.live.bubble.next.visible, "krok do przeczytania ma DALEJ")
	_hub.live.bubble.next.press()
	assert_true(await _until(_shows.bind("lever")))
	var lever: Rect2 = _hub.targets.panel.lever().get_global_rect()
	assert_eq(_hub.mark.rects.size(), 1)
	assert_true(_hub.mark.rects[0].intersects(lever), "obrys na wajsze")
	await wait_process_frames(2)
	assert_true(_hub.mark.hand.out > 0.0)
	assert_true(lever.grow(60.0).has_point(_hub.mark.hand.tip), "palec przy wajsze")
	assert_false(lever.grow(-10.0).has_point(_hub.mark.hand.tip), "palec nie zaslania wajchy")
	assert_eq(_hub.mark.mouse_filter, Control.MOUSE_FILTER_IGNORE)
	assert_eq(_hub.mark.hand.mouse_filter, Control.MOUSE_FILTER_IGNORE)
	assert_false(_hub.live.bubble.next.visible)
	assert_true(_hub.live.bubble.has_task())
	assert_true(_act(&"pull_lever"))
	assert_true(_hub.live.bubble.ticked, "ptaszek po czynnosci")
	assert_true(_shows("lever"), "najpierw ptaszek, potem nastepna kwestia")


func test_every_highlight_has_a_place() -> void:
	for d: Dictionary in Run.TutorialSystem.steps() + Run.TutorialSystem.asides():
		for n: String in d.get("highlight", []):
			assert_true(n in _hub.TARGETS.SCREENS or n == "permits" or _hub.targets._map().has(n), n)


func test_skip_leaves_nothing_on_screen() -> void:
	await _to_job()
	_hub.live.bubble.skip.press()
	await wait_process_frames(2)
	assert_false(Run.tutorial.active)
	assert_false(_hub.mark.visible)
	assert_false(_hub.live.bubble.skip.visible, "pozegnanie bez przyciskow")
	assert_false(Hourglass.is_paused_by(Hourglass.PAUSE_TUTORIAL))
	assert_true(Run.is_alive, "gra trwa dalej")


func test_mini_window_keeps_skip() -> void:
	await _to_job()
	_hub.live.mini(Rect2(0, 0, 1400, 1080), [])
	var link: Control = _hub.live._mini.get_node(^"Skip")
	assert_true(link.is_visible_in_tree())
	link.press()
	assert_false(Run.tutorial.active)


## Ocaleni bez wolnego naczynia (kilka linii naraz) nie zamykają zakładek – krok build musi dać się zrobić.
func test_stuck_survivors_leave_tabs_open() -> void:
	await _to_job()
	Run.reels.survivor_pending = 2
	assert_eq(PanelTabs.blocked(), "reels", "jest wolne naczynie – najpierw wybor")
	assert_true(bool(Run.reels.pick_survivor("alembic")["ok"]))
	assert_false(Run.reels.survivor_waiting())
	assert_eq(PanelTabs.blocked(), "")
