extends GutTest
# Losowa trasa pietra (FloorGen) i drzwi oferty na boku (choose_event_door): determinizm, reguly ukladu, szablony sal,
# wybor drzwi, przelacznik stalego ukladu, zapis, boty.

const Flow := preload("res://tests/fixtures/phase_flow.gd")
const Recorder := preload("res://tests/fixtures/event_recorder.gd")
const Gen := preload("res://scripts/systems/floor_gen.gd")
const Route := preload("res://scripts/systems/floor_route.gd")
const NAMES := ["floor_generated", "event_doors_offered", "event_door_chosen", "side_deal_offered",
	"side_deal_declined", "route_changed", "screen_opened", "screen_closed", "wave_started", "victim_arrived"]
const DOOR: StringName = &"choose_event_door"
const DECLINE: StringName = &"side_deal_decline"
const SEEDS := 200
const DEPTHS := 5

var rec: RefCounted
var _floors: Dictionary


func before_each() -> void:
	_floors = DB.floors
	rec = Recorder.new(NAMES)


func after_each() -> void:
	rec.call(&"stop")
	Flow.stop()
	DB.floors = _floors


## Zycie na prawdziwych planach (data/floors.json).
func _life(life_seed: int, overrides: Dictionary = {}) -> void:
	GameAPI.max_ticks = 0
	GameAPI.start_life({"seed": life_seed, "overrides": overrides})


## Male plany z oferta zaraz po pierwszej fali.
func _event(overrides: Dictionary = {}, life_seed: int = Flow.SEED) -> void:
	Flow.start({"phase.route.event.enabled": true, "phase.route.event.before": [2],
		"side_deals.doors.single_chance": 0.0}.merged(overrides, true), Flow.PLANS, life_seed)
	assert_true(Flow.until(PhaseSystem.EVENT))


func _of(event: String) -> Array:
	return rec.call(&"of", event)


func _choose(door: String) -> Dictionary:
	return GameAPI.decide({"id": DOOR, "params": {"door": door}})


func _deals() -> Dictionary:
	return GameAPI.snapshot()["run"]["side_deals"]


static func _shape(plan: Array) -> String:
	return JSON.stringify(plan.map(func(e: Dictionary) -> Array: return [e["kind"], e["stops"]]))


## Plan bez skladu fali, ktory WavePaths dopisuje dopiero na pietrze.
static func _bare(plan: Array) -> String:
	return JSON.stringify(plan.map(func(e: Dictionary) -> Dictionary:
		var out := e.duplicate()
		for key: String in ["paths", "spawns", "boss_path"]:
			out.erase(key)
		return out))


# --- generator -------------------------------------------------------------------------------------------------

func test_same_seed_same_route() -> void:
	_life(5)
	assert_eq(Run.phase.floor_plans.size(), DEPTHS)
	var first := JSON.stringify(Run.phase.floor_plans)
	assert_eq(_bare(Run.phase.plan), _bare(Run.phase.floor_plans[0]))
	GameAPI.end_life(&"test")
	# Inny balans walki i inne losowania w pozostalych strumieniach – trasa ta sama.
	_life(5, {"phase.floor_time_s.min": 700, "reels.visit.delay_s": 1.0})
	for _i in 7:
		Rng.randf(&"phase")
	assert_eq(JSON.stringify(Run.phase.floor_plans), first)


func test_seeds_differ() -> void:
	var shapes := {}
	for s in 40:
		Rng.set_seed(s)
		shapes[_shape(Gen.make_floor(2))] = true
	assert_gt(shapes.size(), 20, "uklady pietra 2 w 40 seedach")


func test_layout_rules() -> void:
	var g: Dictionary = DB.balance.get_value("phase.route.gen")
	var seen_templates := {}
	var bad: Array[String] = []
	for s in SEEDS:
		Rng.set_seed(s)
		for depth in range(1, DEPTHS + 1):
			for why in _broken_rules(Gen.make_floor(depth), depth, g, seen_templates):
				bad.append("seed %d pietro %d: %s" % [s, depth, why])
	assert_eq(bad, [] as Array[String])
	assert_eq(seen_templates.size(), Gen.templates().size(), "kazdy szablon sie trafia")


