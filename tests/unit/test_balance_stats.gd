extends GutTest

const EPS := 0.0001


func before_each() -> void:
	Run.clear_modifiers()


func after_each() -> void:
	Run.clear_modifiers()


func test_balance_loads_from_data() -> void:
	var b := load("res://data/balance.tres") as Balance
	assert_not_null(b)
	assert_eq(b._validate().size(), 0)


func test_stat_returns_base_without_modifiers() -> void:
	assert_almost_eq(Run.stat(&"sand_rate"), Run.balance.sand_rate, EPS)
	assert_almost_eq(Run.stat(&"start_sand"), Run.balance.start_sand, EPS)


func test_stat_formula_add_then_mult() -> void:
	Run.add_modifier(&"perk_a", &"start_sand", 20.0, 1.0)
	Run.add_modifier(&"perk_b", &"start_sand", 10.0, 1.5)
	Run.add_modifier(&"perk_c", &"start_sand", 0.0, 2.0)
	var expected := (Run.balance.start_sand + 30.0) * 3.0
	assert_almost_eq(Run.stat(&"start_sand"), expected, EPS)


func test_stat_clamped_to_export_range() -> void:
	var r: Vector2 = Run.balance.stat_ranges()[&"sand_rate"]
	Run.add_modifier(&"big", &"sand_rate", 1000.0)
	assert_almost_eq(Run.stat(&"sand_rate"), r.y, EPS)
	Run.remove_source(&"big")
	Run.add_modifier(&"neg", &"sand_rate", -1000.0)
	assert_almost_eq(Run.stat(&"sand_rate"), r.x, EPS)


func test_remove_source_removes_all_its_modifiers() -> void:
	Run.add_modifier(&"perk", &"sand_rate", 0.5)
	Run.add_modifier(&"perk", &"alarm_threshold", 5.0)
	Run.remove_source(&"perk")
	assert_almost_eq(Run.stat(&"sand_rate"), Run.balance.sand_rate, EPS)
	assert_almost_eq(Run.stat(&"alarm_threshold"), Run.balance.alarm_threshold, EPS)


func test_timed_modifier_expires() -> void:
	Run.add_modifier(&"card", &"sand_rate", 1.0, 1.0, 2.0)
	Run.tick_modifiers(1.0)
	assert_almost_eq(Run.stat(&"sand_rate"), Run.balance.sand_rate + 1.0, EPS)
	Run.tick_modifiers(1.0)
	assert_almost_eq(Run.stat(&"sand_rate"), Run.balance.sand_rate, EPS)


func test_unknown_stat_errors_and_returns_zero() -> void:
	assert_eq(Run.stat(&"no_such_stat"), 0.0)
	assert_push_error("nieznany stat")


func test_every_balance_field_has_range() -> void:
	# Staty = pola liczbowe; pola nieliczbowe (np. start_parts: Dictionary) sa poza rejestrem statow.
	var ranges := Run.balance.stat_ranges()
	for p in Run.balance.get_property_list():
		if p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and (p.type == TYPE_FLOAT or p.type == TYPE_INT):
			assert_true(ranges.has(StringName(p.name)), "pole %s bez @export_range" % p.name)
