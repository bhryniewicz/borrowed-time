# Dźwignia automatu bojowego (`ui.battle_panel.lever`): wygląd z klucza, ta sama akcja w tym samym miejscu, poza walką
# i przy „old” zostaje wajcha z gałką.
extends GutTest

const FLOW := preload("res://tests/fixtures/phase_flow.gd")
const CELLAR := preload("res://scenes/cellar/cellar.tscn")
const POLL := 0.3

var _lever: ReelLever
var _view: BattleLever


func before_each() -> void:
	Settings.persist = false
	Settings.reduce_motion = true
	var cellar: Control = CELLAR.instantiate()
	add_child_autofree(cellar)
	_lever = cellar.find_child("Lever", true, false) as ReelLever
	_view = _lever.get_node(^"BattleLever") as BattleLever


func after_each() -> void:
	FLOW.stop()
	Settings.reduce_motion = false


func _fight(kind: String, panel := "a") -> void:
	FLOW.start({"phase.boss.mini_hp": 50, "ui.battle_panel.variant": panel, BattleLever.KEY: kind,
		"battle_reels.fuel": "souls"})
	assert_eq(_view.kind(), "old", "przed walką dawna wajcha")
	assert_true(FLOW.until(PhaseSystem.HORDE))
	await wait_seconds(POLL)


func _classic() -> bool:
	return (_lever.find_child("Knob", true, false) as Sprite2D).visible


func test_key_picks_the_look() -> void:
	for kind: String in ["a", "b"]:
		await _fight(kind)
		assert_eq(_view.kind(), kind)
		assert_false(_classic())
		FLOW.stop()
		_view.visible = false


func test_old_keeps_the_knob() -> void:
	await _fight("old")
	assert_eq(_view.kind(), "old")
	assert_true(_classic())


func test_other_panels_keep_the_knob() -> void:
	await _fight("a", "old")
	assert_eq(_view.kind(), "old")


func test_same_place_same_action() -> void:
	await _fight("a")
	assert_true(_lever._has_point(_lever.size * 0.5), "dawne miejsce klikania")
	assert_true(_lever._has_point(BattleLever.WHEEL_AT + Vector2(-42, 0) - _lever.position), "cały brzeg koła")
	Run.souls = 1000
	watch_signals(EventBus)
	assert_true(_lever.pull())
	assert_signal_emitted(EventBus, "battle_reels_spun")


## Autor 29.12.2026: w walce dźwignia bez dymka, także gdy brakuje Dusz; poza walką dymek z kosztem zostaje.
func test_no_tooltip_in_battle() -> void:
	FLOW.start()
	await wait_seconds(POLL)
	assert_ne(_lever.tooltip_text, "")
	FLOW.stop()
	for kind: String in ["a", "b"]:
		await _fight(kind)
		assert_eq(_lever.tooltip_text, "", kind)
		Run.souls = 0
		await wait_seconds(POLL)
		assert_eq(_lever.tooltip_text, "", kind)
		FLOW.stop()
		_view.visible = false


func test_no_ectoplasm_no_pull() -> void:
	await _fight("b")
	Run.souls = 0
	await wait_seconds(POLL)
	assert_false(_lever.pull())
	assert_eq(_view._power, 0.0, "cylinder pusty")
