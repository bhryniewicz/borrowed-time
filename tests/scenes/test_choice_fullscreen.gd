# Wspólny wybór na cały ekran (makieta ChoiceFullscreen, 24.12.2026): pod nakładką nic nie działa – ani mysz, ani
# klawisze, ani pad (automat, zakładki, menu); wybór to klik w druk; ekran zasłania też prawy panel.
extends GutTest

const MAIN := preload("res://scenes/main/main.tscn")
const SAMPLES := preload("res://tests/fixtures/choice_samples.gd")

var _main: Node
var _screen: ChoiceFullscreen


func before_each() -> void:
	EventBus.disable_log()
	Save.enabled = false
	Meta.reset()
	Settings.reduce_motion = true
	_main = MAIN.instantiate()
	add_child_autofree(_main)
	GameAPI.start_life({"seed": 5})
	await wait_process_frames(3)
	var layer := CanvasLayer.new()
	layer.layer = 50
	add_child_autofree(layer)
	_screen = ChoiceFullscreen.new()
	layer.add_child(_screen)


func after_each() -> void:
	Settings.reduce_motion = false
	GameAPI.end_life(&"test")
	Meta.reset()


func _lever() -> ReelLever:
	return _main.find_children("*", "ReelLever", true, false)[0] as ReelLever


func _click(p: Vector2) -> void:
	var m := InputEventMouseMotion.new()
	m.position = p
	m.global_position = p
	get_viewport().push_input(m, true)
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = p
		e.global_position = p
		e.pressed = down
		get_viewport().push_input(e, true)


func _key(code: Key) -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = down
		get_viewport().push_input(e, true)


func _pad(b: JoyButton) -> void:
	for down: bool in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = b
		e.pressed = down
		get_viewport().push_input(e, true)


func test_covers_whole_screen_and_blocks_input() -> void:
	var lever := _lever()
	var at := lever.get_global_transform_with_canvas() * (lever.size * 0.5)
	for kind: String in SAMPLES.KINDS:
		_screen.open(SAMPLES.head(kind, false), SAMPLES.offers(kind))
		assert_eq(_screen.size, _screen.get_viewport_rect().size, "przyciemnienie na całym ekranie")
		assert_eq(_screen.mouse_filter, Control.MOUSE_FILTER_STOP)
		var before := JSON.stringify(Run.snapshot()["reels"])
		_click(at)
		for k: Key in [KEY_SPACE, KEY_ESCAPE, KEY_TAB, KEY_M]:
			_key(k)
		for b: JoyButton in [JOY_BUTTON_START, JOY_BUTTON_B, JOY_BUTTON_X]:
			_pad(b)
		assert_false(lever.busy, "%s: wajcha nie rusza" % kind)
		assert_eq(JSON.stringify(Run.snapshot()["reels"]), before, "%s: automat nietknięty" % kind)
		assert_false(get_tree().paused)
		assert_true(_screen.visible, "wybór dalej na ekranie")


## Kontrola: bez nakładki ta sama Spacja i ten sam klik ruszają automat – próba blokady coś znaczy.
func test_same_input_works_without_overlay() -> void:
	var before := JSON.stringify(Run.snapshot()["reels"])
	_key(KEY_SPACE)
	await wait_process_frames(4)
	assert_ne(JSON.stringify(Run.snapshot()["reels"]), before, "Spacja ciągnie wajchę, gdy nakładki nie ma")


func test_click_anywhere_picks() -> void:
	watch_signals(_screen)
	for k: Vector2 in [Vector2(0.1, 0.05), Vector2(0.5, 0.5), Vector2(0.9, 0.95)]:
		_screen.open(SAMPLES.head("perk", false), SAMPLES.offers("perk"))
		await wait_process_frames(2)
		var f := _screen.forms()[1]
		f.point(true, false)
		assert_true(f._field.visible)
		assert_false(f._print.visible, "wskazanie nie pokazuje pieczątki")
		_click(f.get_global_transform_with_canvas() * (f.size * k))
		assert_true(f._print.visible, "odcisk po kliknięciu")
		assert_signal_emitted_with_parameters(_screen, "picked", [1])
		await wait_for_signal(_screen.closed, 3.0)
		assert_false(_screen.visible)


func test_two_forms_and_number_keys() -> void:
	watch_signals(_screen)
	_screen.open(SAMPLES.head("pietro", true), SAMPLES.offers("pietro").slice(0, 2))
	assert_eq(_screen.forms().size(), 2)
	_key(KEY_3)
	assert_signal_not_emitted(_screen, "picked")
	_key(KEY_2)
	assert_signal_emitted_with_parameters(_screen, "picked", [1])
