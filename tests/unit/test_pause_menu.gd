extends GutTest
# Q-065 (M9): menu pauzy w zyciu – intencje GameFlow.open_pause_menu / close_pause_menu, pauza &"menu".

const M5 := preload("res://tests/fixtures/m5_world.gd")
const M9 := preload("res://tests/fixtures/m9.gd")

var gf: Node


func before_each() -> void:
	gf = M9.flow(self)
	M5.reset()
	gf.close_pause_menu()
	watch_signals(Events)


func after_each() -> void:
	gf.close_pause_menu()
	M5.restore()


func _menu_pauses() -> int:
	return Hourglass._pauses.count(&"menu")


func test_open_pushes_menu_pause_and_stops_sand() -> void:
	assert_true(gf.open_pause_menu())
	assert_true(gf.is_pause_menu_open())
	assert_true(Hourglass.has_pause(&"menu"))
	assert_signal_emitted_with_parameters(Events, "pause_menu_toggled", [true])
	var s := Hourglass.sand
	Hourglass._process(10.0)
	assert_eq(Hourglass.sand, s, "piasek stoi w menu pauzy")


func test_close_pops_pause_and_sand_flows() -> void:
	gf.open_pause_menu()
	gf.close_pause_menu()
	assert_false(gf.is_pause_menu_open())
	assert_false(Hourglass.has_pause(&"menu"))
	assert_signal_emitted_with_parameters(Events, "pause_menu_toggled", [false])
	var s := Hourglass.sand
	Hourglass._process(1.0)
	assert_lt(Hourglass.sand, s)


func test_double_open_single_pause() -> void:
	assert_true(gf.open_pause_menu())
	assert_true(gf.open_pause_menu())
	assert_eq(_menu_pauses(), 1)
	assert_signal_emit_count(Events, "pause_menu_toggled", 1)
	gf.close_pause_menu()
	assert_eq(_menu_pauses(), 0)


func test_close_when_closed_is_noop() -> void:
	gf.close_pause_menu()
	assert_signal_not_emitted(Events, "pause_menu_toggled")


func test_other_pauses_untouched() -> void:
	Hourglass.push_pause(&"test_other")
	gf.open_pause_menu()
	gf.close_pause_menu()
	assert_true(Hourglass.has_pause(&"test_other"))
	Hourglass.pop_pause(&"test_other")


func test_refused_outside_life() -> void:
	gf.quit_to_menu()
	assert_false(gf.open_pause_menu())
	assert_false(gf.is_pause_menu_open())
	assert_false(Hourglass.has_pause(&"menu"))


func test_refused_between_lives() -> void:
	M5.drain_to_death()
	assert_false(gf.open_pause_menu())
	assert_false(Hourglass.has_pause(&"menu"))


func test_quit_to_menu_drops_pause() -> void:
	gf.open_pause_menu()
	gf.quit_to_menu()
	assert_false(gf.is_pause_menu_open())
	assert_eq(_menu_pauses(), 0)
	assert_signal_emitted_with_parameters(Events, "pause_menu_toggled", [false])
	assert_eq(gf.state(), &"menu")


func test_life_abandoned_drops_pause() -> void:
	gf.open_pause_menu()
	LifeSystem.abandon_life()
	assert_false(gf.is_pause_menu_open())
	assert_eq(_menu_pauses(), 0)


func test_life_ended_drops_pause() -> void:
	gf.open_pause_menu()
	assert_true(Hourglass.spend_sand(Hourglass.sand, &"test"))
	assert_true(Hourglass.is_life_over())
	assert_false(gf.is_pause_menu_open())
	assert_eq(_menu_pauses(), 0)


func test_new_life_starts_without_menu_pause() -> void:
	gf.open_pause_menu()
	gf.quit_to_menu()
	assert_true(gf.continue_game())
	assert_false(Hourglass.has_pause(&"menu"))
	assert_true(gf.open_pause_menu(), "w nowym zyciu menu znow sie otwiera")
