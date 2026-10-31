# Efekt AddSandScaled (M7, D-068): ratio x start_sand, ujemny moze zabic, sand_value = ta sama liczba.
extends GutTest

const World := preload("res://tests/fixtures/m2_world.gd")
const EPS := 0.0001


func before_each() -> void:
	World.reset_world()


func after_each() -> void:
	Run.remove_source(&"test")
	World.restore_world()


func test_adds_ratio_of_start_sand() -> void:
	var e := AddSandScaled.new()
	e.ratio = 0.5
	var sand := Hourglass.sand
	assert_true(e.apply(Run, &"card:test"))
	assert_almost_eq(Hourglass.sand, sand + 0.5 * Run.stat(&"start_sand"), EPS)
	assert_almost_eq(e.sand_value(), 0.5 * Run.stat(&"start_sand"), EPS)


func test_scales_with_perked_start_sand() -> void:
	var e := AddSandScaled.new()
	e.ratio = 1.0
	Run.add_modifier(&"test", &"start_sand", 60.0)
	assert_almost_eq(e.amount(), Run.stat(&"start_sand"), EPS)


func test_negative_can_kill() -> void:
	var e := AddSandScaled.new()
	e.ratio = -5.0
	e.apply(Run, &"card:test")
	assert_true(Hourglass.is_life_over())


func test_validate_zero() -> void:
	var e := AddSandScaled.new()
	e.ratio = 0.0
	assert_eq(e._validate().size(), 1)
