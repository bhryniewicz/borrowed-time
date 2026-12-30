extends GutTest
# Przystanek „Co dalej?” (RoomChoice, faza choice): miejsce na trasie, drzwi, wybor przez GameAPI, zamiana sali,
# tajemnica na pasku, zegar, zapis, boty, automatyczny wybor bez ekranu.

const Flow := preload("res://tests/fixtures/phase_flow.gd")
const Recorder := preload("res://tests/fixtures/event_recorder.gd")
const Gen := preload("res://scripts/systems/floor_gen.gd")
const Route := preload("res://scripts/systems/floor_route.gd")
const Choice := preload("res://scripts/systems/room_choice.gd")
const NAMES := ["choice_offered", "choice_picked", "route_changed", "route_node_entered", "wave_started",
	"side_deal_declined", "life_settled"]
const PICK: StringName = &"choice_pick"
const PATH := "phase.route.choice."
const SEEDS := 200
const DEPTHS := 5
## Sala, drzwi zamiast drugiej sali, sala, horda.
const PLAN := [
	{"kind": "wave", "count": 3, "stops": [], "template": "standard"},
	{"kind": "wave", "count": 8, "stops": ["choice"], "template": "swarm", "spawn_batch": 3, "spawn_every_s": 3},
	{"kind": "wave", "count": 2, "stops": [], "template": "standard"},
	{"kind": "horde", "count": 1, "stops": [], "template": ""},
]

## Trasa PLAN, gdy w miejscu „Co dalej?” trwa wybrany pokoj.
const PICKED := ["battle:done", "choice:current", "battle:next", "mini_boss:locked"]

var rec: RefCounted
var _floors: Dictionary


func before_each() -> void:
	_floors = DB.floors
	rec = Recorder.new(NAMES)


func after_each() -> void:
	GameAPI.clock_ui = false
	rec.call(&"stop")
	Flow.stop()
	DB.floors = _floors


func _of(event: String) -> Array:
	return rec.call(&"of", event)


func _snap() -> Dictionary:
	return GameAPI.snapshot()["run"]["phase"]


func _kinds() -> Array:
	return _snap()["route"].map(func(n: Dictionary) -> String: return "%s:%s" % [n["kind"], n["state"]])


## Staje na wyborze; `only` – jedyne drzwi puli (i zapasowa sala, bo drzwi musza byc dwoje).
func _open(only: String = "", overrides: Dictionary = {}, plan: Array = PLAN) -> void:
	var o := overrides.duplicate()
	if only != "":
		var pool: Dictionary = DB.balance.get_value(PATH + "pool")
		var spare := "trickle" if only != "trickle" else "standard"
		o[PATH + "pool"] = {only: pool[only], spare: pool[spare]}
	Flow.start(o, [plan, plan])
	assert_true(Flow.until(PhaseSystem.CHOICE))


func _pick(id: String) -> Dictionary:
	for o: Dictionary in _snap()["choice"]["options"]:
		if o["id"] == id:
			return GameAPI.decide({"id": PICK, "params": {"index": o["index"]}})
	return {"ok": false}


# --- trasa -----------------------------------------------------------------------------------------------------

func test_placement_rules() -> void:
	var bad: Array[String] = []
	var early := 0
	for s in SEEDS:
		Rng.set_seed(s)
		for depth in range(1, DEPTHS + 1):
			var plan := Gen.make_floor(depth)
			var at: Array = range(plan.size()).filter(func(i: int) -> bool: return plan[i]["stops"].has(Route.CHOICE))
			if at.size() != 1:
				bad.append("seed %d pietro %d: %s" % [s, depth, at])
				continue
			var e: Dictionary = plan[at[0]]
			early += int(at[0] < 2)
			if at[0] < 1 or e["kind"] != "wave" or e["stops"] != [Route.CHOICE]:
				bad.append("seed %d pietro %d: wpis %d" % [s, depth, at[0]])
	assert_eq(bad, [] as Array[String])
	assert_lt(early, SEEDS, "przed druga fala tylko z braku miejsca")


