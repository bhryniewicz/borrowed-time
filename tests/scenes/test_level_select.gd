# Wybór poziomu (LevelSelectScreen): teczki i druki z klawiatury / pada, zamknięty Krąg i druk nie dają się otworzyć,
# przycisk zatwierdzenia trzyma prawy dolny róg także po zmianie kroku.
extends GutTest

const SCENE := preload("res://scenes/screens/level_select/level_select.tscn")


func before_each() -> void:
	Settings.set_value(&"reduce_motion", true)  # kroki od razu


func after_each() -> void:
	Settings.set_value(&"reduce_motion", false)


func _screen(args: Dictionary) -> LevelSelectScreen:
	var s: LevelSelectScreen = SCENE.instantiate()
	s.setup(args)
	add_child_autofree(s)
	return s


func _act(s: LevelSelectScreen, action: StringName) -> void:
	var e := InputEventAction.new()
	e.action = action
	e.pressed = true
	s._input(e)


func test_board_and_orders_by_actions() -> void:
	var s := _screen({"all_done": 1, "closed": [1]})
	watch_signals(s)
	assert_eq(s.cursor, 2, "wskaźnik na ostatnim otwartym Kręgu")
	_act(s, &"ui_down")
	assert_eq(s.cursor, 7)
	_act(s, &"ui_accept")
	assert_eq(s.circle, 0, "zamknięty Krąg nie otwiera się")
	_act(s, &"ui_up")
	_act(s, &"ui_accept")
	assert_eq(s.circle, 2)
	assert_eq(s.level, 2, "pierwszy niezamknięty poziom")
	_act(s, &"ui_right")
	assert_eq(s.level, 2, "zablokowany druk nie daje się wybrać")
	_act(s, &"ui_left")
	_act(s, &"ui_accept")
	assert_signal_emitted_with_parameters(s, "chosen", [1])
	_act(s, &"ui_cancel")
	assert_eq(s.circle, 0)
	assert_signal_not_emitted(s, "back_pressed")
	_act(s, &"ui_cancel")
	assert_signal_emitted(s, "back_pressed")


func test_stick_moves_once_per_push() -> void:
	var s := _screen({"circles_open": 1})
	for v: float in [0.7, 0.9, 1.0, 0.0, 0.8]:
		var e := InputEventJoypadMotion.new()
		e.axis = JOY_AXIS_LEFT_X
		e.axis_value = v
		s._input(e)
	assert_eq(s.cursor, 3)


func test_done_circles_have_three_stamps() -> void:
	var s := _screen({"all_done": 2})
	assert_eq(s.closed_levels(1).size(), 3)
	assert_eq(s.closed_levels(2).size(), 3)
	assert_eq(s.closed_levels(3).size(), 0)
	assert_not_null(s.case_card(2).find_child("Done", true, false))
	assert_null(s.case_card(3).find_child("Done", true, false))
	assert_false(s.case_card(4).open)


func test_begin_stays_in_corner() -> void:
	var s := _screen({"step": 2})
	await wait_process_frames(2)
	var want := s.get_viewport_rect().size.max(Vector2(1920, 1080)) - Vector2.ONE * LevelSelectScreen.MARGIN
	for a: StringName in [&"ui_cancel", &"ui_accept"]:
		_act(s, a)
		assert_almost_eq((s._begin.position + s._begin.size).distance_to(want), 0.0, 1.5)
