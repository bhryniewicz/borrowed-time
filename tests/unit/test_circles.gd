extends GutTest
# Kregi (data/circles.json): dziedziczenie, Krag V 2 karty Kajdan, Krag VI rzadsi Naznaczeni, --override.

const Fx := preload("res://tests/fixtures/shackle_fixtures.gd")


func before_each() -> void:
	EventBus.disable_log()
	GameAPI.max_ticks = 0
	Meta.reset()
	Fx.install()


func after_each() -> void:
	GameAPI.end_life(&"test")
	DB.reset_overrides()
	Meta.reset()


func _life(circle: int) -> YearsSystem:
	GameAPI.start_life({"seed": 101, "circle": circle})
	Run.tutorial.skip_all()
	Hourglass.add_sand(DB.balance.s_to_ticks(3000.0), &"debug")
	return Run.years_sys


func test_nine_circles_inherit() -> void:
	assert_eq(DB.circle_count(), 9)
	assert_eq(DB.circle(9)["stage_counts"], DB.circle(1)["stage_counts"], "z Kregu I")
	assert_eq(int(DB.circle(4)["shackle_choices"]), 3)
	assert_eq(int(DB.circle(7)["shackle_choices"]), 2, "z Kregu V")
	assert_almost_eq(float(DB.circle(7)["marked_mult"]), 0.75, 0.0001, "z Kregu VI")


func test_circle5_two_choices() -> void:
	var ys := _life(5)
	Run.chute.waves = ys.stage_waves()[0]
	ys.on_wave()
	assert_eq((ys.offer["cards"] as Array).size(), 2)


func test_circle_override() -> void:
	DB.balance.override("circles.2.shackle_choices", 1)
	assert_eq(int(DB.circle(2)["shackle_choices"]), 1)
	assert_eq(int(DB.circle(3)["shackle_choices"]), 3, "nadpisanie tylko Kregu 2")


func test_marked_mult_circle6() -> void:
	_life(1)
	var p1 := Run.victims.marked_chance()
	GameAPI.end_life(&"test")
	_life(6)
	assert_almost_eq(Run.victims.marked_chance(), p1 * 0.75, 0.0001)
