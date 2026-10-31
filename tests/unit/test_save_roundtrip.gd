extends GutTest
# AC M5 #3: po restarcie gry postep zostaje – Save zapis -> Meta.reset() -> odczyt, zgodnosc pol.

const M5 := preload("res://tests/fixtures/m5_world.gd")


func before_each() -> void:
	M5.reset()
	watch_signals(Events)


func after_each() -> void:
	for p in [Save.path + ".bad", Save.path + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)
	M5.restore()


func _fill_meta() -> void:
	Meta.scars = 42
	Meta.years = 17
	Meta.lives = 6
	Meta.add_perk(&"test_sand_1")
	Meta.add_perk(&"test_nests_1")
	Meta.unlock_schematic(&"pendulum_2")
	Meta.add_key(&"workshop")
	Meta.record_card(&"time_hourglass_dust")
	Meta.record_card(&"curse_double_fall")
	Meta.kept_helpers = [{"helper": &"executioner", "sin": &"wrath", "look": 2}]
	# JSON trzyma liczby jako float – stats po odczycie sa float (systemy czytaja je przez int()/float()).
	Meta.stats = {"best_life_s": 321.5, "total_scars": 99.0}


func _write(text: String) -> void:
	var f := FileAccess.open(Save.path, FileAccess.WRITE)
	f.store_string(text)
	f.close()


func test_roundtrip_after_restart() -> void:
	_fill_meta()
	Rng.set_seed(777)
	Rng.randf()
	Rng.randf()
	assert_true(Save.save_game())
	assert_true(FileAccess.file_exists(Save.path))
	var snap := Meta.to_dict()
	var next := Rng.randf()
	# "restart": czysty stan w pamieci
	Meta.reset()
	Rng.set_seed(1)
	assert_eq(Meta.scars, 0)
	assert_true(Save.load_game())
	assert_eq_deep(Meta.to_dict(), snap)
	assert_eq(Meta.scars, 42)
	assert_eq(Meta.years, 17)
	assert_eq(Meta.lives, 6)
	assert_eq(Meta.perks, [&"test_sand_1", &"test_nests_1"] as Array[StringName])
	assert_true(Meta.has_schematic(&"pendulum_2"))
	assert_true(Meta.has_key(&"workshop"))
	assert_true(Meta.in_chronicle(&"curse_double_fall"))
	assert_eq(Meta.kept_helpers[0].helper, &"executioner")
	assert_eq(Rng.seed_value, 777)
	assert_eq(Rng.randf(), next, "stan Rng odtworzony")
	assert_signal_emitted(Events, "meta_loaded")


func test_perks_work_after_restart() -> void:
	Meta.add_perk(&"test_sand_1")
	assert_true(Save.save_game())
	Meta.reset()
	assert_true(Save.load_game())
	LifeSystem.start_new_life()
	assert_almost_eq(Run.stat(&"start_sand"), Run.balance.start_sand + 30.0, 0.0001)


func test_format_has_version() -> void:
	Save.save_game()
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Save.path))
	assert_eq(int(d.version), Save.FORMAT_VERSION)
	assert_true(d.has("meta"))
	assert_true(d.has("rng_seed"))
	assert_true(d.has("rng_state"))


func test_missing_file_gives_clean_meta() -> void:
	Meta.scars = 5
	Save.delete_save()
	assert_false(Save.load_game())
	assert_eq(Meta.scars, 0)


func test_corrupted_file_quarantined() -> void:
	Meta.scars = 5
	_write("{nie json")
	assert_false(Save.load_game())
	assert_eq(Meta.scars, 0)
	assert_true(FileAccess.file_exists(Save.path + ".bad"))
	assert_false(FileAccess.file_exists(Save.path))


func test_version_0_migrated() -> void:
	_write(JSON.stringify({"scars": 8, "perks": ["test_sand_1"], "lives": 2}))
	assert_true(Save.load_game())
	assert_eq(Meta.scars, 8)
	assert_eq(Meta.lives, 2)
	assert_true(Meta.owns_perk(&"test_sand_1"))


func test_future_version_not_loaded_nor_overwritten() -> void:
	var text := JSON.stringify({"version": Save.FORMAT_VERSION + 1, "meta": {"scars": 9}})
	_write(text)
	Meta.scars = 3
	assert_false(Save.load_game())
	assert_true(Save.read_only)
	assert_eq(Meta.scars, 3)
	assert_false(Save.save_game())
	assert_eq(FileAccess.get_file_as_string(Save.path), text)


func test_death_saves_meta() -> void:
	Save.delete_save()
	assert_true(Hourglass.spend_sand(Hourglass.sand, &"test"))
	assert_true(FileAccess.file_exists(Save.path))
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Save.path))
	assert_eq(int(d.meta.lives), 1)
	assert_eq(int(d.meta.scars), Meta.scars)


func test_buy_perk_saves_meta() -> void:
	assert_true(Hourglass.spend_sand(Hourglass.sand, &"test"))
	Meta.scars = 50
	Save.delete_save()
	assert_true(LifeSystem.buy_perk(&"test_sand_1"))
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Save.path))
	assert_eq(d.meta.perks, ["test_sand_1"])
	assert_eq(int(d.meta.scars), 45)


func test_tests_use_separate_save_path() -> void:
	assert_true(Save.is_running_tests())
	assert_ne(Save.TEST_PATH, Save.PATH)
