extends GutTest

const EPS := 0.0001


func before_each() -> void:
	Hourglass.set_process(false)  # tylko reczne tiki w testach
	Hourglass._pauses.clear()
	Run.reset_life()
	Hourglass.start_life()
	watch_signals(Events)


func after_each() -> void:
	Hourglass._pauses.clear()
	Run.reset_life()
	Hourglass.start_life()
	Hourglass.set_process(true)


func _start() -> float:
	return Run.stat(&"start_sand")


func test_start_life_sets_start_sand() -> void:
	assert_almost_eq(Hourglass.sand, _start(), EPS)
	assert_false(Hourglass.is_life_over())
	assert_false(Hourglass.is_alarm())


func test_drain_is_delta_times_rate() -> void:
	var delta := 1.0 / 60.0
	for i in 120:
		Hourglass._process(delta)
	assert_almost_eq(Hourglass.sand, _start() - 120 * delta * Run.stat(&"sand_rate"), EPS)
	assert_signal_emit_count(Events, "sand_changed", 120)


func test_drain_uses_sand_rate_modifier() -> void:
	Run.add_modifier(&"test", &"sand_rate", 0.0, 2.0)
	Hourglass._process(1.0)
	assert_almost_eq(Hourglass.sand, _start() - 2.0 * Run.balance.sand_rate, EPS)


func test_pause_stops_drain() -> void:
	Hourglass.push_pause(&"test")
	Hourglass._process(5.0)
	assert_almost_eq(Hourglass.sand, _start(), EPS)
	assert_eq(Hourglass.effective_rate(), 0.0)
	Hourglass.pop_pause(&"test")
	Hourglass._process(1.0)
	assert_lt(Hourglass.sand, _start())


func test_pause_stack_needs_all_reasons() -> void:
	Hourglass.push_pause(&"build")
	Hourglass.push_pause(&"trial")
	Hourglass.pop_pause(&"build")
	Hourglass._process(3.0)
	assert_almost_eq(Hourglass.sand, _start(), EPS)
	Hourglass.pop_pause(&"trial")
	assert_signal_emit_count(Events, "pause_changed", 2)
	assert_eq(get_signal_parameters(Events, "pause_changed", 0), [true])
	assert_eq(get_signal_parameters(Events, "pause_changed", 1), [false])


func test_debug_pause_toggle() -> void:
	Hourglass.debug_toggle_pause()
	assert_true(Hourglass.has_pause(&"debug"))
	Hourglass.debug_toggle_pause()
	assert_false(Hourglass.is_paused())


func test_time_mult_scales_drain() -> void:
	Hourglass.add_time_mult(&"curse", 2.0)
	Hourglass._process(1.0)
	assert_almost_eq(Hourglass.sand, _start() - 2.0 * Run.stat(&"sand_rate"), EPS)


func test_time_mult_expires() -> void:
	Hourglass.add_time_mult(&"curse", 2.0, 1.5)
	Hourglass._process(1.0)
	assert_true(Hourglass.has_time_mult(&"curse"))
	Hourglass._process(1.0)
	assert_false(Hourglass.has_time_mult(&"curse"))
	var before := Hourglass.sand
	Hourglass._process(1.0)
	assert_almost_eq(before - Hourglass.sand, Run.stat(&"sand_rate"), EPS)


func test_time_mult_does_not_expire_in_pause() -> void:
	Hourglass.add_time_mult(&"curse", 2.0, 1.0)
	Hourglass.push_pause(&"test")
	Hourglass._process(5.0)
	assert_true(Hourglass.has_time_mult(&"curse"))
	Hourglass.pop_pause(&"test")


func test_time_mult_clamped_to_balance_range() -> void:
	Hourglass.add_time_mult(&"a", 100.0)
	assert_almost_eq(Hourglass.time_mult(), Run.stat(&"time_mult_max"), EPS)
	Hourglass.remove_time_mult(&"a")
	Hourglass.add_time_mult(&"b", 0.0)
	assert_almost_eq(Hourglass.time_mult(), Run.stat(&"time_mult_min"), EPS)


func test_time_mult_remaining_counts_down_without_pauses() -> void:
	Hourglass.add_time_mult(&"curse", 2.0, 20.0)
	assert_almost_eq(Hourglass.time_mult_remaining(&"curse"), 20.0, EPS)
	Hourglass._process(6.0)
	assert_almost_eq(Hourglass.time_mult_remaining(&"curse"), 14.0, EPS)
	Hourglass.push_pause(&"test")
	Hourglass._process(5.0)
	assert_almost_eq(Hourglass.time_mult_remaining(&"curse"), 14.0, EPS)
	Hourglass.pop_pause(&"test")


func test_time_mult_remaining_zero_for_unknown_and_unlimited() -> void:
	assert_almost_eq(Hourglass.time_mult_remaining(&"none"), 0.0, EPS)
	Hourglass.add_time_mult(&"perm", 2.0)
	assert_almost_eq(Hourglass.time_mult_remaining(&"perm"), 0.0, EPS)
	assert_true(Hourglass.has_unlimited_time_mult())
	assert_almost_eq(Hourglass.longest_time_mult_remaining(), 0.0, EPS)


