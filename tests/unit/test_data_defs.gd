extends GutTest


func test_traps_load_and_validate() -> void:
	for id in ["pendulum", "trapdoor"]:
		var t := load("res://data/traps/%s.tres" % id) as TrapDef
		assert_not_null(t, id)
		assert_eq(t.id, StringName(id))
		assert_eq(t.kind, TrapDef.Kind.VERDICT)
		assert_not_null(t.sprite_idle)
		assert_not_null(t.sprite_used)
		assert_eq(t._validate().size(), 0, "%s: %s" % [id, t._validate()])


func test_parts_load_and_validate() -> void:
	for id in ["chain", "rusty_spring"]:
		var p := load("res://data/parts/%s.tres" % id) as PartDef
		assert_not_null(p, id)
		assert_eq(p.rarity, 1)
		assert_not_null(p.icon)
		assert_eq(p._validate().size(), 0)


func test_fixture_schematics_validate() -> void:
	var s := load("res://tests/fixtures/schematic_test_pendulum.tres") as SchematicDef
	assert_not_null(s)
	assert_eq(s._validate().size(), 0, str(s._validate()))
	assert_eq(s.parts[&"chain"], 2)
	assert_eq(s.base_max_durability(), s.trap.base_durability)


func test_verdict_validate_rules() -> void:
	var t := TrapDef.new()
	t.id = &"x"
	t.soul_yield = 0
	t.blood_yield = 0
	assert_eq(_errors(t._validate()).size(), 1, "Wyrok bez nagrody = blad")
	t.kind = TrapDef.Kind.TRIAL
	t.soul_yield = 1
	assert_eq(_errors(t._validate()).size(), 1, "Proba bez base_survival = blad")


# Bledy bez ostrzezen (wpisy "UWAGA:").
func _errors(list: PackedStringArray) -> Array:
	return Array(list).filter(func(e: String) -> bool: return not e.begins_with("UWAGA"))


func test_schematic_validate_unknown_part() -> void:
	var s := SchematicDef.new()
	s.id = &"bad"
	s.trap = load("res://data/traps/pendulum.tres")
	s.parts = {&"no_such_part": 1}
	var errs := s._validate()
	assert_eq(errs.size(), 1)
	assert_string_contains(errs[0], "no_such_part")


func test_balance_start_parts() -> void:
	assert_eq(Run.balance.start_parts.get(&"chain", 0), 4)
	assert_eq(Run.balance.start_parts.get(&"rusty_spring", 0), 1)
	assert_eq(Run.balance._validate().size(), 0)