func test_choice_does_not_move_the_rest_of_route() -> void:
	DB.balance.override(PATH + "mystery.route.chance", 0.0)  # „?” omija drzwi, wiec jego miejsce od nich zalezy
	DB.balance.override("phase.route.encounters.enabled", false)  # spotkania staja w salach, ktore zostaly wolne
	Rng.set_seed(4)
	var with := range(1, DEPTHS + 1).map(func(d: int) -> Array: return Gen.make_floor(d))
	DB.balance.override(PATH + "enabled", false)
	Rng.set_seed(4)
	var without := range(1, DEPTHS + 1).map(func(d: int) -> Array: return Gen.make_floor(d))
	assert_ne(JSON.stringify(with), JSON.stringify(without))
	for plan: Array in with:
		for e: Dictionary in plan:
			e["stops"].erase(Route.CHOICE)
	assert_eq(JSON.stringify(with), JSON.stringify(without))


func test_route_keeps_the_secret() -> void:
	Flow.start({}, [PLAN, PLAN])
	assert_eq(_kinds(), ["battle:current", "choice:next", "battle:locked", "mini_boss:locked"])
	assert_true(Flow.until(PhaseSystem.CHOICE))
	assert_eq(_kinds(), ["battle:done", "choice:current", "battle:next", "mini_boss:locked"])
	assert_eq([_snap()["route"][1]["room"], _snap()["route"][1]["count"]], ["", 0], "bez podpowiedzi")
	assert_eq(_of("route_node_entered").back()["kind"], "choice")
	assert_eq(_snap()["choice"]["picked"], -1)


# --- wybor -----------------------------------------------------------------------------------------------------

func test_offer_contract() -> void:
	_open()
	var c: Dictionary = _snap()["choice"]
	assert_true(c["open"])
	assert_between(c["options"].size(), 2, 3)
	var ids: Array = c["options"].map(func(o: Dictionary) -> String: return o["id"])
	for o: Dictionary in c["options"]:
		assert_eq(ids.count(o["id"]), 1, "drzwi sie nie powtarzaja")
		assert_ne(tr(o["name_key"]), o["name_key"])
		assert_ne(tr(o["desc_key"]), o["desc_key"])
		assert_eq(o["count"] > 0, o["kind"] == "battle")
	assert_eq(_of("choice_offered"), [{"depth": 1, "wave": 2, "options": c["options"]}])
	assert_eq(GameAPI.overlay(), Hourglass.PAUSE_PHASE_CHOICE)
	var acts := GameAPI.available_actions()
	assert_eq(acts.map(func(a: Dictionary) -> StringName: return a["id"]),
		ids.map(func(_i: String) -> StringName: return PICK) + [&"open_menu"])
	assert_eq(acts[0]["preview"], c["options"][0])
	assert_false(bool(GameAPI.decide({"id": PICK, "params": {"index": 7}})["ok"]))
	var sand := Run.sand_ticks
	GameAPI.advance(400)
	assert_eq(Run.sand_ticks, sand, "zegar stoi")
	assert_eq(Run.phase.phase, PhaseSystem.CHOICE)


func test_battle_door_changes_the_room() -> void:
	_open("elite")
	assert_true(bool(_pick("elite")["ok"]))
	assert_eq(Run.phase.phase, PhaseSystem.BREAK)
	assert_false(Hourglass.is_paused())
	assert_eq(_kinds(), PICKED)
	var e := Run.phase.entry()
	assert_eq([e["template"], int(e["count"]), int(e["elite"])], ["elite", 8, 3])
	assert_false(e.has("spawn_batch"), "tempo roju nie zostaje")
	var p: Dictionary = _of("choice_picked")[0]
	assert_eq([p["id"], p["kind"], p["wave"], p["waves"]], ["elite", "battle", 2, 4])
	assert_true(Flow.act(&"start_wave"))
	assert_eq(_of("wave_started").back()["template"], "elite")
	assert_false(bool(GameAPI.decide({"id": PICK, "params": {"index": 0}})["ok"]), "raz")


