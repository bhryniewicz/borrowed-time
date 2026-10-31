extends GutTest

const World := preload("res://tests/fixtures/m2_world.gd")


func after_each() -> void:
	DB.reload()


func test_db_loads_traps_and_parts() -> void:
	assert_not_null(DB.trap(&"pendulum"))
	assert_not_null(DB.trap(&"trapdoor"))
	assert_not_null(DB.part(&"chain"))
	assert_not_null(DB.part(&"rusty_spring"))
	assert_null(DB.trap(&"nope"))
	assert_not_null(DB.trap(&"scale"))
	assert_not_null(DB.trap(&"drum"))  # M7: Ruletka
	assert_eq(DB.all(&"traps").size(), 6)


func test_all_sorted_by_id() -> void:
	var ids: Array = DB.all(&"parts").map(func(p: PartDef) -> StringName: return p.id)
	assert_eq(ids, [&"chain", &"clockwork", &"rusty_spring", &"vial", &"wire"])


func test_register_and_reload() -> void:
	DB.register(&"schematics", load("res://tests/fixtures/schematic_test_pendulum.tres"))
	assert_not_null(DB.schematic(World.PENDULUM))
	DB.reload()
	assert_null(DB.schematic(World.PENDULUM))


func test_unknown_kind_is_empty() -> void:
	assert_eq(DB.all(&"no_kind").size(), 0)
	assert_null(DB.get_def(&"no_kind", &"x"))
