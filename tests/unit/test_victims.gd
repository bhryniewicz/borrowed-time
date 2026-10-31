extends GutTest

const World := preload("res://tests/fixtures/m2_world.gd")


func before_each() -> void:
	World.reset_world()
	VictimSystem.start_life()
	watch_signals(Events)


func after_each() -> void:
	World.restore_world()


func test_first_victim_on_life_start() -> void:
	assert_eq(Run.queue.size(), 1)
	assert_eq(Run.queue[0].id, &"victim_1")
	assert_between(int(Run.queue[0].look), 0, VictimSystem.LOOKS - 1)


func test_queue_full_stops_spawning() -> void:
	assert_eq(VictimSystem.queue_capacity(), 1)
	VictimSystem.tick(Run.stat(&"victim_interval_s") * 3.0)
	assert_eq(Run.queue.size(), 1)
	assert_false(VictimSystem.spawn_victim())
	assert_eq(VictimSystem.time_to_next(), 0.0)


func test_spawn_after_interval_when_space() -> void:
	Run.queue.clear()
	var interval := Run.stat(&"victim_interval_s")
	VictimSystem.tick(interval - 0.5)
	assert_eq(Run.queue.size(), 0)
	assert_almost_eq(VictimSystem.time_to_next(), 0.5, 0.0001)
	VictimSystem.tick(0.5)
	assert_eq(Run.queue.size(), 1)
	assert_eq(Run.queue[0].id, &"victim_2")
	assert_signal_emitted(Events, "queue_changed")


func test_spawn_stops_in_pause() -> void:
	Run.queue.clear()
	VictimSystem.set_process(true)
	Hourglass.push_pause(&"test")
	VictimSystem._process(Run.stat(&"victim_interval_s") * 2.0)
	assert_eq(Run.queue.size(), 0)
	Hourglass.pop_pause(&"test")
	VictimSystem.set_process(false)


func test_queue_size_stat_raises_capacity() -> void:
	Run.add_modifier(&"test", &"queue_size", 1.0)
	assert_true(VictimSystem.spawn_victim())
	assert_eq(Run.queue.size(), 2)


func test_admit_needs_working_trap() -> void:
	assert_false(VictimSystem.admit(0), "puste gniazdo")
	assert_false(VictimSystem.admit(1), "zablokowane")
	TrapSystem.request_build(0, World.PENDULUM)
	assert_true(VictimSystem.admit(0))
	assert_eq(Run.queue.size(), 0)
	assert_eq(Run.nest(0).victim_id(), &"victim_1")
	assert_signal_emitted_with_parameters(Events, "nest_changed", [0])
	VictimSystem.spawn_victim()
	assert_false(VictimSystem.admit(0), "gniazdo zajete przez ofiare")


func test_admit_auto_single_free_nest() -> void:
	assert_eq(VictimSystem.admit_auto(), -1)
	TrapSystem.request_build(0, World.PENDULUM)
	assert_eq(VictimSystem.admittable_nests(), [0])
	assert_eq(VictimSystem.admit_auto(), 0)


func test_looks_deterministic_with_seed() -> void:
	var a: Array = []
	var b: Array = []
	for pass_list in [a, b]:
		Rng.set_seed(7)
		Run.queue.clear()
		Run.add_modifier(&"test", &"queue_size", 9.0)
		for i in 10:
			VictimSystem.spawn_victim()
		for v in Run.queue:
			pass_list.append(v.look)
		Run.remove_source(&"test")
	assert_eq(a, b)


func test_victim_has_def_and_sin_from_data() -> void:
	var v: Dictionary = Run.queue[0]
	var vdef := VictimSystem.victim_def(v)
	assert_not_null(vdef, "def z data/victims")
	assert_eq(int(v.look), vdef.look)
	assert_not_null(VictimSystem.sin_def(v), "sin z data/sins")
	assert_true(SinDef.IDS.has(v.sin))


func test_sins_and_defs_deterministic_with_seed() -> void:
	var a: Array = []
	var b: Array = []
	for pass_list in [a, b]:
		Rng.set_seed(11)
		for i in 20:
			var v := VictimSystem.make_victim(&"x")
			pass_list.append([v.def, v.sin])
	assert_eq(a, b)


func test_sin_distribution_uses_weights() -> void:
	Rng.set_seed(3)
	var counts := {}
	for i in 7000:
		var s: StringName = VictimSystem.make_victim(&"x").sin
		counts[s] = int(counts.get(s, 0)) + 1
	assert_eq(counts.size(), 7, "wszystkie 7 grzechow wypadaja")
	for s: StringName in counts:
		assert_almost_eq(float(counts[s]) / 7000.0, 1.0 / 7.0, 0.02)
