extends GutTest
# Trasa pietra (FloorRoute, pole PhaseSystem.route): wezly z planu, stany, zdarzenia, przystanek Sklepu, boty, zapis.

const Flow := preload("res://tests/fixtures/phase_flow.gd")
const Recorder := preload("res://tests/fixtures/event_recorder.gd")
const Route := preload("res://scripts/systems/floor_route.gd")
const NAMES := ["route_changed", "route_node_entered", "phase_changed", "room_transition", "wave_started"]

var rec: RefCounted


func before_each() -> void:
	rec = Recorder.new(NAMES)
	Flow.start()


func after_each() -> void:
	rec.call(&"stop")
	Flow.stop()


func _snap() -> Dictionary:
	return GameAPI.snapshot()["run"]["phase"]


func _col(field: String) -> Array:
	return _snap()["route"].map(func(n: Dictionary) -> Variant: return n[field])


func _stay() -> void:
	assert_true(Flow.until(PhaseSystem.OFFER))
	assert_true(Flow.act(&"stay_floor"))


func test_nodes_from_plan() -> void:
	assert_eq(_col("kind"), ["battle", "mini_boss", "battle", "shop", "mini_boss"])
	assert_eq(_col("index"), [0, 1, 2, 3, 4])
	assert_eq(_col("wave"), [1, 2, 3, 4, 4])
	assert_eq(_col("count"), [3, 2, 1, 0, 1])
	assert_eq(_col("state"), ["current", "next", "locked", "locked", "locked"])
	assert_eq(_snap()["entries"].size(), 4, "plan walk bez zmian")


func test_states_follow_progress() -> void:
	assert_true(Flow.until(PhaseSystem.OFFER))
	assert_eq(_col("state"), ["done", "done", "next", "locked", "locked"], "przy ofercie bez biezacego")
	assert_true(Flow.act(&"stay_floor"))
	assert_eq(_col("state"), ["done", "done", "next", "locked", "locked"], "czeka w oproznionej sali")
	assert_true(Flow.act(&"advance_room"))
	assert_eq(_col("state"), ["done", "done", "current", "next", "locked"])
	assert_true(Flow.until(PhaseSystem.SHOP))
	assert_eq(_col("state"), ["done", "done", "done", "current", "next"])
	assert_true(Flow.act(&"leave_shop"))
	assert_eq(_col("state"), ["done", "done", "done", "done", "current"])


func test_last_floor_ends_with_boss() -> void:
	_stay()
	assert_true(Flow.until(PhaseSystem.OFFER))
	assert_true(Flow.act(&"descend_floor"))
	assert_eq(_col("kind"), ["battle", "shop", "boss"])
	assert_true(Flow.until(PhaseSystem.HORDE))
	Flow.until(&"nigdy")
	assert_false(Run.is_alive)
	var last: Dictionary = rec.call(&"of", "route_changed").back()
	assert_eq(last["current"], -1)
	assert_eq(last["route"].map(func(n: Dictionary) -> String: return n["state"]), ["done", "done", "done"])


func test_shop_stop_waits_and_sells() -> void:
	_stay()
	assert_true(Flow.until(PhaseSystem.SHOP))
	assert_true(bool(_snap()["untimed"]))
	assert_eq(Run.phase.mode(), PhaseSystem.MODE_PREP)
	GameAPI.advance(DB.balance.s_to_ticks(120.0))
	assert_eq(Run.phase.phase, PhaseSystem.SHOP, "bez limitu")
	assert_eq(Run.chute.waiting().size(), 0)
	Run.blood = 100000
	Run.souls = 100000
	Run.scrap = 1000
	var buys := GameAPI.available_actions().filter(func(a: Dictionary) -> bool:
		return a["id"] == &"buy_counter" and a["enabled"])
	assert_gt(buys.size(), 0)
	assert_true(bool(GameAPI.decide({"id": buys[0]["id"], "params": buys[0]["params"]})["ok"]))
	assert_false(Flow.act(&"start_horde"), "najpierw wyjscie ze Sklepu")
	assert_true(Flow.act(&"leave_shop"))
	assert_eq(Run.phase.phase, PhaseSystem.HORDE_READY)
	assert_true(Flow.action(&"leave_shop").is_empty(), "poza przystankiem akcji nie ma")
	assert_false(Flow.act(&"leave_shop"))


