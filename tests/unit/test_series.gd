extends "res://tests/fixtures/legacy_test.gd"
# Seria (M5 §12): Maszyna przyjmuje do series_size ofiar, start przy komplecie albo po machines.series_wait_s,
# czas pracy grupy = max mult, Gniazda 2 (sasiednie) / 4 (2×2), rozstrzyganie kazdej ofiary, Kolowrot +20%/+40%.

const Recorder := preload("res://tests/fixtures/event_recorder.gd")

var rec: RefCounted = null


func before_each() -> void:
	EventBus.disable_log()
	GameAPI.max_ticks = 0
	Meta.reset()
	GameAPI.start_life({"seed": 61})
	Hourglass.add_sand(DB.balance.s_to_ticks(600.0), &"test")
	Run.slots_total = 15


func after_each() -> void:
	if rec != null:
		rec.call(&"stop")
		rec = null
	GameAPI.end_life(&"test")
	DB.reset_overrides()


func _v(weight: StringName = &"medium") -> VictimSystem.VictimInst:
	return Run.victims.make_victim(weight, &"plain")


func _wait_ticks() -> int:
	return DB.balance.s_to_ticks(float(DB.balance.get_value("machines.series_wait_s", 0.0)))


func test_series_waits_for_full_group() -> void:
	var m := Run.machines.build(&"acid_vat", true)
	assert_eq(m.series_size, 2)
	rec = Recorder.new(["machine_cycle_started"])
	Run.machines.place_victim(m, _v())
	assert_eq(m.state, MachineSystem.OCCUPIED)
	assert_true(Run.machines.idle_machines().has(m), "niepelna Seria przyjmuje ofiare (place_victim)")
	GameAPI.advance(floori(_wait_ticks() / 2.0))
	assert_eq(m.state, MachineSystem.OCCUPIED)
	assert_gt(m.series_wait_left_ticks, 0)
	Run.machines.place_victim(m, _v())
	assert_eq(m.state, MachineSystem.ACTIVE, "komplet – start")
	assert_false(Run.machines.idle_machines().has(m))
	var p: Dictionary = rec.call(&"of", "machine_cycle_started")[0]
	assert_true(p["full"])
	assert_eq(int(p["filled"]), 2)


func test_series_starts_after_wait() -> void:
	var m := Run.machines.build(&"acid_vat", true)
	rec = Recorder.new(["machine_cycle_started"])
	Run.machines.place_victim(m, _v())
	GameAPI.advance(_wait_ticks() - 1)
	assert_eq(m.state, MachineSystem.OCCUPIED)
	GameAPI.advance(1)
	assert_eq(m.state, MachineSystem.ACTIVE, "max 8 s czekania (ROBOCZE)")
	var p: Dictionary = rec.call(&"of", "machine_cycle_started")[0]
	assert_false(p["full"])
	assert_eq(int(p["filled"]), 1)
	assert_almost_eq(float(p["waited_s"]), float(DB.balance.get_value("machines.series_wait_s", 0.0)), 0.06)


func test_series_wait_stops_in_pause() -> void:
	var m := Run.machines.build(&"acid_vat", true)
	Run.machines.place_victim(m, _v())
	var left := m.series_wait_left_ticks
	Hourglass.push_pause(&"debug")
	GameAPI.advance(_wait_ticks() * 2)
	assert_eq(m.series_wait_left_ticks, left)
	Hourglass.pop_pause(&"debug")


func test_series_work_time_max_mult() -> void:
	var m := Run.machines.build(&"acid_vat", true)
	var a := _v()
	var b := _v()
	a.work_time_mult = 1.0
	b.work_time_mult = 1.5
	Run.machines.place_victim(m, a)
	Run.machines.place_victim(m, b)
	var def := DB.machine(&"acid_vat") as MachineDef
	assert_eq(m.work_total_ticks, DB.balance.s_to_ticks(def.work_time_s * 1.5))


func test_series_slots_2_adjacent() -> void:
	DB.balance.override("floor.one_cell_per_machine", false)  # D265: układ wielopolowy (flaga wyłączona)
	var m := Run.machines.build(&"acid_vat", true)
	assert_eq(m.cells, [1, 2] as Array[int], "dwa sasiednie w rzedzie (start na 0)")
	assert_eq(Run.slots_used, 3)


func test_series_4_square() -> void:
	DB.balance.override("floor.one_cell_per_machine", false)  # D265: układ wielopolowy (flaga wyłączona)
	var m := Run.machines.build(&"great_wheel", true)
	assert_eq(m.cells, [1, 2, 6, 7] as Array[int], "2×2")
	assert_eq(Run.slots_used, 5)


func test_series_resolve_each_victim() -> void:
	var m := Run.machines.build(&"acid_vat", true)
	rec = Recorder.new(["victim_died"])
	var a := _v()
	var b := _v()
	Run.machines.place_victim(m, a)
	Run.machines.place_victim(m, b)
	GameAPI.advance(m.work_total_ticks + 1)
	var died: Array[Dictionary] = rec.call(&"of", "victim_died")
	assert_eq(died.size(), 2)
	var def := DB.machine(&"acid_vat") as MachineDef
	assert_eq(int(died[0]["series_index"]), 0)
	assert_eq(int(died[1]["series_index"]), 1)
	assert_gte(int(died[0]["blood"]), ResolveSystem.round_currency(a.blood * def.loot_mult), "Krew ×2 kazda")


func test_wheel_series_step() -> void:
	var m := Run.machines.build(&"great_wheel", true)
	rec = Recorder.new(["victim_died"])
	for i in 3:
		Run.machines.place_victim(m, _v())
	GameAPI.advance(m.work_total_ticks + 1)
	var died: Array[Dictionary] = rec.call(&"of", "victim_died")
	var step := float(DB.balance.get_value("resolve.wheel_series_step", 0.0))
	assert_eq(died.size(), 3)
	assert_almost_eq(float(died[0]["series_bonus_pct"]), 0.0, 0.0001)
	assert_almost_eq(float(died[1]["series_bonus_pct"]), step, 0.0001, "+20%")
	assert_almost_eq(float(died[2]["series_bonus_pct"]), step * 2, 0.0001, "+40%")


func test_place_action_lists_occupied_series() -> void:
	Run.schematics.grant(&"sand_cage", &"debug")
	var m := Run.machines.build(&"acid_vat", true)
	Run.machines.place_victim(m, _v())
	var found := false
	for a in GameAPI.available_actions():
		if a["id"] == &"place_victim" and int(a["params"]["machine"]) == m.id:
			found = true
			assert_eq(int(a["preview"]["series_index"]), 1)
	assert_true(found)
