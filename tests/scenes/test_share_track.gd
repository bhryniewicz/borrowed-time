# Ekran „kurs udziałów” (propozycja, 23.12.2026): stan karteczek, animacja wejścia i jej pominięcie, przewijanie,
# kompletność przykładowych danych. Ekran nie jest podpięty do gry.
extends GutTest

const SCREEN := preload("res://scenes/screens/share_track/share_track.tscn")
const SAMPLE := preload("res://tests/fixtures/share_track_sample.gd")

var _motion := false


func before_each() -> void:
	_motion = Settings.reduce_motion
	Settings.reduce_motion = false


func after_each() -> void:
	Settings.reduce_motion = _motion


func _open(shares: int, seen: int) -> ShareTrackScreen:
	var s := SCREEN.instantiate() as ShareTrackScreen
	s.setup({"shares": shares, "seen": seen, "track": SAMPLE.make()})
	add_child_autofree(s)
	return s


func _press(s: ShareTrackScreen, action: StringName) -> void:
	var e := InputEventAction.new()
	e.action = action
	e.pressed = true
	s._unhandled_input(e)


func test_sample_uses_real_icons_and_texts() -> void:
	var last := 0
	for it: Dictionary in SAMPLE.make():
		assert_true(UiAssets.has_file(StringName(str(it["icon"]))), "ikona %s" % it["icon"])
		for key: String in [it["name_key"], it["desc_key"], "UI_SHARES_KIND_" + str(it["kind"]).to_upper()]:
			assert_ne(tr(key), key, "brak tekstu %s" % key)
		assert_gt(int(it["at"]), last, "progi rosną")
		last = int(it["at"])


func test_states_follow_thresholds() -> void:
	var s := _open(50, 50)
	assert_false(s.playing())
	assert_eq(s.note(3).state, ShareTrackNote.State.DONE, "próg równy udziałom = osiągnięty")
	assert_eq(s.note(4).state, ShareTrackNote.State.NEXT)
	assert_eq(s.note(6).state, ShareTrackNote.State.NEAR)
	assert_eq(s.note(7).state, ShareTrackNote.State.HIDDEN)


func test_every_threshold_is_exact() -> void:
	var chart := ShareTrackChart.new()
	var at: Array[int] = []
	for it: Dictionary in SAMPLE.make():
		at.append(int(it["at"]))
	chart.setup(at)
	autofree(chart)
	for i in at.size():
		assert_eq(chart.index_at(chart.x_of(at[i])), i, "próg %d" % at[i])
		assert_eq(chart.index_at(chart.x_of(at[i] - 1)), i - 1, "tuż przed progiem %d" % at[i])
		assert_lt(chart.mile(i).y, chart.mile(i - 1).y, "kamień %d wyżej niż poprzedni" % i)


func test_enter_draws_from_seen_and_can_be_skipped() -> void:
	var s := _open(225, 50)
	watch_signals(s)
	assert_true(s.playing())
	assert_eq(s.note(5).state, ShareTrackNote.State.NEAR, "start od ostatnio widzianego")
	_press(s, &"ui_accept")
	assert_false(s.playing())
	assert_eq(s.note(8).state, ShareTrackNote.State.DONE)
	assert_signal_emitted_with_parameters(s, "caught_up", [225])


func test_reduced_motion_shows_final_state_at_once() -> void:
	Settings.reduce_motion = true
	var s := _open(225, 50)
	assert_false(s.playing())
	assert_eq(s.note(8).state, ShareTrackNote.State.DONE)


func test_keys_walk_notes_and_cancel_goes_back() -> void:
	var s := _open(50, 50)
	watch_signals(s)
	_press(s, &"ui_right")
	assert_eq(s.picked, 4, "pierwszy klawisz wskazuje następny próg")
	_press(s, &"ui_right")
	assert_eq(s.picked, 5)
	_press(s, &"ui_home")
	assert_eq(s.picked, 0)
	_press(s, &"ui_left")
	assert_eq(s.picked, 0)
	_press(s, &"ui_cancel")
	assert_signal_emitted(s, "back_pressed")


func test_beyond_last_threshold() -> void:
	var s := _open(9999, 9999)
	assert_eq(s.note(27).state, ShareTrackNote.State.DONE)
	assert_eq((s.find_child("ToNext", true, false) as Label).text, tr("UI_SHARES_ALL"))
	assert_eq((s.find_child("Number", true, false) as Label).text, "9 999")


func _mouse(s: ShareTrackScreen, e: InputEventMouse, at: Vector2) -> void:
	e.position = at
	e.global_position = at
	s.get_viewport().push_input(e, true)


func test_mouse_hover_wheel_and_drag() -> void:
	Settings.reduce_motion = true  # kamera od razu w celu
	var s := _open(225, 225)
	await wait_process_frames(3)
	var at := s.note(9).get_global_rect().get_center()
	_mouse(s, InputEventMouseMotion.new(), at)
	assert_eq(s.picked, 9, "wskazanie karteczki")
	var x := s.note(9).global_position.x
	var wheel := InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
	wheel.pressed = true
	_mouse(s, wheel, at)
	await wait_process_frames(3)
	assert_almost_eq(s.note(9).global_position.x, x - ShareTrackScreen.WHEEL_PX, 1.0, "kółko nad karteczką przewija")
	x = s.note(9).global_position.x
	var grab := InputEventMouseButton.new()
	grab.button_index = MOUSE_BUTTON_LEFT
	grab.pressed = true
	_mouse(s, grab, Vector2(700, 860))
	var pull := InputEventMouseMotion.new()
	pull.relative = Vector2(120, 0)
	pull.button_mask = MOUSE_BUTTON_MASK_LEFT
	_mouse(s, pull, Vector2(820, 860))
	await wait_process_frames(3)
	assert_almost_eq(s.note(9).global_position.x, x + 120.0, 1.0, "arkusz idzie za ręką")
	var drop := InputEventMouseButton.new()
	drop.button_index = MOUSE_BUTTON_LEFT
	_mouse(s, drop, Vector2(820, 860))
