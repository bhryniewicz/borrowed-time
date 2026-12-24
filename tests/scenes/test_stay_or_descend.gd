# Projekt ekranu „zostaję czy schodzę” (StayScreen): oba układy, stempel daje właściwą decyzję, przy wyczyszczonym
# piętrze zostać się nie da, a ostatnia okazja ma swój odcisk.
extends GutTest


func _data(chance: StringName) -> Dictionary:
	return {"floor_no": 1, "floor_name": "A", "floor_photo": "level_photo_8_2", "wave": 4, "waves": 7,
		"time_left": 160.0, "time_total": 360.0, "chance": chance,
		"next_wave": {"count": 14, "blood": 120, "soul": 45, "scrap": 30, "crystal": 25},
		"have": {"blood": 340, "soul": 85, "scrap": 120, "crystal": 3},
		"next": {"no": 2, "name": "B", "photo": "level_photo_6_2", "rule": "C", "time_min": 240.0, "time_max": 420.0}}


func _open(variant: StringName, chance: StringName) -> StayScreen:
	var s := StayScreen.new()
	s.variant = variant
	add_child_autofree(s)
	watch_signals(s)
	s.ask(_data(chance))
	await wait_until(func() -> bool: return s.state == ChoiceFullscreen.St.OPEN, 3.0)
	return s


func test_each_variant_reports_the_stamped_option() -> void:
	for v: StringName in [&"a", &"b"]:
		for i in 2:
			var s := await _open(v, &"open")
			assert_eq(s.forms().size(), 2, "dwa wybory: " + v)
			s.pick(i)
			await wait_for_signal(s.closed, 4.0)
			assert_signal_emitted_with_parameters(s, "decided", [StayScreen.OPTIONS[i]])
			assert_signal_emit_count(s, "decided", 1)
			assert_false(s.visible)


func test_keyboard() -> void:
	var s := await _open(&"a", &"open")
	for action: StringName in [&"ui_right", &"ui_right", &"ui_accept"]:
		var e := InputEventAction.new()
		e.action = action
		e.pressed = true
		s._input(e)
	await wait_for_signal(s.decided, 2.0)
	assert_signal_emitted_with_parameters(s, "decided", [&"descend"])


func test_cleared_floor_leaves_only_the_way_down() -> void:
	for v: StringName in [&"a", &"b"]:
		var s := await _open(v, &"cleared")
		assert_false(s.forms()[0].available())
		s.pick(0)
		await wait_seconds(0.4)
		assert_signal_not_emitted(s, "decided")
		s._step_cursor(1)
		assert_eq(s._cursor, 1, "strzałka omija zostanie")
		s.pick(1)
		await wait_for_signal(s.decided, 2.0)
		assert_signal_emitted_with_parameters(s, "decided", [&"descend"])


func test_last_chance_mark() -> void:
	for v: StringName in [&"a", &"b"]:
		for chance: StringName in [&"open", &"last", &"cleared"]:
			var s := await _open(v, chance)
			assert_eq(s.find_children("LastMark", "", true, false).size(), int(chance == &"last"), v + " " + chance)
