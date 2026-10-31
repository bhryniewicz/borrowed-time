extends GutTest
# AC M9 #1 i #5 (intro): menu -> nowa gra / kontynuuj / wyjscie do menu; KONTYNUUJ tylko z zapisem.

const M5 := preload("res://tests/fixtures/m5_world.gd")
const M9 := preload("res://tests/fixtures/m9.gd")

var gf: Node
var _blood: bool


func before_each() -> void:
	_blood = Settings.blood_full
	gf = M9.flow(self)
	M5.reset()
	watch_signals(Events)


func after_each() -> void:
	Settings.set_value(&"blood_full", _blood)
	M5.restore()


func test_state_life_after_start() -> void:
	assert_eq(gf.state(), &"life")
	assert_true(gf.is_in_life())


func test_has_save_only_with_file() -> void:
	Save.delete_save()
	assert_false(gf.has_save())
	assert_false(gf.new_game_needs_confirm())
	Save.save_game()
	assert_true(gf.has_save())
	assert_true(gf.new_game_needs_confirm())


func test_quit_to_menu_abandons_life_without_scars() -> void:
	Meta.scars = 3
	var lives := Meta.lives
	gf.quit_to_menu()
	assert_eq(gf.state(), &"menu")
	assert_signal_emitted_with_parameters(Events, "flow_state_changed", [&"menu"])
	assert_signal_emitted(Events, "life_abandoned")
	assert_signal_not_emitted(Events, "life_ended")
	assert_true(Hourglass.is_life_over())
	assert_eq(Meta.scars, 3)
	assert_eq(Meta.lives, lives)
	assert_true(gf.has_save(), "Meta zapisana przy wyjsciu")


func test_menu_does_not_drain_sand() -> void:
	gf.quit_to_menu()
	var s := Hourglass.sand
	Hourglass._process(30.0)
	assert_eq(Hourglass.sand, s)
	assert_signal_not_emitted(Events, "life_ended")
	assert_signal_not_emitted(Events, "life_settled")


func test_continue_loads_save_and_starts_life() -> void:
	Meta.scars = 7
	Meta.add_perk(&"test_sand_1")
	gf.quit_to_menu()
	Meta.reset()
	assert_true(gf.continue_game())
	assert_eq(Meta.scars, 7)
	assert_true(Meta.owns_perk(&"test_sand_1"))
	assert_eq(gf.state(), &"life")
	assert_false(Hourglass.is_life_over())
	assert_eq(Hourglass.sand, Run.stat(&"start_sand"), "bez darmowego piasku")


func test_continue_refused_during_life() -> void:
	assert_false(gf.continue_game())


func test_new_game_wipes_save_meta_and_tutorials_keeps_settings() -> void:
	Settings.set_value(&"blood_full", false)
	Meta.scars = 5
	Meta.mark_tutorial_seen(&"first_build")
	Meta.tutorials_skipped = true
	Save.save_game()
	gf.new_game()
	assert_false(gf.has_save())
	assert_eq(Meta.scars, 0)
	assert_eq(Meta.tutorials_seen.size(), 0)
	assert_false(Meta.tutorials_skipped)
	assert_eq(gf.state(), &"intro")
	assert_true(Hourglass.is_life_over(), "w intro piasek nie plynie")
	assert_false(Settings.blood_full, "ustawienia zostaja")


func test_finish_intro_respects_blood_choice() -> void:
	gf.new_game()
	gf.finish_intro(false)
	assert_false(Settings.blood_full)
	assert_eq(gf.state(), &"life")
	assert_false(Hourglass.is_life_over())


func test_skip_intro_starts_life_keeps_choice() -> void:
	gf.new_game()
	gf.choose_blood(false)
	gf.skip_intro()
	assert_false(Settings.blood_full)
	assert_eq(gf.state(), &"life")


func test_between_lives_state_after_death() -> void:
	M5.drain_to_death()
	assert_eq(gf.state(), &"between_lives")
	assert_false(gf.is_in_life())
