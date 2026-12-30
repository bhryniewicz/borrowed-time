extends GutTest
# Czesci recznego spustu w Sklepie (autor 28.12.2026): pierwsza trafia sie trudniej niz druga, ale druga tez jest
# rzadka; sama jedna nic nie daje; komplet = przelacznik. Szanse: counter.part_chance_first / part_chance_next.

const Flow := preload("res://tests/fixtures/phase_flow.gd")
const Recorder := preload("res://tests/fixtures/event_recorder.gd")
const COIL := &"trigger_coil"
const KEY := &"release_key"
const DRAWS := 4000
const TOLERANCE := 0.025


func after_each() -> void:
	Flow.stop()


func _buy(id: StringName) -> bool:
	return bool(GameAPI.decide({"id": "buy_counter", "params": {"item": String(id)}})["ok"])


## Czestosc obu czesci na nowych polkach (prawdziwe dane, staly seed).
func _rates() -> Dictionary:
	Rng.set_seed(27)
	var n := {COIL: 0, KEY: 0}
	for i in DRAWS:
		Run.counter.new_stop()
		for id: StringName in n:
			n[id] += int(Run.counter.shelf.has(id))
	return {COIL: n[COIL] / float(DRAWS), KEY: n[KEY] / float(DRAWS)}


func test_first_part_is_harder_second_still_rare() -> void:
	Flow.start()
	var first := float(DB.balance.get_value("counter.part_chance_first"))
	var next := float(DB.balance.get_value("counter.part_chance_next"))
	assert_gt(next, 1.0 - pow(1.0 - first, 2.0), "druga latwiej niz ktorakolwiek pierwsza")
	assert_lt(next, 0.35, "druga nie przychodzi sama")
	var none := _rates()
	assert_almost_eq(none[COIL], first, TOLERANCE)
	assert_almost_eq(none[KEY], first, TOLERANCE)
	Run.effects.apply_effect({"type": "battle_manual_part", "part": "trigger_coil"}, &"counter:trigger_coil")
	var one := _rates()
	assert_eq(one[COIL], 0.0, "kupiona czesc nie wraca")
	assert_almost_eq(one[KEY], next, TOLERANCE)


func test_one_part_gives_no_bonus() -> void:
	Flow.start({"counter.part_chance_first": 1.0})
	Run.blood = 1000
	var state := func() -> String:
		var s: Dictionary = Run.battle.to_json()
		s.erase("trigger")  # lista posiadanych czesci
		return str([s, Run.effects.mods_json(), Run.effects.flags, Run.effects.hooks, Run.effects.machine_boosts])
	var before: String = state.call()
	assert_true(_buy(COIL))
	Run.blood = 1000
	assert_eq(state.call(), before)


func test_same_seed_same_shelves() -> void:
	Flow.start()
	assert_eq(_rates(), _rates())


func test_shown_chance_is_the_rolled_one() -> void:
	Flow.start({"counter.part_chance_first": 0.1, "counter.part_chance_next": 0.6})
	var ids := func() -> Array: return Run.counter.to_json()["part_chances"].map(
		func(p: Dictionary) -> Array: return [p["id"], p["chance"]])
	assert_eq(ids.call(), [["trigger_coil", 0.1], ["release_key", 0.1]])
	Run.effects.apply_effect({"type": "battle_manual_part", "part": "release_key"}, &"perk:x")
	assert_eq(ids.call(), [["trigger_coil", 0.6]])
	Run.effects.apply_effect({"type": "battle_manual_part", "part": "trigger_coil"}, &"perk:y")
	assert_eq(ids.call(), [])


func test_two_shops_make_the_switch() -> void:
	Flow.start({"counter.part_chance_first": 1.0, "counter.part_chance_next": 0.0})
	Run.blood = 1000
	Run.souls = 1000
	assert_true(_buy(COIL))
	assert_eq(BattleReelSystem.BattleTrigger.mode(), "auto", "jedna czesc nic nie zmienia")
	Run.counter.new_stop()
	assert_false(Run.counter.shelf.has(KEY))
	assert_false(_buy(KEY))
	DB.balance.override("counter.part_chance_next", 1.0)
	Run.counter.new_stop()
	assert_true(_buy(KEY))
	assert_eq(BattleReelSystem.BattleTrigger.mode(), "manual")


func test_route_stop_has_new_shelf() -> void:
	for on: bool in [true, false]:
		Flow.start({"phase.route.shop_before": [3], "counter.new_shelf_at_stop": on,
			"counter.part_chance_first": 0.0})
		var rec := Recorder.new(["counter_restocked"])
		DB.balance.override("counter.part_chance_first", 1.0)
		var price := Run.counter.reset_price()
		assert_true(Flow.until(PhaseSystem.OFFER))
		assert_true(Flow.act(&"stay_floor"))
		Flow.go_on()
		assert_eq(Run.phase.phase, PhaseSystem.SHOP)
		assert_eq(Run.counter.shelf.has(COIL) and Run.counter.shelf.has(KEY), on)
		assert_eq(rec.call(&"count", "counter_restocked"), int(on))
		assert_eq(Run.counter.reset_price(), price, "darmowa zmiana nie podnosi ceny resetu")
		rec.call(&"stop")
		Flow.stop()


func test_shelf_size_kept() -> void:
	Flow.start({"counter.part_chance_first": 1.0})
	var size := CounterSystem.shelf_size()
	assert_eq(Run.counter.shelf.size(), size, "czesci mieszcza sie w polce")
	var goods := Run.counter.pool().filter(func(id: StringName) -> bool: return not CounterSystem.is_part(id))
	assert_gt(goods.size(), size, "zwyklych towarow wiecej niz miejsc – platny reset ma co wymienic")