func test_longest_time_mult_remaining_and_sources() -> void:
	Hourglass.add_time_mult(&"a", 2.0, 5.0)
	Hourglass.add_time_mult(&"b", 1.5, 12.0)
	Hourglass.add_time_mult(&"c", 0.5)
	assert_almost_eq(Hourglass.longest_time_mult_remaining(), 12.0, EPS)
	assert_eq(Hourglass.time_mult_sources(), [&"a", &"b", &"c"] as Array[StringName])
	var active := Hourglass.active_time_mults()
	assert_eq(active.size(), 3)
	assert_eq(active[1].source, &"b")
	assert_almost_eq(float(active[1].mult), 1.5, EPS)
	assert_almost_eq(float(active[1].remaining), 12.0, EPS)
	assert_almost_eq(float(active[2].remaining), 0.0, EPS)
	Hourglass._process(6.0)
	assert_false(Hourglass.has_time_mult(&"a"))
	assert_almost_eq(Hourglass.longest_time_mult_remaining(), 6.0, EPS)


func test_time_mult_changed_on_add_remove_expire_and_new_life() -> void:
	Hourglass.add_time_mult(&"curse", 2.0, 1.0)
	assert_signal_emit_count(Events, "time_mult_changed", 1)
	assert_signal_emitted_with_parameters(Events, "time_mult_changed", [2.0])
	Hourglass._process(0.5)
	assert_signal_emit_count(Events, "time_mult_changed", 1)
	Hourglass._process(0.6)
	assert_signal_emit_count(Events, "time_mult_changed", 2)
	assert_signal_emitted_with_parameters(Events, "time_mult_changed", [1.0])
	Hourglass.remove_time_mult(&"curse")  # juz wygasl – bez sygnalu
	assert_signal_emit_count(Events, "time_mult_changed", 2)
	Hourglass.add_time_mult(&"perm", 2.0)
	Hourglass.remove_time_mult(&"perm")
	assert_signal_emit_count(Events, "time_mult_changed", 4)
	Hourglass.add_time_mult(&"perm", 2.0)
	Hourglass.start_life()
	assert_signal_emit_count(Events, "time_mult_changed", 6)
	assert_signal_emitted_with_parameters(Events, "time_mult_changed", [1.0])
	Hourglass.start_life()  # pusty rejestr – bez sygnalu
	assert_signal_emit_count(Events, "time_mult_changed", 6)


func test_alarm_once_on_crossing_and_ended_on_return() -> void:
	var threshold := Run.stat(&"alarm_threshold")
	assert_true(Hourglass.spend_sand(_start() - threshold, &"test"))  # dokladnie na progu – bez alarmu
	assert_signal_emit_count(Events, "alarm_started", 0)
	Hourglass._process(0.5)
	Hourglass._process(0.5)
	Hourglass._process(0.5)
	assert_true(Hourglass.is_alarm())
	assert_signal_emit_count(Events, "alarm_started", 1)
	Hourglass.add_sand(threshold, &"test")
	assert_false(Hourglass.is_alarm())
	assert_signal_emit_count(Events, "alarm_ended", 1)
	assert_signal_emit_count(Events, "alarm_started", 1)


func test_debug_add_ends_alarm() -> void:
	Hourglass.spend_sand(_start() - 1.0, &"test")
	assert_true(Hourglass.is_alarm())
	Hourglass.debug_add(Run.stat(&"debug_sand_step"))
	assert_false(Hourglass.is_alarm())
	assert_signal_emit_count(Events, "alarm_ended", 1)


func test_life_ended_once_at_zero() -> void:
	Hourglass.spend_sand(_start() - 1.0, &"test")
	for i in 10:
		Hourglass._process(0.5)
	assert_eq(Hourglass.sand, 0.0)
	assert_true(Hourglass.is_life_over())
	assert_signal_emit_count(Events, "life_ended", 1)
	Hourglass.add_sand(10.0, &"test")  # po koncu zycia ignorowane
	assert_eq(Hourglass.sand, 0.0)
	assert_signal_emit_count(Events, "life_ended", 1)


func test_life_ended_immediately_when_spent_in_pause() -> void:
	Hourglass.push_pause(&"build")
	assert_true(Hourglass.spend_sand(Hourglass.sand, &"build"))
	assert_true(Hourglass.is_life_over())
	assert_signal_emit_count(Events, "life_ended", 1)
	Hourglass.pop_pause(&"build")


func test_debug_revive_resets_end_flag() -> void:
	Hourglass.debug_add(-Hourglass.sand - 1.0)
	assert_eq(Hourglass.sand, 0.0)
	assert_true(Hourglass.is_life_over())
	Hourglass.debug_add(Run.stat(&"debug_sand_step"))
	assert_false(Hourglass.is_life_over())
	assert_almost_eq(Hourglass.sand, Run.stat(&"debug_sand_step"), EPS)
	Hourglass.debug_add(-Hourglass.sand)
	assert_signal_emit_count(Events, "life_ended", 2)


func test_spend_sand_refuses_when_not_enough() -> void:
	assert_false(Hourglass.spend_sand(_start() + 1.0, &"test"))
	assert_almost_eq(Hourglass.sand, _start(), EPS)
	assert_false(Hourglass.spend_sand(-5.0, &"test"))
	assert_true(Hourglass.spend_sand(10.0, &"test"))
	assert_almost_eq(Hourglass.sand, _start() - 10.0, EPS)


func test_add_sand_negative_clamps_to_zero() -> void:
	Hourglass.add_sand(-_start() * 2.0, &"test")
	assert_eq(Hourglass.sand, 0.0)
	assert_signal_emit_count(Events, "life_ended", 1)


func test_current_life_is_lives_plus_one() -> void:
	var saved := Meta.lives
	Meta.lives = 3
	assert_eq(Run.current_life(), 4)
	assert_eq(Meta.current_life(), 4)
	Meta.lives = saved
