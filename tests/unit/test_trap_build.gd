extends GutTest

const World := preload("res://tests/fixtures/m2_world.gd")
const EPS := 0.0001


## Liczba gniazd odblokowanych na starcie (z Balance, nie stala – Q6 zmienia sie miedzy testami autora).
func _start_nests() -> int:
	return int(Run.stat(&"start_nests"))


## Pierwsze zablokowane gniazdo (indeks poza zakresem, gdy wszystkie odblokowane).
func _first_locked() -> int:
	return _start_nests()


func before_each() -> void:
	World.reset_world()
	watch_signals(Events)


func after_each() -> void:
	World.restore_world()


func test_nests_start_state() -> void:
	assert_eq(Run.nests.size(), int(Run.stat(&"nest_slots")))
	assert_eq(Run.nests.size(), 4)
	for i in Run.nests.size():
		assert_eq(Run.nest(i).unlocked, i < _start_nests(), "gniazdo %d" % i)
	assert_eq(Run.part_count(&"chain"), 4)
	assert_eq(Run.part_count(&"rusty_spring"), 1)


func test_start_nests_modifier_unlocks_more() -> void:
	var base := _start_nests()
	Run.add_modifier(&"test", &"start_nests", 1.0)
	Run._reset_nests()
	assert_true(Run.nest(base).unlocked)
	if base + 1 < Run.nests.size():
		assert_false(Run.nest(base + 1).unlocked)


func test_build_pendulum_takes_parts_and_sand() -> void:
	var sand := Hourglass.sand
	assert_true(TrapSystem.request_build(0, World.PENDULUM))
	var n := Run.nest(0)
	assert_true(n.has_trap())
	assert_eq(n.trap().id, &"pendulum")
	assert_eq(n.durability, 5)
	assert_eq(n.max_durability, 5)
	assert_almost_eq(Hourglass.sand, sand - 20.0, EPS)
	assert_eq(Run.part_count(&"chain"), 2)
	assert_eq(Run.part_count(&"rusty_spring"), 0)
	assert_signal_emitted_with_parameters(Events, "trap_built", [0, World.PENDULUM])
	assert_signal_emitted(Events, "parts_changed")


func test_missing_parts_blocks_build() -> void:
	# start: 4 chain, 1 spring; Zapadnia (3 chain) mozna; po Wahadle (2c+1s) zostaja 2 chain -> MISSING 1
	assert_true(TrapSystem.request_build(0, World.PENDULUM))
	assert_eq(TrapSystem.missing_parts(World.TRAPDOOR), 1)
	Run.add_modifier(&"test", &"start_nests", 1.0)
	Run.nests[1].unlocked = true
	assert_eq(TrapSystem.build_block_reason(1, World.TRAPDOOR), TrapSystem.BLOCK_MISSING_PARTS)
	assert_false(TrapSystem.request_build(1, World.TRAPDOOR))
	assert_false(Run.nest(1).has_trap())
	assert_eq(Run.part_count(&"chain"), 2, "odmowa nie zabiera czesci")


func test_missing_parts_counts_sum() -> void:
	Run.parts = {}
	assert_eq(TrapSystem.missing_parts(World.PENDULUM), 3)
	assert_eq(TrapSystem.missing_parts(&"nope"), -1)


func test_block_reasons() -> void:
	if _first_locked() < Run.nests.size():
		assert_eq(TrapSystem.build_block_reason(_first_locked(), World.PENDULUM), TrapSystem.BLOCK_LOCKED)
	assert_eq(TrapSystem.build_block_reason(9, World.PENDULUM), TrapSystem.BLOCK_LOCKED)
	assert_eq(TrapSystem.build_block_reason(0, &"nope"), TrapSystem.BLOCK_UNKNOWN_SCHEMATIC)
	assert_eq(TrapSystem.build_block_reason(0, World.PENDULUM), TrapSystem.BUILD_OK)
	TrapSystem.request_build(0, World.PENDULUM)
	assert_eq(TrapSystem.build_block_reason(0, World.TRAPDOOR), TrapSystem.BLOCK_OCCUPIED)


func test_build_needs_more_sand_than_cost() -> void:
	# Q11: sand == koszt -> odmowa (budowa nie moze zakonczyc zycia)
	Hourglass.add_sand(20.0 - Hourglass.sand, &"test")
	assert_eq(TrapSystem.build_block_reason(0, World.PENDULUM), TrapSystem.BLOCK_NO_SAND)
	assert_false(TrapSystem.request_build(0, World.PENDULUM))
	assert_false(Hourglass.is_life_over())
	assert_eq(Run.part_count(&"chain"), 4)


func test_available_schematics_starter_only() -> void:
	var ids: Array = TrapSystem.available_schematics().map(func(s: SchematicDef) -> StringName: return s.id)
	assert_true(ids.has(World.PENDULUM))
	assert_true(ids.has(World.TRAPDOOR))


func test_durability_bonus_stat() -> void:
	Run.add_modifier(&"test", &"trap_durability_bonus", 2.0)
	assert_true(TrapSystem.request_build(0, World.TRAPDOOR))
	assert_eq(Run.nest(0).durability, 6)


func test_build_window_pauses_sand() -> void:
	assert_true(TrapSystem.open_build(0))
	assert_true(Hourglass.has_pause(&"build"))
	assert_signal_emitted_with_parameters(Events, "build_opened", [0])
	assert_false(TrapSystem.open_build(0), "drugie okno nie")
	var sand := Hourglass.sand
	Hourglass._process(5.0)
	assert_almost_eq(Hourglass.sand, sand, EPS)
	TrapSystem.request_build(0, World.PENDULUM)
	TrapSystem.close_build()
	assert_false(Hourglass.is_paused())
	assert_signal_emitted(Events, "build_closed")


func test_open_build_rejects_locked_or_occupied() -> void:
	if _first_locked() < Run.nests.size():
		assert_false(TrapSystem.open_build(_first_locked()))
	TrapSystem.request_build(0, World.PENDULUM)
	assert_false(TrapSystem.open_build(0))
	assert_false(Hourglass.is_paused())
	assert_eq(TrapSystem.first_empty_nest(), 1 if _start_nests() > 1 else -1)
