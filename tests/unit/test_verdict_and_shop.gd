extends GutTest

const World := preload("res://tests/fixtures/m2_world.gd")
const EPS := 0.0001


func before_each() -> void:
	World.reset_world()
	VictimSystem.start_life()
	watch_signals(Events)


func after_each() -> void:
	World.restore_world()


func test_verdict_gives_souls_and_blood() -> void:
	TrapSystem.request_build(0, World.PENDULUM)
	Run.queue[0]["sin"] = &"sloth"  # bez SIN MATCH (Wahadlo: wrath) – premia w test_sin_match.gd
	VictimSystem.admit(0)
	assert_true(ResolveSystem.can_pull(0))
	var sand := Hourglass.sand
	assert_true(ResolveSystem.pull_lever(0))
	var t := DB.trap(&"pendulum")
	assert_eq(Run.souls, t.soul_yield)
	assert_eq(Run.blood, t.blood_yield)
	assert_almost_eq(Hourglass.sand, sand, EPS, "sand_yield = 0 w M2")
	assert_false(Run.nest(0).has_victim())
	assert_eq(Run.nest(0).durability, t.base_durability - 1)
	assert_signal_emitted_with_parameters(Events, "victim_died", [&"victim_1", 0])
	assert_signal_emitted_with_parameters(Events, "souls_changed", [t.soul_yield])
	assert_signal_emitted_with_parameters(Events, "blood_changed", [t.blood_yield])


func test_pull_without_victim_does_nothing() -> void:
	TrapSystem.request_build(0, World.PENDULUM)
	assert_false(ResolveSystem.pull_lever(0))
	assert_false(ResolveSystem.pull_lever(3))
	assert_eq(Run.souls, 0)
	assert_signal_not_emitted(Events, "victim_died")


func test_sand_yield_adds_sand() -> void:
	TrapSystem.request_build(0, World.PENDULUM)
	VictimSystem.admit(0)
	var t := DB.trap(&"pendulum").duplicate() as TrapDef
	t.sand_yield = 5.0
	var s := Run.nest(0).schematic.duplicate() as SchematicDef
	s.trap = t
	s.yield_mult = 2.0
	Run.nest(0).schematic = s
	var sand := Hourglass.sand
	ResolveSystem.pull_lever(0)
	assert_almost_eq(Hourglass.sand, sand + 10.0, EPS)
	assert_eq(Run.souls, 2 * t.soul_yield)


func test_sell_soul_adds_soul_value() -> void:
	assert_false(DemonShop.sell_soul(), "brak Dusz")
	Run.souls = 2
	var sand := Hourglass.sand
	assert_true(DemonShop.sell_soul())
	assert_eq(Run.souls, 1)
	assert_almost_eq(Hourglass.sand, sand + 40.0, EPS)
	assert_almost_eq(DemonShop.soul_price(), Run.balance.soul_sand_value, EPS)
	assert_signal_emitted_with_parameters(Events, "soul_sold", [40.0])


func test_sell_soul_uses_stat_modifier() -> void:
	Run.add_modifier(&"test", &"soul_sand_value", 10.0)
	Run.souls = 1
	var sand := Hourglass.sand
	DemonShop.sell_soul()
	assert_almost_eq(Hourglass.sand, sand + 50.0, EPS)


func test_sell_soul_after_life_end_refused() -> void:
	Run.souls = 1
	Hourglass.add_sand(-Hourglass.sand, &"test")
	assert_true(Hourglass.is_life_over())
	assert_false(DemonShop.sell_soul())
	assert_eq(Run.souls, 1)


func test_scars_signal() -> void:
	var old := Meta.scars
	Meta.scars = old + 3
	assert_signal_emitted_with_parameters(Events, "scars_changed", [old + 3])
	Meta.scars = old


func test_schematic_yield_matches_verdict_yield() -> void:
	var y := ResolveSystem.schematic_yield(World.PENDULUM)
	var s := DB.schematic(World.PENDULUM)
	assert_eq(int(y.souls), roundi(s.trap.soul_yield * s.yield_mult))
	assert_eq(int(y.blood), roundi(s.trap.blood_yield * s.yield_mult))
	TrapSystem.request_build(0, World.PENDULUM)
	assert_eq(ResolveSystem.verdict_yield(0), y, "ta sama regula przed i po budowie")


func test_schematic_yield_unknown_is_zero() -> void:
	assert_eq(ResolveSystem.schematic_yield(&"nope"), {"souls": 0, "blood": 0, "sand": 0.0})


func test_schematic_yield_applies_yield_mult() -> void:
	var s := DB.schematic(World.PENDULUM)
	var old := s.yield_mult
	s.yield_mult = 2.0
	var y := ResolveSystem.schematic_yield(World.PENDULUM)
	s.yield_mult = old
	assert_eq(int(y.souls), roundi(s.trap.soul_yield * 2.0))
	assert_eq(int(y.blood), roundi(s.trap.blood_yield * 2.0))
	assert_almost_eq(float(y.sand), s.trap.sand_yield * 2.0, EPS)
