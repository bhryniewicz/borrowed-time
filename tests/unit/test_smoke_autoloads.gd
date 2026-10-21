extends GutTest


func test_rng_same_seed_same_sequence() -> void:
	Rng.set_seed(1234)
	var a := [Rng.randf(), Rng.randf(), Rng.randf()]
	Rng.set_seed(1234)
	var b := [Rng.randf(), Rng.randf(), Rng.randf()]
	assert_eq(a, b)


func test_rng_pick_weighted_skips_zero_weights() -> void:
	Rng.set_seed(7)
	for i in 200:
		assert_eq(Rng.pick_weighted([0.0, 1.0, 0.0]), 1)
	assert_eq(Rng.pick_weighted([0.0, 0.0]), -1)


func test_hourglass_pause_stack() -> void:
	Hourglass.push_pause(&"a")
	Hourglass.push_pause(&"b")
	Hourglass.pop_pause(&"a")
	assert_true(Hourglass.is_paused())
	Hourglass.pop_pause(&"b")
	assert_false(Hourglass.is_paused())
