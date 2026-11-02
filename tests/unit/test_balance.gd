extends GutTest


func after_each() -> void:
	DB.reload()


func test_get_path() -> void:
	assert_almost_eq(float(DB.balance.get_value("time.tick_seconds")), 0.05, 0.000001)
	assert_almost_eq(DB.balance.tick_seconds, 0.05, 0.000001)
	assert_eq(DB.balance.get_value("time.missing", 7), 7)
	assert_eq(DB.balance.get_value("hourglass.start_sand", null), 180.0)


func test_override_in_memory_only() -> void:
	var before := FileAccess.get_md5(Balance.PATH)
	DB.balance.override("time.tick_seconds", 0.1)
	DB.balance.override("hourglass.start_sand", 240)
	assert_almost_eq(DB.balance.tick_seconds, 0.1, 0.000001)
	assert_eq(DB.balance.get_value("hourglass.start_sand"), 240)
	assert_eq(DB.balance.overrides.size(), 2)
	assert_eq(FileAccess.get_md5(Balance.PATH), before, "plik balance.json nietkniety")
	DB.reload()
	assert_almost_eq(DB.balance.tick_seconds, 0.05, 0.000001)


func test_s_to_ticks_rounding() -> void:
	var b := Balance.from_dict({"time": {"tick_seconds": 0.05}})
	assert_eq(b.s_to_ticks(1.0), 20)
	assert_eq(b.s_to_ticks(0.05), 1)
	assert_eq(b.s_to_ticks(0.074), 1)
	assert_eq(b.s_to_ticks(0.075), 2, "polowka w gore")
	assert_eq(b.s_to_ticks(0.0), 0)
	assert_eq(b.s_to_ticks(180.0), 3600)
	assert_almost_eq(b.ticks_to_s(20), 1.0, 0.000001)
	assert_eq(b.ticks_per_second(), 20)


func test_parse_cli_value() -> void:
	assert_eq(Balance.parse_cli_value("0.1"), 0.1)
	assert_eq(Balance.parse_cli_value("true"), true)
	assert_eq(Balance.parse_cli_value("abc"), "abc")


func test_validate_ok_and_bad() -> void:
	assert_eq(DB.validate(), [] as Array[String])
	var bad := Balance.from_dict({"time": {"tick_seconds": 0.0}})
	assert_eq(bad._validate().size(), 1)


func test_override_def_unknown_returns_false() -> void:
	assert_false(DB.override_def("machines/no_such_machine", "work_time_s", 4))
	DB.reset_overrides()
	assert_eq(DB.def_overrides(), {})
