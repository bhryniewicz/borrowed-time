extends GutTest
# Sklep a pietro (autor 28.12.2026): ile towarow lezy na polce (counter.shelf_by_floor, najwyzej 7) i reset, ktory jest
# tylko w czesci sklepow (counter.reset_chance) i dziala raz na pietro.

const Flow := preload("res://tests/fixtures/phase_flow.gd")
const RESET := &"counter_reset"
const DRAWS := 4000
const TOLERANCE := 0.025
const MAX_GOODS := 7


func after_each() -> void:
	Flow.stop()


## Kolejny Sklep na pietrze `floor_no` (sama polka, bez przechodzenia trasy).
func _shop(floor_no: int) -> void:
	Run.phase.depth = floor_no
	Run.counter.new_stop()


func _start(overrides: Dictionary = {}) -> void:
	Flow.start({"counter.part_chance_first": 0.0}.merged(overrides, true))
	Run.blood = 100000


func _state() -> String:
	return GameAPI.snapshot()["run"]["counter"]["reset_state"]


func test_shelf_grows_with_floor_up_to_seven() -> void:
	_start()
	var table: Array = DB.balance.get_value("counter.shelf_by_floor")
	assert_lte(int(table.max()), MAX_GOODS)
	assert_eq(int(DB.balance.get_value("counter.shelf_max")), MAX_GOODS)
	assert_eq(CounterSystem.validate(), [] as Array[String])
	for i in table.size() + 2:
		_shop(i + 1)
		var want := int(table[mini(i, table.size() - 1)])
		var j := Run.counter.to_json()
		assert_eq(int(j["shelf_size"]), want, "pietro %d" % (i + 1))
		assert_eq((j["items"] as Array).size(), mini(want, Run.counter.pool().filter(
			func(id: StringName) -> bool: return not CounterSystem.is_part(id)).size()))


func test_first_shelf_uses_floor_one() -> void:
	_start({"counter.shelf_by_floor": [2, 5]})
	assert_eq(Run.counter.shelf.size(), 2)


func test_reset_chance_is_the_data_chance() -> void:
	_start({"counter.reset_chance": 0.5})
	Rng.set_seed(27)
	var n := 0
	for i in DRAWS:
		_shop(1)
		n += int(Run.counter.reset_here)
	assert_almost_eq(n / float(DRAWS), 0.5, TOLERANCE)


func test_shop_without_reset_has_no_action() -> void:
	_start({"counter.reset_chance": 0.0})
	assert_eq(_state(), "none")
	assert_eq(Flow.action(RESET), {})
	assert_false(Flow.act(RESET))
	assert_eq(Run.counter.resets, 0)
	assert_eq(Run.counter.can_reset()["why"], CounterSystem.WHY_NO_RESET_HERE)


func test_one_reset_per_floor_also_in_next_shop() -> void:
	_start()
	_shop(2)
	assert_eq(_state(), "available")
	assert_true(Flow.act(RESET))
	for i in 2:
		assert_eq(_state(), "used")
		assert_eq(Flow.action(RESET)["why_disabled"], CounterSystem.WHY_RESET_USED)
		assert_false(Flow.act(RESET))
		_shop(2)
	assert_eq(Run.counter.resets, 1)
	_shop(3)
	assert_eq(_state(), "available")
	assert_true(Flow.act(RESET))
	assert_eq(Run.counter.resets, 2)


func test_save_keeps_reset_state() -> void:
	_start()
	assert_true(Flow.act(RESET))
	var d: Dictionary = JSON.parse_string(JSON.stringify(Save.run_to_dict()))
	assert_true(bool(GameAPI.resume_from_save(d)["ok"]))
	assert_eq(_state(), "used")


func test_validate_catches_bad_shelf() -> void:
	DB.balance.override("counter.shelf_by_floor", [3, MAX_GOODS + 1])
	DB.balance.override("counter.reset_chance", 1.5)
	assert_eq(CounterSystem.validate().size(), 2)


func test_extra_slot_item_is_gone() -> void:
	assert_eq(DB.counter_item(&"floor_slot"), {})
