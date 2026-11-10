extends GutTest

const TMP := preload("res://tests/tmp_paths.gd")

var test_path: String = TMP.path("test_save_unit.json")

var _old_path: String
var _old_enabled: bool


func before_each() -> void:
	_old_path = Save.path
	_old_enabled = Save.enabled
	Save.path = test_path
	Save.enabled = true
	Save.delete_save()
	Meta.reset()


func after_each() -> void:
	Save.delete_save()
	Save.path = _old_path
	Save.enabled = _old_enabled
	Save.read_only = false
	Meta.reset()


func test_save_then_load_meta() -> void:
	Meta.scars = 33
	Meta.lives_played = 4
	assert_true(Save.save_meta())
	assert_true(Save.has_save())
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(test_path))
	assert_eq(int(d["version"]), Save.FORMAT_VERSION)
	assert_true(d.has("meta") and d.has("rng") and d.has("settings_hash"))
	Meta.reset()
	assert_true(Save.load_meta())
	assert_eq(Meta.scars, 33)
	assert_eq(Meta.lives_played, 4)


func test_migration_from_v0_stub() -> void:
	var v0 := {"scars": 9, "lives_played": 2}
	var migrated := Save.migrate(v0, 0)
	assert_eq(int(migrated["version"]), 1)
	assert_eq(migrated["meta"]["scars"], 9)
	var f := FileAccess.open(test_path, FileAccess.WRITE)
	f.store_string(JSON.stringify(v0))
	f.close()
	assert_true(Save.load_meta())
	assert_eq(Meta.scars, 9)


func test_missing_file_gives_fresh_meta() -> void:
	Meta.scars = 5
	assert_false(Save.load_meta())
	assert_eq(Meta.scars, 0)


func test_disabled_in_sim() -> void:
	Save.enabled = false
	Meta.scars = 1
	assert_false(Save.save_meta())
	assert_false(Save.has_save())
	GameAPI.start_life({"seed": 1})
	GameAPI.end_life(&"test")
	assert_false(Save.has_save(), "rozliczenie zycia nie zapisuje przy enabled=false")
