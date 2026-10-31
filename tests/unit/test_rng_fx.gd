extends GutTest
# P-044: strumien kosmetyczny nie zuzywa glownego (zapisywanego) strumienia Rng.


func test_fx_draws_do_not_change_main_state() -> void:
	Rng.set_seed(42)
	var before: int = Rng.get_state()
	for i in 1000:
		Rng.fx_randi_range(0, 3)
		Rng.fx_randf()
		Rng.fx_roll(0.5)
	assert_eq(Rng.get_state(), before)


func test_main_sequence_same_with_and_without_fx() -> void:
	Rng.set_seed(7)
	var a: Array = []
	for i in 20:
		a.append(Rng.randi_range(0, 1000))
	Rng.set_seed(7)
	var b: Array = []
	for i in 20:
		Rng.fx_randi_range(0, 3)
		b.append(Rng.randi_range(0, 1000))
	assert_eq(a, b)


func test_fx_deterministic_per_seed() -> void:
	Rng.set_seed(123)
	var a: Array = []
	for i in 10:
		a.append(Rng.fx_randi_range(0, 1000))
	Rng.set_seed(123)
	var b: Array = []
	for i in 10:
		b.append(Rng.fx_randi_range(0, 1000))
	assert_eq(a, b)


func test_fx_stream_differs_from_main() -> void:
	Rng.set_seed(99)
	var main: Array = []
	for i in 10:
		main.append(Rng.randi_range(0, 1000000))
	Rng.set_seed(99)
	var fx: Array = []
	for i in 10:
		fx.append(Rng.fx_randi_range(0, 1000000))
	assert_ne(main, fx)


func test_set_state_does_not_touch_fx() -> void:
	Rng.set_seed(5)
	var s: int = Rng.get_state()
	var first: int = Rng.fx_randi_range(0, 1000000)
	Rng.set_seed(5)
	Rng.set_state(s)
	assert_eq(Rng.fx_randi_range(0, 1000000), first)