func test_events() -> void:
	var first: Dictionary = rec.call(&"of", "route_node_entered")[0]
	assert_eq(first, {"depth": 1, "index": 0, "nodes": 5, "kind": "battle", "wave": 1, "count": 3})
	_stay()
	assert_true(Flow.until(PhaseSystem.HORDE))
	assert_true(Flow.until(PhaseSystem.OFFER))
	assert_true(Flow.act(&"descend_floor"))
	var entered: Array = rec.call(&"of", "route_node_entered").map(func(p: Dictionary) -> Array:
		return [int(p["depth"]), int(p["index"]), str(p["kind"])])
	assert_eq(entered, [[1, 0, "battle"], [1, 1, "mini_boss"], [1, 2, "battle"], [1, 3, "shop"], [1, 4, "mini_boss"],
		[2, 0, "battle"]])
	var seen := {}
	for p: Dictionary in rec.call(&"of", "route_changed"):
		var sig := JSON.stringify(p)
		assert_false(seen.has(sig), "route_changed tylko przy zmianie")
		seen[sig] = true
	assert_eq(rec.call(&"of", "room_transition").size(), 3, "jedno przejscie na sale, Sklep nie dodaje")


func test_placement_from_balance() -> void:
	var plan: Array = [{"kind": "wave"}, {"kind": "horde"}, {"kind": "wave"}, {"kind": "horde"}]
	var where := func(list: Array, every: int, depth: int) -> Array:
		DB.balance.override("phase.route.shop_before", list)
		DB.balance.override("phase.route.shop_every_floors", every)
		return range(plan.size()).filter(func(i: int) -> bool: return Route.shop_before(plan, i, depth))
	assert_eq(where.call(["last"], 1, 1), [3])
	assert_eq(where.call(["every_horde"], 1, 1), [1, 3])
	assert_eq(where.call([3], 1, 1), [2])
	assert_eq(where.call(["last"], 0, 1), [])
	assert_eq(where.call(["last"], 2, 1), [])
	assert_eq(where.call(["last"], 2, 2), [3])
	assert_false(Route.shop_before([{"kind": "horde"}], 0, 1), "nie przed pierwszym wpisem")


func test_validate() -> void:
	assert_eq(Route.validate(), [] as Array[String])
	DB.balance.override("phase.route.shop_before", ["gdzies", 1])
	assert_eq(Route.validate().size(), 2)


func test_shop_before_small_wave_then_break() -> void:
	Flow.stop()
	Flow.start({"phase.route.shop_before": [3]})
	_stay()
	assert_true(Flow.act(&"advance_room"))
	assert_eq(Run.phase.phase, PhaseSystem.SHOP)
	assert_true(Flow.act(&"leave_shop"))
	assert_eq(Run.phase.phase, PhaseSystem.BREAK)
	assert_true(Run.phase.is_untimed())


func _counter_why() -> Array:
	return GameAPI.available_actions().filter(func(a: Dictionary) -> bool: return a["kind"] == GameAPI.KIND_COUNTER) \
		.map(func(a: Dictionary) -> StringName: return a["why_disabled"])


func test_shop_only_on_route_switch() -> void:
	assert_false(_counter_why().has(Route.WHY_ON_ROUTE), "wylaczone: zakupy takze poza przystankiem")
	Flow.stop()
	assert_true(Route.only_on_route(), "dane gry: decyzja autora z 26.12.2026")
	Flow.start({"phase.route.shop_only_on_route": true})
	var whys := _counter_why()
	assert_gt(whys.size(), 0)
	assert_eq(whys.count(Route.WHY_ON_ROUTE), whys.size())
	_stay()
	assert_true(Flow.until(PhaseSystem.SHOP))
	assert_false(_counter_why().has(Route.WHY_ON_ROUTE))


func test_save_in_shop() -> void:
	_stay()
	assert_true(Flow.until(PhaseSystem.SHOP))
	assert_eq(GameAPI.run_save_block(), &"")
	var before := JSON.stringify(Run.snapshot())
	var copy: Dictionary = JSON.parse_string(JSON.stringify(Save.run_to_dict()))
	assert_true(bool(GameAPI.resume_from_save(copy)["ok"]))
	assert_eq(JSON.stringify(Run.snapshot()), before)
	var n: int = rec.call(&"of", "route_node_entered").size()
	assert_true(Flow.act(&"leave_shop"))
	assert_eq(rec.call(&"of", "route_node_entered").size(), n + 1)


func test_base_bot_leaves_shop() -> void:
	_stay()
	assert_true(Flow.until(PhaseSystem.SHOP))
	var bot := BotBase.new()
	bot.phase_step()
	assert_eq(Run.phase.phase, PhaseSystem.HORDE)
