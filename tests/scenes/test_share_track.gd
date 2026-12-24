# Ekran „kurs udziałów” (propozycja, 23.12.2026): stan karteczek, animacja wejścia i jej pominięcie, przewijanie,
# kompletność przykładowych danych. Ekran nie jest podpięty do gry.
extends GutTest

const SCREEN := preload("res://scenes/screens/share_track/share_track.tscn")
const OLD := preload("res://scenes/screens/share_track/share_track_v1.tscn")
const SAMPLE := preload("res://tests/fixtures/share_track_sample.gd")

var _motion := false


func before_each() -> void:
	_motion = Settings.reduce_motion
	Settings.reduce_motion = false


func after_each() -> void:
	Settings.reduce_motion = _motion


func _open(shares: int, seen: int, variant := "a") -> ShareTrackScreen:
	var s := SCREEN.instantiate() as ShareTrackScreen
	s.setup({"shares": shares, "seen": seen, "track": SAMPLE.make(), "variant": variant})
	add_child_autofree(s)
	return s


func _press(s: ShareTrackScreen, action: StringName) -> void:
	var e := InputEventAction.new()
	e.action = action
	e.pressed = true
	s._unhandled_input(e)


func test_sample_uses_real_icons_and_texts() -> void:
	var last := 0
	var seen := 0
	for l: Dictionary in SAMPLE.make():
		assert_gt(int(l["at"]), last, "progi rosną")
		last = int(l["at"])
		for it: Dictionary in l["items"]:
			seen += 1
			assert_true(UiAssets.has_file(StringName(str(it["icon"]))), "ikona %s" % it["icon"])
			for key: String in [it["name_key"], it["desc_key"], "UI_SHARES_KIND_" + str(it["kind"]).to_upper()]:
				assert_ne(tr(key), key, "brak tekstu %s" % key)
	assert_eq(seen, SAMPLE.make_flat().size(), "każda rzecz jest na torze raz")


func test_states_follow_thresholds() -> void:
	var s := _open(50, 50)
	assert_false(s.playing())
	assert_eq(s.note(3).state, ShareTrackNote.State.DONE, "próg równy udziałom = osiągnięty")
	for i: int in [4, 5, 6]:
		assert_eq(s.note(i).state, ShareTrackNote.State.NEXT, "cały następny próg, rzecz %d" % i)
	assert_eq(s.note(7).state, ShareTrackNote.State.FAR)


func test_every_threshold_is_exact() -> void:
	var s := _open(0, 0)
	var chart := s._chart
	for i in chart.thresholds.size():
		var at := chart.thresholds[i]
		assert_eq(chart.level_at(chart.x_of(at)), i, "próg %d" % at)
		assert_eq(chart.level_at(chart.x_of(at - 1)), i - 1, "tuż przed progiem %d" % at)
	for k in chart.stones.size():
		assert_eq(chart.stone_at(chart.mile(k).x), k)
		assert_lt(chart.mile(k).y, chart.mile(k - 1).y, "kamień %d wyżej niż poprzedni" % k)


func test_groups_share_one_point_and_do_not_overlap() -> void:
	var s := _open(0, 0)
	for i in range(1, s._items.size()):
		var gap := s.note(i).position.x - s.note(i - 1).position.x
		if s._stone[i] == s._stone[i - 1]:
			assert_almost_eq(gap, ShareTrackChart.NOTE_PITCH, 0.01, "karteczki jednego progu obok siebie")
		else:
			assert_gt(gap, ShareTrackNote.SIZE.x, "grupy się nie nakładają (%d)" % i)


func test_line_only_goes_up() -> void:
	var chart := _open(0, 0)._chart
	var x := ShareTrackChart.START_X
	var falls := 0
	while x + ShareTrackChart.DX <= chart.end_x() - ShareTrackChart.DX:
		falls += int(chart.point_at(x + ShareTrackChart.DX).y >= chart.point_at(x).y)
		x += ShareTrackChart.DX
	assert_eq(falls, 0, "kurs nigdy nie spada ani nie stoi")


func test_line_and_notes_stay_on_paper() -> void:
	Settings.reduce_motion = true  # kamera od razu w celu
	for variant: String in ["a", "b"]:
		var s := _open(9999, 9999, variant)
		for u: float in [0.0, 0.25, 0.5, 0.75, 1.0]:
			s.scroll_unit(u)
			s._process(0.1)
			var field := s._field.get_global_rect()
			for i in s._items.size():
				var p := s._world.global_position + s._chart.mile(s._stone[i])
				if p.x < field.position.x or p.x > field.end.x:
					continue
				assert_between(p.y, field.position.y, field.end.y, "linia w polu: %s, kadr %s, kamień %d" % [variant, u, i])
				assert_gt(s.note(i).global_position.y, field.position.y, "karteczka w polu: %s, %s, %d" % [variant, u, i])


func test_enter_draws_from_seen_and_can_be_skipped() -> void:
	var s := _open(225, 50)
	watch_signals(s)
	assert_true(s.playing())
	assert_eq(s.note(5).state, ShareTrackNote.State.NEXT, "start od ostatnio widzianego")
	_press(s, &"ui_accept")
	assert_false(s.playing())
	assert_eq(s.note(9).state, ShareTrackNote.State.DONE)
	assert_signal_emitted_with_parameters(s, "caught_up", [225])


func test_reduced_motion_shows_final_state_at_once() -> void:
	Settings.reduce_motion = true
	var s := _open(225, 50)
	assert_false(s.playing())
	assert_eq(s.note(9).state, ShareTrackNote.State.DONE)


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
	assert_null(_open(9999, 9999).find_child("Number", true, false), "druk na cały ekran nie pokazuje liczby udziałów")
	var s := _open(9999, 9999, "b")
	assert_eq(s.note(s._items.size() - 1).state, ShareTrackNote.State.DONE)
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
	assert_almost_eq(s.note(9).global_position.x, x + 120.0, 1.0, "papier idzie za ręką")
	var drop := InputEventMouseButton.new()
	drop.button_index = MOUSE_BUTTON_LEFT
	_mouse(s, drop, Vector2(820, 860))


func test_old_layout_still_opens() -> void:
	var s := OLD.instantiate() as ShareTrackScreenV1
	s.setup({"shares": 225, "track": SAMPLE.make_flat()})
	add_child_autofree(s)
	assert_eq(s.note(8).state, ShareTrackNoteV1.State.DONE)