func _broken_rules(plan: Array, depth: int, g: Dictionary, seen: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var n := plan.size()
	var hordes: Array = range(n).filter(func(i: int) -> bool: return plan[i]["kind"] == "horde")
	var shops: Array = range(n).filter(func(i: int) -> bool: return plan[i]["stops"].has(Route.SHOP))
	var events: Array = range(n).filter(func(i: int) -> bool: return plan[i]["stops"].has(Route.EVENT))
	var rows: Array = g["battles"]
	var span: Array = rows[mini(depth, rows.size()) - 1]
	if n - 2 < int(span[0]) or n - 2 > int(span[1]):
		out.append("liczba sal %d" % (n - 2))
	if hordes.size() != 2 or int(hordes[1]) != n - 1:
		return ["hordy %s z %d" % [hordes, n]]
	var mini_at: int = hordes[0]
	if mini_at + 1 <= n * 0.5 or n - 1 - mini_at - 1 < int(g["mini_gap_end"]):
		out.append("mini-boss na %d z %d" % [mini_at + 1, n])
	if shops.is_empty() or shops.size() > 2 or int(shops[0]) < 2:
		out.append("sklepy %s" % [shops])
	if shops.size() == 2 and int(shops[1]) - int(shops[0]) < int(g["shop"]["gap"]):
		out.append("sklepy za blisko %s" % [shops])
	if events.size() > 2 or events.any(func(i: int) -> bool: return i < 1 or i == n - 1 or shops.has(i)):
		out.append("eventy %s, sklepy %s" % [events, shops])
	if events.size() == 2 and (int(events[0]) > mini_at or int(events[1]) <= mini_at
			or int(events[1]) - int(events[0]) < int(g["event"]["gap"])):
		out.append("eventy %s, mini %d" % [events, mini_at])
	var before := ""
	for i in n:
		var e: Dictionary = plan[i]
		if e["kind"] == "horde":
			continue
		var id: String = e["template"]
		seen[id] = true
		if int(e["count"]) < int(g["min_count"]) or (id != Gen.STANDARD and id == before) \
				or (depth == 1 and i == 0 and id != Gen.STANDARD):
			out.append("sala %d: %s po %s, %d stworow" % [i, id, before, e["count"]])
		if (id == "elite") != (int(e.get("elite", 0)) > 0):
			out.append("sala %d: elita" % i)
		before = id
	return out


## Suma malych fal srednio jak w stalym planie (losowanie nie zmienia budzetu pietra).
func test_budget_kept_on_average() -> void:
	for depth in range(1, DEPTHS + 1):
		var base := 0
		for e: Dictionary in PhaseSystem.plan_of(depth):
			base += int(e["count"])
		var sum := 0
		for s in SEEDS:
			Rng.set_seed(s)
			for e: Dictionary in Gen.make_floor(depth):
				sum += int(e["count"])
		assert_almost_eq(sum / float(SEEDS) / base, 1.0, 0.08, "pietro %d" % depth)


func test_stop_counts_follow_weights() -> void:
	var hits := [0, 0, 0]
	var n := 3000
	Rng.set_seed(3)
	for _i in n:
		hits[Gen._roll_count("event.count", 1)] += 1
	var row: Array = DB.balance.get_value("phase.route.gen.event.count")[0]
	for k in row.size():
		assert_almost_eq(hits[k] / float(n), float(row[k]), 0.03)


func test_event_and_shop_switches() -> void:
	DB.balance.override("phase.route.event.enabled", false)
	DB.balance.override("phase.route.shop_every_floors", 2)
	for s in 30:
		Rng.set_seed(s)
		assert_false(_shape(Gen.make_floor(1)).contains(Route.EVENT))
		assert_false(_shape(Gen.make_floor(1)).contains(Route.SHOP))
		assert_true(_shape(Gen.make_floor(2)).contains(Route.SHOP))


func test_switch_off_keeps_static_layout() -> void:
	_life(5, {"phase.route.random": false})
	assert_eq(Run.phase.floor_plans, [])
	assert_eq(_bare(Run.phase.plan), _bare(PhaseSystem.plan_of(1)))
	assert_eq(Run.phase.route_nodes().map(func(n: Dictionary) -> String: return n["kind"]), ["battle", "battle", "event",
		"battle", "mini_boss", "battle", "battle", "shop", "mini_boss"])
	assert_eq(_of("floor_generated").size(), 0)


func test_route_and_events_match_plan() -> void:
	_life(8)
	var made := _of("floor_generated")
	assert_eq(made.map(func(p: Dictionary) -> int: return p["depth"]), range(1, DEPTHS + 1))
	var want: Array = []
	for e: Dictionary in Run.phase.plan:
		want.append_array(e["stops"])
		want.append("battle" if e["kind"] == "wave" else "mini_boss")
	var route: Array = GameAPI.snapshot()["run"]["phase"]["route"]
	assert_eq(route.map(func(n: Dictionary) -> String: return n["kind"]), want)
	assert_eq(route[0]["template"], Gen.STANDARD)
	assert_eq(route.back()["template"], "")
	var total := 0
	for p: Dictionary in made:
		total += int(p["waves"])
	assert_eq(Run.phase.waves_in_run(), total)


func test_templates_drive_spawns() -> void:
	var plans := [[{"kind": "wave", "count": 5, "spawn_batch": 3, "spawn_every_s": 2, "elite": 2,
		"elite_weight": "hardened", "template": "elite", "stops": []}, {"kind": "horde", "count": 1}]]
	Flow.start({}, plans)
	assert_true(Flow.act(&"start_wave"))
	GameAPI.advance(1)
	assert_eq(Run.phase.to_spawn, 2, "pierwsza paczka = spawn_batch wpisu")
	GameAPI.advance(DB.balance.s_to_ticks(2.0))
	assert_eq(Run.phase.to_spawn, 0, "druga po spawn_every_s wpisu")
	assert_true(Flow.until(PhaseSystem.HORDE_READY))
	var weights := _of("victim_arrived").map(func(p: Dictionary) -> String: return str(p["weight"]))
	assert_eq(weights.slice(0, 2), ["hardened", "hardened"])
	assert_eq(_of("wave_started")[0]["template"], "elite")
	assert_eq(Run.chute.elite_left, 0)


func test_validate() -> void:
	assert_eq(Gen.validate(), [] as Array[String])
	assert_eq(PhaseSystem.validate(), [] as Array[String])
	DB.balance.override("phase.route.gen.shop.gap", 0)
	DB.balance.override("phase.route.gen.battles", [[5, 4]])
	assert_eq(Gen.validate().size(), 2)


# --- drzwi -----------------------------------------------------------------------------------------------------

func test_doors_then_deals_of_that_firm() -> void:
	_event()
	var ids: Array = GameAPI.available_actions().map(func(a: Dictionary) -> StringName: return a["id"])
	assert_eq(ids, [DOOR, DOOR, DECLINE, &"open_menu"])
	assert_eq(_deals()["offer"], {})
	var doors: Array = _deals()["doors"]
	assert_eq(doors.map(func(d: Dictionary) -> Array: return [d["firm"], d["open"], d["deals"], int(d["risk_pct"])]),
		[["nimbus", true, 3, 50], ["sulphur", true, 3, 100]])
	assert_eq(_of("event_doors_offered").size(), 1)
	assert_eq(_of("side_deal_offered").size(), 0)
	assert_eq(_of("screen_opened").back()["id"], "side_deal")
	var sand := Run.sand_ticks
	assert_true(bool(_choose("sulphur")["ok"]))
	GameAPI.advance(200)
	assert_eq(Run.sand_ticks, sand, "zegar dalej stoi")
	assert_eq(Run.phase.phase, PhaseSystem.EVENT)
	assert_eq(_of("event_door_chosen"), [{"depth": 1, "door": "sulphur", "wave": 2}])
	assert_eq(_of("side_deal_offered")[0]["firms"], ["sulphur"])
	assert_eq(_deals()["doors"], [])
	var deals: Array = _deals()["offer"]["deals"]
	assert_eq(deals.map(func(d: Dictionary) -> String: return d["firm"]), ["sulphur", "sulphur", "sulphur"])
	assert_false(bool(_choose("nimbus")["ok"]), "bez powrotu do drzwi")
	assert_true(Flow.act(DECLINE))
	assert_eq(_of("side_deal_declined")[0]["stage"], "offer")
	assert_eq(Run.phase.phase, PhaseSystem.HORDE_READY)
	var node: Dictionary = Run.phase.route_nodes()[1]
	assert_eq([node["kind"], node["state"], node["door"]], ["event", "done", "sulphur"])


func test_walk_past_doors() -> void:
	_event()
	assert_true(Flow.act(DECLINE))
	assert_eq(Run.phase.phase, PhaseSystem.HORDE_READY)
	assert_false(Hourglass.is_paused())
	assert_eq(_of("side_deal_declined")[0]["stage"], "door")
	assert_eq(_of("event_door_chosen").size(), 0)
	assert_eq(_of("screen_closed").back()["id"], "side_deal")
	assert_eq(Run.phase.route_nodes()[1]["door"], "")
	assert_eq(_deals()["doors"], [])


func test_closed_door_and_empty_door() -> void:
	_event({"side_deals.doors.single_chance": 1.0})
	var shut: Array = _deals()["doors"].filter(func(d: Dictionary) -> bool: return not d["open"])
	assert_eq(shut.size(), 1)
	assert_eq(shut[0]["why"], "door_closed")
	var r := _choose(shut[0]["firm"])
	assert_false(bool(r["ok"]))
	assert_eq(Run.side_deals.doors.size(), 2)
	for o: Dictionary in DB.side_deals["offers"]:
		if o["firm"] == "nimbus":
			Run.side_deals.voided.append(str(o["id"]))
	assert_true(Run.side_deals.open(1))
	var why: Array = _deals()["doors"].map(func(d: Dictionary) -> Array: return [d["firm"], d["why"], d["deals"]])
	assert_eq(why, [["nimbus", "door_empty", 0], ["sulphur", "", 3]], "jedyna firma z drukami jest zawsze otwarta")


func test_single_door_chance() -> void:
	_event()
	DB.balance.override("side_deals.doors.single_chance", 0.25)
	var single := 0
	var n := 4000
	for _i in n:
		Run.side_deals.open(1)
		single += int(Run.side_deals.doors.any(func(d: Dictionary) -> bool: return not d["open"]))
	assert_almost_eq(single / float(n), 0.25, 0.03)


func test_state_with_doors_survives_codec() -> void:
	_event()
	for door: String in ["", "nimbus"]:
		if door != "":
			assert_true(bool(_choose(door)["ok"]))
		var before := JSON.stringify(Run.snapshot())
		var copy: Dictionary = JSON.parse_string(JSON.stringify(Save.run_to_dict()))
		assert_true(bool(GameAPI.resume_from_save(copy)["ok"]))
		assert_eq(JSON.stringify(Run.snapshot()), before)
	assert_eq(Run.phase.route_nodes()[1]["door"], "nimbus")


func test_generated_floors_survive_save() -> void:
	_life(9)
	var before := JSON.stringify(Run.phase.floor_plans)
	var copy: Dictionary = JSON.parse_string(JSON.stringify(Save.run_to_dict()))
	assert_true(bool(GameAPI.resume_from_save(copy)["ok"]))
	assert_eq(JSON.stringify(Run.phase.floor_plans), before)


func test_bots_pass_doors() -> void:
	var bot := BotBase.new()
	_event()
	bot.phase_step()
	assert_eq(_of("event_door_chosen").size(), 0, "domyslnie omija")
	assert_ne(Run.phase.phase, PhaseSystem.EVENT)
	bot.side_deal_chance = 0.0001
	_event()
	bot.phase_step()
	assert_eq(_of("event_door_chosen").size(), 1)
	assert_ne(Run.phase.phase, PhaseSystem.EVENT)
