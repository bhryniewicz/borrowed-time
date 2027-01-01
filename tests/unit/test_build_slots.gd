# Kupno Maszyny ze wskazanym gniazdem (autor 01.01.2027): lista `slots` akcji zgodna z decide, wolne gniazda
# w snapshocie, slot w machine_built, odmowy bez kosztu, kupno bez slotu. Przenoszenie i zapis: test_nests.
extends GutTest

const Flow := preload("res://tests/fixtures/phase_flow.gd")
const Recorder := preload("res://tests/fixtures/event_recorder.gd")
const PUMP := "salt_pump"


func before_each() -> void:
	Flow.start({"phase.paths.enabled": true, "machines.same_tier_growth": 1.0})
	Run.schematics.grant(StringName(PUMP), &"debug")
	Hourglass.add_sand(DB.balance.s_to_ticks(3600.0), &"test")


func after_each() -> void:
	Flow.stop()


func _listed() -> Dictionary:
	for a in GameAPI.available_actions():
		if a["id"] == &"build_machine" and a["params"]["machine"] == PUMP:
			return a
	return {}


func _build(params: Dictionary = {}) -> Dictionary:
	return GameAPI.decide({"id": "build_machine", "params": {"machine": PUMP}.merged(params)})


func _floor() -> Dictionary:
	return GameAPI.snapshot()["run"]["floor"]


func _purse() -> Array:
	return [Run.sand_ticks, Run.blood, Run.souls, Run.scrap, Run.machines.instances.size()]


func test_listed_slots_match_decide() -> void:
	for i in Run.floor_sys.size():
		var slots: Array = _listed()["slots"]
		assert_eq(slots, _floor()["free_slots"])
		var before := _purse()
		var r := _build({"slot": i})
		assert_eq(bool(r["ok"]), slots.has(i), "gniazdo %d" % i)
		if slots.has(i):
			assert_eq(int(r["result"]["slot"]), i)
			assert_eq(Run.floor_sys.cells[i], int(r["result"]["machine"]))
		else:
			assert_eq(r["result"]["why_disabled"], "nest_taken")
			assert_eq(_purse(), before, "odmowa bez kosztu")
	assert_eq(_listed()["slots"], [] as Array[int])
	assert_eq(_listed()["why_disabled"], &"no_place")


func test_event_has_the_slot() -> void:
	var rec := Recorder.new(["machine_built"])
	_build({"slot": 7})
	var p: Dictionary = rec.call(&"of", "machine_built")[0]
	rec.call(&"stop")
	assert_eq([p["def"], p["slot"], p["cells"], p["free"]], [PUMP, 7, [7] as Array[int], false])


func test_no_money_leaves_the_nest_free() -> void:
	Run.sand_ticks = 1
	assert_eq(_listed()["why_disabled"], &"no_sand")
	assert_has(_listed()["slots"], 5)
	var before := _purse()
	var r := _build({"slot": 5})
	assert_eq(r["reason"], "not_available")
	assert_eq(r["result"]["why_disabled"], "no_sand")
	assert_eq(_purse(), before)
	assert_has(_floor()["free_slots"], 5)


func test_without_slot_takes_the_first_listed() -> void:
	_build({"slot": 1})
	var first: int = _listed()["slots"][0]
	assert_eq(first, 2)
	assert_eq(int(_build()["result"]["slot"]), first)


func test_fraction_is_not_a_nest() -> void:
	assert_eq(_build({"slot": 3.5})["result"]["why_disabled"], "no_nest")


func test_blocked_nest_is_not_offered() -> void:
	Run.phase.ability.ctx.nests[4] = Run.life_time_ticks + 100
	assert_does_not_have(_listed()["slots"], 4)
	assert_does_not_have(_floor()["free_slots"], 4)
	assert_true(_floor()["cells"][4]["blocked"])
	assert_false(_floor()["cells"][5]["blocked"])
	assert_eq(_build({"slot": 4})["result"]["why_disabled"], "nest_blocked")


func test_horde_locks_the_purchase() -> void:
	Flow.stop()
	Flow.start({"phase.paths.enabled": true}, [[{"kind": "horde", "count": 2}]])
	Run.schematics.grant(StringName(PUMP), &"debug")
	Hourglass.add_sand(DB.balance.s_to_ticks(3600.0), &"test")
	assert_true(_listed()["enabled"], "przed horda")
	assert_true(Flow.until(PhaseSystem.HORDE))
	var n := Run.machines.instances.size()
	assert_eq(_build({"slot": 5})["result"]["why_disabled"], "battle_mode")
	assert_eq(Run.machines.instances.size(), n)


func test_move_lists_the_same_slots() -> void:
	assert_eq(Flow.action(&"move_machine")["slots"], _floor()["free_slots"])


func test_old_grid_lists_slots_by_shape() -> void:
	Flow.stop()
	Flow.start()
	Run.schematics.grant(StringName(PUMP), &"debug")
	assert_eq((_listed()["slots"] as Array).size(), Run.floor_sys.free_count())
