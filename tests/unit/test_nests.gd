# Gniazda (27.12.2026): budowa na wskazanym miejscu (slot), odmowy bez kosztu, przenoszenie, zapis, bot wybierajacy
# gniazdo. Dawna siatka: test_floor_system.
extends GutTest

const Flow := preload("res://tests/fixtures/phase_flow.gd")
const Recorder := preload("res://tests/fixtures/event_recorder.gd")
const BotFloor := preload("res://scripts/sim/bots/bot_floor.gd")


func before_each() -> void:
	Flow.start({"phase.paths.enabled": true, "machines.same_tier_growth": 1.0})
	Run.schematics.grant(&"salt_pump", &"debug")
	Hourglass.add_sand(DB.balance.s_to_ticks(3600.0), &"test")


func after_each() -> void:
	Flow.stop()


func _build(params: Dictionary) -> Dictionary:
	return GameAPI.decide({"id": "build_machine", "params": {"machine": "salt_pump"}.merged(params)})


func _move(id: int, params: Dictionary = {}) -> Dictionary:
	return GameAPI.decide({"id": "move_machine", "params": {"machine": id}.merged(params)})


func test_nests_and_cells() -> void:
	assert_eq(Run.floor_sys.size(), 12)
	assert_eq(Run.floor_sys.max_slots(), 12)
	assert_eq(Run.machines.instances[0].cells, [0] as Array[int])
	var c: Dictionary = GameAPI.snapshot()["run"]["floor"]["cells"][0]
	assert_eq([c["nest"], c["base_x"], c["base_y"], c["x"], c["y"]], ["n0", 698.0, 716.0, 596.0, 536.0])
	assert_eq(Run.floor_sys.distance(0, 0), 0)
	assert_eq(Run.floor_sys.distance(0, 1), 1)
	assert_eq(Run.floor_sys.distance(7, 1), 2)


func test_build_slot() -> void:
	var s := Run.sand_ticks
	for bad: Array in [[0, "nest_taken"], [12, "no_nest"], [-1, "no_nest"], ["x", "no_nest"]]:
		var r := _build({"slot": bad[0]})
		assert_false(r["ok"])
		assert_eq(r["result"]["why_disabled"], bad[1])
	assert_eq(Run.sand_ticks, s, "odmowa bez kosztu")
	assert_eq(int(_build({"slot": 5})["result"]["slot"]), 5)
	assert_lt(Run.sand_ticks, s)
	assert_eq(int(_build({})["result"]["slot"]), 1)
	assert_eq(int(_build({"slot": 3.0})["result"]["slot"]), 3)
	var n := GameAPI.available_actions().filter(func(a: Dictionary) -> bool:
		return a["id"] == &"build_machine" and a["params"]["machine"] == "salt_pump")
	assert_eq(n.size(), 1)
	assert_eq(n[0]["params"].keys(), ["machine"])
	assert_eq(float(n[0]["preview"]["range_px"]), float(DB.balance.get_value("phase.paths.range_px.splash")))


func test_full_room() -> void:
	for i in 11:
		assert_true(_build({})["ok"])
	assert_eq(_build({"slot": 3})["result"]["why_disabled"], "no_place")
	assert_eq(_move(1)["result"]["why_disabled"], "no_place")


func test_move() -> void:
	var m := Run.machines.instances[0]
	m.hp = 5.0
	m.work_total_ticks = 100
	m.work_left_ticks = 40
	var rec := Recorder.new(["machine_moved"])
	var s := Run.sand_ticks
	var r := _move(m.id, {"slot": 9})
	assert_eq(r["result"], {"machine": m.id, "slot": 9, "from": 0})
	assert_eq(int(rec.call(&"count", "machine_moved")), 1)
	rec.call(&"stop")
	assert_eq([m.hp, m.work_left_ticks, Run.sand_ticks], [5.0, 40, s])
	assert_eq(Run.floor_sys.cells[0], FloorSystem.FREE)
	assert_eq(_move(m.id, {"slot": 9})["result"]["why_disabled"], "nest_taken")
	assert_eq(int(_move(m.id)["result"]["slot"]), 0)
	assert_true(Flow.until(&"wave"))
	assert_eq(_move(m.id, {"slot": 9})["result"]["why_disabled"], "wrong_phase")


func test_save_roundtrip() -> void:
	_move(1, {"slot": 9})
	var d: Dictionary = JSON.parse_string(JSON.stringify(Save.run_to_dict()))
	GameAPI.suspend()
	GameAPI.resume_from_save(d)
	assert_eq(Run.machines.instances[0].cells, [9] as Array[int])
	assert_eq(Run.floor_sys.cells[9], 1)
	assert_true(Run.floor_sys.nested)


func test_old_grid_has_no_moves() -> void:
	Flow.stop()
	Flow.start()
	assert_eq(Run.floor_sys.size(), 15)
	assert_eq(Flow.action(&"move_machine"), {})
	assert_eq(_move(1)["reason"], "not_available")


func test_bot_picks_the_nest_next_to_the_announced_entry() -> void:
	var run: Dictionary = GameAPI.snapshot()["run"]
	var near := float(DB.balance.get_value("phase.paths.near_px"))
	var plan := func(path: String) -> Dictionary: return {"boss": {}, "paths": [{"path_id": path, "count": 3}]}
	var cells: Array = run["floor"]["cells"]
	assert_eq(BotFloor.best_nest(run["room"], plan.call("n"), cells, near), 3)
	assert_eq(BotFloor.best_nest(run["room"], plan.call("nw"), cells, near), 5)
	assert_eq(BotFloor.best_nest(run["room"], {}, cells, near), -1, "bez zapowiedzi wybiera gra")
	assert_eq(BotFloor.best_nest({}, plan.call("n"), cells, near), -1, "bez drog")
	cells[3]["machine"] = 7
	assert_eq(BotFloor.best_nest(run["room"], plan.call("n"), cells, near), 4)


func test_bot_builds_on_its_nest() -> void:
	var bot: BotBase = BotFloor.new(1)
	assert_true(bot.call(&"load_profile", "budowniczy"))
	var run: Dictionary = GameAPI.snapshot()["run"]
	var want := BotFloor.best_nest(run["room"], run["phase"]["incoming"], run["floor"]["cells"],
		float(DB.balance.get_value("phase.paths.near_px")))
	assert_true(bot.call(&"_build"))
	assert_eq(Run.machines.instances.back().cells, [want] as Array[int])