func test_shop_door_replaces_the_room() -> void:
	_open("shop")
	var total: int = Run.phase.waves_in_run()
	assert_true(bool(_pick("shop")["ok"]))
	assert_eq(Run.phase.phase, PhaseSystem.SHOP)
	assert_eq(_kinds(), PICKED)
	assert_eq(Run.phase.plan.size(), 3)
	assert_eq(Run.phase.waves_in_run(), total - 1)
	assert_true(Flow.act(&"leave_shop"))
	assert_eq(Run.phase.phase, PhaseSystem.BREAK)
	assert_eq(int(Run.phase.entry()["count"]), 2, "od razu nastepna sala")
	assert_true(Flow.until(PhaseSystem.HORDE_READY), "pietro da sie skonczyc")


func test_event_door() -> void:
	_open("event", {"phase.route.event.enabled": true, "phase.route.firms.from_floor": 1})
	assert_true(bool(_pick("event")["ok"]))
	assert_eq(Run.phase.phase, PhaseSystem.EVENT)
	assert_true(Hourglass.is_paused_by(Hourglass.PAUSE_SIDE_DEAL))
	assert_eq(_kinds(), PICKED)
	assert_true(Flow.act(&"side_deal_decline"))
	assert_eq(Run.phase.phase, PhaseSystem.BREAK)
	assert_false(Hourglass.is_paused())


## Decyzja autora 29.12.2026: przystanek zamienia sie w wybrany pokoj, trasa zostaje, jaka byla.
func test_every_door_plays_in_place_of_the_stop() -> void:
	var pool: Dictionary = DB.balance.get_value(PATH + "pool")
	for id: String in pool:
		_open(id, {"phase.route.event.enabled": true, "phase.route.firms.from_floor": 1})
		var kind := str(pool[id]["kind"])
		var before: Array = _snap()["route"]
		var entered := _of("route_node_entered").size()
		assert_true(bool(_pick(id)["ok"]), id)
		_check_in_place(before, kind, id)
		if kind == "battle":
			assert_eq(_snap()["route"][1]["count"], int(Run.phase.entry()["count"]), id)
			assert_true(Flow.act(&"start_wave"))
			_check_in_place(before, kind, id + " w walce")
		var copy: Dictionary = JSON.parse_string(JSON.stringify(Save.run_to_dict()))
		assert_true(bool(GameAPI.resume_from_save(copy)["ok"]), id)
		_check_in_place(before, kind, id + " po wczytaniu")
		assert_eq(_of("route_node_entered").size(), entered, "%s: ten sam wezel" % id)
		assert_eq(_of("route_changed").back()["route"][1]["room"], kind, id)
		assert_true(Flow.until(PhaseSystem.BREAK), id)
		assert_eq(_kinds(), ["battle:done", "choice:done", "battle:current", "mini_boss:next"], id)
		assert_eq(_snap()["route"][1]["room"], kind, id)
		assert_eq(_of("route_node_entered").back()["index"], 2, id)
		assert_true(Flow.until(PhaseSystem.HORDE_READY), id)
		assert_eq(_kinds(), ["battle:done", "choice:done", "battle:done", "mini_boss:current"], id)
		Flow.stop()


func _check_in_place(before: Array, room: String, what: String) -> void:
	var now: Array = _snap()["route"]
	assert_eq(now.size(), before.size(), what + ": dlugosc trasy")
	assert_eq(_kinds(), PICKED, what)
	assert_eq([now[1]["index"], now[1]["room"], now[1]["firm"]], [1, room, ""], what)


func test_no_shop_door_before_another_choice() -> void:
	var plan := PLAN.duplicate(true)
	plan[2]["stops"] = ["choice"]
	_open("", {}, plan)
	assert_false(Choice._doors(Run.phase).has("shop"))


func test_shop_and_event_only_when_they_make_sense() -> void:
	var plan := PLAN.duplicate(true)
	plan[2]["stops"] = ["event", "shop"]
	_open("", {"phase.route.event.enabled": true, "phase.route.firms.from_floor": 1}, plan)
	assert_eq(Choice._doors(Run.phase), ["standard", "swarm", "trickle", "elite"], "stoja juz przed nastepna sala")
	Flow.stop()
	_open()
	assert_eq(Choice._doors(Run.phase), ["standard", "swarm", "trickle", "elite", "shop"], "bez firmy")


func test_stops_before_next_room_stay_in_order() -> void:
	var plan := PLAN.duplicate(true)
	plan[2]["stops"] = ["event"]
	_open("shop", {"phase.route.event.enabled": true, "phase.route.firms.from_floor": 1}, plan)
	assert_true(bool(_pick("shop")["ok"]))
	assert_true(Flow.act(&"leave_shop"))
	assert_eq(Run.phase.phase, PhaseSystem.EVENT)
	assert_true(Flow.act(&"side_deal_decline"))
	assert_eq(Run.phase.phase, PhaseSystem.BREAK)


func test_too_few_doors_skip_the_stop() -> void:
	Flow.start({PATH + "pool": {"shop": DB.balance.get_value(PATH + "pool.shop")}}, [PLAN, PLAN])
	assert_true(Flow.until(PhaseSystem.BREAK))
	assert_eq(_of("choice_offered").size(), 0)
	assert_eq(_kinds(), PICKED, "zwykla sala w miejscu drzwi")


func test_same_seed_same_doors() -> void:
	_open()
	var first: Array = _snap()["choice"]["options"]
	Flow.stop()
	_open()
	assert_eq(_snap()["choice"]["options"], first)


func test_door_weights() -> void:
	_open()
	var hits := {}
	var n := 3000
	for _i in n:
		assert_true(Run.phase.choice.open(Run.phase))
		var id: String = Run.phase.choice.options[0]["id"]
		hits[id] = int(hits.get(id, 0)) + 1
	assert_almost_eq(hits["shop"] / float(n), 3.0 / 11.0, 0.03, "pierwsze drzwi z wag puli (bez oferty)")


# --- zapis, boty, ekran ----------------------------------------------------------------------------------------

func test_save_during_and_after_choice() -> void:
	_open("shop")
	assert_eq(GameAPI.run_save_block(), &"")
	for id: String in ["", "shop"]:
		if id != "":
			assert_true(bool(_pick(id)["ok"]))
		var before := JSON.stringify(Run.snapshot())
		var copy: Dictionary = JSON.parse_string(JSON.stringify(Save.run_to_dict()))
		assert_true(bool(GameAPI.resume_from_save(copy)["ok"]))
		assert_eq(JSON.stringify(Run.snapshot()), before)
	assert_eq(Run.phase.phase, PhaseSystem.SHOP)
	assert_eq(Run.phase.choice.rooms_skipped, 1)


func test_end_life_during_choice_releases_clock() -> void:
	_open()
	GameAPI.end_life(&"test")
	assert_false(Hourglass.is_paused())


func test_bot_picks() -> void:
	_open()
	BotBase.new(3).phase_step()
	assert_eq(_of("choice_picked").size(), 1)
	assert_ne(Run.phase.phase, PhaseSystem.CHOICE)


func test_auto_pick_only_with_screen_and_flag() -> void:
	_open("", {PATH + "auto_pick_on_screen": true})
	GameAPI.advance(3)
	assert_eq(Run.phase.phase, PhaseSystem.CHOICE, "bez ekranu wybiera bot")
	GameAPI.clock_ui = true
	assert_true(bool(GameAPI.decide({"id": "open_menu"})["ok"]))
	GameAPI.advance(3)
	assert_eq(Run.phase.phase, PhaseSystem.CHOICE, "menu czeka")
	assert_true(bool(GameAPI.decide({"id": "resume"})["ok"]))
	DB.balance.override(PATH + "auto_pick_on_screen", false)
	GameAPI.advance(3)
	assert_eq(Run.phase.phase, PhaseSystem.CHOICE, "flaga wylaczona: czeka na UI")
	DB.balance.override(PATH + "auto_pick_on_screen", true)
	GameAPI.advance(1)
	assert_ne(Run.phase.phase, PhaseSystem.CHOICE)
	assert_eq(_of("choice_picked")[0]["index"], 0)


func test_validate() -> void:
	assert_eq(Choice.validate(), [] as Array[String])
	DB.balance.override(PATH + "doors_max", 4)
	DB.balance.override(PATH + "pool", {"x": {"kind": "piekarnia", "weight": 1}})
	assert_eq(Choice.validate().filter(func(e: String) -> bool: return not e.contains("mystery")).size(), 3)
