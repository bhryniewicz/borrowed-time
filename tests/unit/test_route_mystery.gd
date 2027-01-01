extends GutTest
# Drzwi „?” na „Co dalej?” (RoomChoice, phase.route.choice.mystery): szansa, tajemnica do wejscia, pula bez bossa
# glownego, dwa mini-bossy pod rzad, pokoj dziala jak wylosowany rodzaj, zapis, seed, boty, samouczek.
# Potem pokoj „?” jako zwykly przystanek trasy (FloorGen, mystery.route): miejsca, limit, znak „?” do konca.

const Flow := preload("res://tests/fixtures/phase_flow.gd")
const Recorder := preload("res://tests/fixtures/event_recorder.gd")
const Gen := preload("res://scripts/systems/floor_gen.gd")
const Route := preload("res://scripts/systems/floor_route.gd")
const Choice := preload("res://scripts/systems/room_choice.gd")
const NAMES := ["choice_offered", "choice_picked", "room_mystery_revealed", "route_changed", "boss_started",
	"wave_paid"]
const PICK: StringName = &"choice_pick"
const PATH := "phase.route.choice."
const FIRM := {"phase.route.event.enabled": true, "phase.route.firms.from_floor": 1}
const ROOMS := ["standard", "swarm", "trickle", "elite", "mini_boss", "shop", "event",
	"crystal", "gift", "wager", "regroup", "contracts", "saboteur", "broken_drum", "clockmaker"]
## Pokoje z faza spotkania; ucieczka z kapsuly (potrzebuje pelnego naczynia): test_encounters.
const MEETINGS := ["crystal", "gift", "wager", "regroup", "contracts", "saboteur", "broken_drum", "clockmaker"]
## Sala, drzwi zamiast drugiej sali, sala, horda; drugi plan tylko po to, zeby pierwsze pietro nie mialo bossa glownego.
const PLAN := [
	{"kind": "wave", "count": 1, "stops": [], "template": "standard"},
	{"kind": "wave", "count": 8, "stops": ["choice"], "template": "standard"},
	{"kind": "wave", "count": 2, "stops": [], "template": "standard"},
	{"kind": "horde", "count": 1, "stops": [], "template": ""},
]

var rec: RefCounted
var _floors: Dictionary


func before_each() -> void:
	_floors = DB.floors
	rec = Recorder.new(NAMES)


func after_each() -> void:
	rec.call(&"stop")
	Flow.stop()
	DB.floors = _floors


func _of(event: String) -> Array:
	return rec.call(&"of", event)


func _snap() -> Dictionary:
	return GameAPI.snapshot()["run"]["phase"]


## Staje na wyborze, na ktorym sa drzwi „?”; `only` – jedyny pokoj, ktory moze za nimi byc.
func _open(only: String = "", overrides: Dictionary = {}, plan: Array = PLAN, life_seed: int = Flow.SEED) -> void:
	var o := {PATH + "mystery.chance": 1.0}
	if only != "":
		o[PATH + "mystery.weights"] = {only: 1}
	o.merge(overrides, true)
	Flow.start(o, [plan, plan], life_seed)
	assert_true(Flow.until(PhaseSystem.CHOICE))


func _enter() -> bool:
	for o: Dictionary in _snap()["choice"]["options"]:
		if o["kind"] == Choice.MYSTERY:
			return bool(GameAPI.decide({"id": PICK, "params": {"index": o["index"]}})["ok"])
	return false


# --- drzwi -----------------------------------------------------------------------------------------------------

func test_chance_and_limits() -> void:
	_open("", {PATH + "mystery.chance": 0.2})
	var n := 6000
	var first := 0
	var bad := 0
	for _i in n:
		Run.phase.choice.open(Run.phase)
		var kinds: Array = Run.phase.choice.options.map(func(o: Dictionary) -> String: return o["kind"])
		first += int(kinds[0] == Choice.MYSTERY)
		bad += int(kinds.count(Choice.MYSTERY) > 1 or kinds.size() < 2)
	assert_almost_eq(first / float(n), 0.2, 0.02, "szansa z danych")
	assert_eq(bad, 0, "najwyzej jedne „?”, zawsze obok zwyklych")


func test_off_and_in_tutorial() -> void:
	_open("", {PATH + "mystery.chance": 0.0})
	assert_false(_enter())
	DB.balance.override(PATH + "mystery.chance", 1.0)
	Run.tutorial.active = true
	assert_true(Run.phase.choice.open(Run.phase))
	Run.tutorial.active = false
	assert_false(_enter(), "w samouczku nie ma „?”")


func test_mystery_does_not_move_other_doors() -> void:
	_open("", {PATH + "mystery.chance": 0.0})
	var plain: Array = _snap()["choice"]["options"]
	Flow.stop()
	_open()
	var mixed: Array = _snap()["choice"]["options"]
	assert_eq(mixed.size(), plain.size())
	assert_eq(mixed.slice(1), plain.slice(1))


## Przed wejsciem stan i akcje sa takie same bez wzgledu na to, co moze byc w srodku.
func test_nothing_leaks_before_entry() -> void:
	var seen: Array[String] = []
	for id: String in ROOMS:
		_open(id, FIRM)
		var o: Dictionary = _snap()["choice"]["options"][0]
		assert_eq([o["id"], o["kind"], o["template"], o["count"], o["firm"]], ["mystery", "mystery", "", 0, ""])
		assert_eq(_snap()["choice"]["revealed"], {})
		var node: Dictionary = _snap()["route"][1]
		assert_eq([node["kind"], node["room"], node["count"], node["mystery"]], ["choice", "", 0, false])
		assert_eq(node["inside"], "")
		assert_eq(_of("room_mystery_revealed").size(), 0)
		seen.append(JSON.stringify([_snap(), GameAPI.available_actions(), _of("choice_offered").back()]))
		Flow.stop()
	for s in seen:
		assert_true(s == seen[0], "stan nie zalezy od zawartosci: %d znak" % _first_difference(s, seen[0]))


## Pierwszy rozny znak (-1 = takie same); assert_eq na calym stanie trwa w GUT minuty.
static func _first_difference(a: String, b: String) -> int:
	for i in mini(a.length(), b.length()):
		if a[i] != b[i]:
			print(a.substr(maxi(0, i - 80), 160) + " | " + b.substr(maxi(0, i - 80), 160))
			return i
	return -1


# --- pula ------------------------------------------------------------------------------------------------------

func test_pool_has_every_room_but_main_boss() -> void:
	_open("", FIRM)
	assert_eq(Choice.mystery_pool(Run.phase).keys(), ROOMS)
	var hits := {}
	var n := 6000
	var pool := Choice.mystery_pool(Run.phase)
	for _i in n:
		var id := str(Rng.pick_weighted(Choice.MYSTERY_STREAM, pool.keys(), pool.values()))
		hits[id] = int(hits.get(id, 0)) + 1
	var total: float = pool.values().reduce(func(sum: float, w: float) -> float: return sum + w, 0.0)
	assert_almost_eq(hits["mini_boss"] / float(n), 3.0 / total, 0.02)
	Flow.stop()
	_open()
	assert_false(Choice.mystery_pool(Run.phase).has("event"), "bez firmy nie ma oferty")


## Na ostatnim pietrze za „?” jest mini-boss, a boss glowny dalej stoi tylko na koncu.
func test_never_main_boss_on_last_floor() -> void:
	Flow.start({PATH + "mystery.chance": 1.0, PATH + "mystery.weights": {"mini_boss": 1}}, [PLAN])
	assert_true(Flow.until(PhaseSystem.CHOICE))
	assert_true(_enter())
	assert_eq(_snap()["route"].back()["kind"], "boss")
	assert_true(Flow.act(&"start_horde"))
	assert_eq(_of("boss_started").back()["kind"], "mini")


# --- po wejsciu ------------------------------------------------------------------------------------------------

func test_room_plays_like_its_kind() -> void:
	var phases := {"shop": PhaseSystem.SHOP, "event": PhaseSystem.EVENT, "mini_boss": PhaseSystem.HORDE_READY}
	for id: String in MEETINGS:
		phases[id] = PhaseSystem.ENCOUNTER
	for id: String in ROOMS:
		rec.call(&"stop")
		rec = Recorder.new(NAMES)
		_open(id, FIRM)
		assert_true(_enter(), id)
		var kind := id if phases.has(id) else "battle"
		assert_eq(Run.phase.phase, phases.get(id, PhaseSystem.BREAK), id)
		assert_eq(_of("choice_picked").back()["kind"], "mystery", id)
		var told: Dictionary = _of("room_mystery_revealed").back()
		assert_eq([told["id"], told["kind"], told["depth"], told["wave"]], [id, kind, 1, 2], id)
		assert_ne(tr(told["name_key"]), told["name_key"], id)
		assert_ne(tr(told["desc_key"]), told["desc_key"], id)
		var r: Dictionary = _snap()["choice"]["revealed"]
		assert_eq([r["id"], r["kind"]], [id, kind], id)
		var node: Dictionary = _snap()["route"][1]
		assert_eq([_snap()["route"].size(), node["kind"], node["state"], node["room"], node["mystery"],
			node["inside"]], [4, "choice", "current", "mystery", true, kind], id)
		if kind == "battle":
			assert_eq(Run.phase.entry()["template"], id)
			assert_eq(int(Run.phase.entry()["count"]), int(told["count"]), id)
		_check_save(id)
		assert_true(Flow.until(PhaseSystem.BREAK) if id != "mini_boss" else _beat_mini(), id)
		Flow.stop()


func _check_save(id: String) -> void:
	var before := JSON.stringify(Run.snapshot())
	var copy: Dictionary = JSON.parse_string(JSON.stringify(Save.run_to_dict()))
	assert_true(bool(GameAPI.resume_from_save(copy)["ok"]), id)
	assert_true(JSON.stringify(Run.snapshot()) == before, id + " po wczytaniu")


## Mini-boss zza drzwi: nagroda, zaplata i oferta zejscia jak po zwyklym.
func _beat_mini() -> bool:
	assert_true(Flow.act(&"start_horde"))
	assert_true(Flow.until(PhaseSystem.REWARD))
	assert_eq(_of("wave_paid").back()["boss"], "mini")
	assert_true(Flow.take_reward())
	assert_eq(Run.phase.phase, PhaseSystem.OFFER)
	assert_true(Flow.act(&"stay_floor"))
	Flow.go_on()
	return Run.phase.phase == PhaseSystem.BREAK


func test_two_mini_bosses_in_a_row() -> void:
	for at: int in [0, 2]:  # zwykly mini-boss tuz przed drzwiami albo tuz za nimi
		var plan := PLAN.duplicate(true)
		plan[at] = {"kind": "horde", "count": 1, "stops": [], "template": ""}
		plan.insert(3, {"kind": "wave", "count": 1, "stops": [], "template": "standard"})
		Flow.start({PATH + "mystery.chance": 1.0, PATH + "mystery.weights": {"mini_boss": 1}}, [plan, plan])
		if at == 0:
			assert_true(Flow.until(PhaseSystem.OFFER))
			assert_true(Flow.act(&"stay_floor"))
		assert_true(Flow.until(PhaseSystem.CHOICE))
		assert_true(_enter())
		var kinds: Array = range(5).map(func(i: int) -> String: return Run.phase.entry_kind(i))
		assert_eq(kinds.slice(mini(at, 1), mini(at, 1) + 2), ["mini", "mini"], "wpis %d" % at)
		Flow.stop()


## Dzial umow jest za „?” tylko wtedy, gdy gracza stac na jakas kare; na trasie wciaz „?”.
func test_contracts_only_with_something_to_pay() -> void:
	_open()
	Run.crystals = {}
	Run.blood = 0
	var decrees: Dictionary = DB.defs[&"decrees"]
	DB.defs[&"decrees"] = {}
	assert_false(Choice.mystery_pool(Run.phase).has("contracts"))
	DB.defs[&"decrees"] = decrees
	assert_true(Choice.mystery_pool(Run.phase).has("contracts"), "Rozporzadzenie")
	DB.defs[&"decrees"] = {}
	Run.crystals = {&"quartz": 2}
	assert_eq(Choice.mystery_pool(Run.phase)["contracts"], float(DB.balance.get_value(PATH + "mystery.weights.contracts")))
	DB.balance.override(PATH + "mystery.weights", {"contracts": 1})
	assert_true(_enter())
	assert_eq([Run.phase.phase, Run.phase.encounter.kind], [PhaseSystem.ENCOUNTER, "contracts"])
	assert_eq(_of("room_mystery_revealed").back()["kind"], "contracts")
	var node: Dictionary = _snap()["route"][1]
	assert_eq([node["room"], node["inside"]], ["mystery", "contracts"])
	_check_save("contracts")


func test_same_seed_same_room() -> void:
	var rooms: Array = []
	for s: int in [5, 5, 6, 7, 8]:
		_open("", {}, PLAN, s)
		assert_true(_enter())
		rooms.append(_snap()["choice"]["revealed"])
		Flow.stop()
	assert_eq(rooms[0], rooms[1])
	assert_gt(rooms.map(func(r: Dictionary) -> String: return r["id"]).filter(func(id: String) -> bool:
		return id != rooms[0]["id"]).size(), 0, "inny seed, inny pokoj")


## Zapis zrobiony przed wejsciem nie zmienia tego, co jest w srodku.
func test_save_before_entry_keeps_the_roll() -> void:
	_open()
	var copy: Dictionary = JSON.parse_string(JSON.stringify(Save.run_to_dict()))
	assert_true(_enter())
	var first: Dictionary = _snap()["choice"]["revealed"]
	assert_true(bool(GameAPI.resume_from_save(copy)["ok"]))
	assert_true(_enter())
	assert_eq(_snap()["choice"]["revealed"], first)


func test_bot_picks_mystery() -> void:
	var entered := 0
	for s in 5:
		_open("", {}, PLAN, s)
		BotBase.new(s).phase_step()
		assert_ne(Run.phase.phase, PhaseSystem.CHOICE)
		entered += int(Run.phase.plan[1].get("mystery", false))
		Flow.stop()
	assert_between(entered, 1, 4)


func test_validate() -> void:
	assert_eq(Choice.validate(), [] as Array[String])
	DB.balance.override(PATH + "mystery.chance", 1.5)
	DB.balance.override(PATH + "mystery.max_doors", 2)
	DB.balance.override(PATH + "mystery.weights", {"main": 1})
	assert_eq(Choice.validate().size(), 4)
	DB.balance.override(PATH + "mystery.route.gap", 0)
	assert_eq(Choice.validate().size(), 5)
	DB.balance.override(PATH + "mystery.max_per_floor", -1)
	assert_eq(Choice.validate().size(), 6)


# --- przystanek na trasie --------------------------------------------------------------------------------------

func test_route_places_and_limit() -> void:
	var bad: Array[String] = []
	var most := 0
	for chance: float in [1.0, 0.5]:
		DB.balance.override(PATH + "mystery.route.chance", chance)
		for s in 100:
			Rng.set_seed(s)
			for depth in range(1, 6):
				var plan := Gen.make_floor(depth)
				var at := _mysteries(plan)
				most = maxi(most, at.size())
				for i: int in at:
					if i == 0 or plan[i]["kind"] != "wave" or plan[i]["stops"] != ["mystery"]:
						bad.append("seed %d pietro %d wpis %d: %s" % [s, depth, i, plan[i]["stops"]])
	assert_eq(bad, [] as Array[String])
	assert_eq(most, int(DB.balance.get_value(PATH + "mystery.route.max_per_floor")))


## Autor 31.12.2026: najwyzej 3 pokoje „?” na pietrze (trasa i drzwi razem), moze nie byc zadnego.
func test_floor_limit_counts_route_and_doors() -> void:
	var limit := int(DB.balance.get_value(PATH + "mystery.max_per_floor"))
	assert_eq(limit, 3)
	var none := 0
	for s in 200:
		Rng.set_seed(s)
		none += int(_mysteries(Gen.make_floor(2)).is_empty())
	assert_gt(none, 0, "pietro bez „?”")
	DB.balance.override(PATH + "mystery.route.chance", 1.0)
	DB.balance.override(PATH + "mystery.route.max_per_floor", 99)
	var most := 0
	for s in 100:
		Rng.set_seed(s)
		most = maxi(most, _mysteries(Gen.make_floor(5)).size())
	assert_eq(most, limit)
	for room: String in ["standard", "gift"]:  # walka zostaje na wpisie, spotkanie przechodzi na nastepny
		_open(room, {PATH + "mystery.max_per_floor": 1})
		assert_true(_enter(), "pierwszy")
		assert_eq(Route.mysteries_left(Run.phase.plan), 0, room)
		Flow.stop()
	var full := PLAN.duplicate(true)
	full[2]["stops"] = ["mystery"]
	_open("", {PATH + "mystery.max_per_floor": 1}, full)
	assert_false(_enter(), "limit zajety przez trase: zwykle drzwi")


func test_route_gap_keeps_away_from_choice_and_mystery() -> void:
	DB.balance.override(PATH + "mystery.route.chance", 1.0)
	DB.balance.override(PATH + "mystery.route.gap", 2)
	var close := 0
	for s in 100:
		Rng.set_seed(s)
		var plan := Gen.make_floor(2)
		for i in range(1, plan.size()):
			close += int(_blind(plan[i]) and _blind(plan[i - 1]))
	assert_eq(close, 0)


func test_route_chance_from_data() -> void:
	DB.balance.override(PATH + "mystery.route.chance", 0.3)
	DB.balance.override(PATH + "mystery.route.max_per_floor", 99)
	DB.balance.override(PATH + "mystery.max_per_floor", 99)
	DB.balance.override("phase.route.encounters.enabled", false)
	var hits := 0
	var rooms := 0
	for s in 2000:
		Rng.set_seed(s)
		var plan := Gen.make_floor(2)
		hits += _mysteries(plan).size()
		rooms += range(1, plan.size()).filter(func(i: int) -> bool:
			return plan[i]["kind"] == "wave" and plan[i]["stops"] in [[], ["mystery"]]).size()
	assert_almost_eq(hits / float(rooms), 0.3, 0.02)


## Strumien „?” jest osobny: reszta trasy taka sama; ten sam seed = te same miejsca.
func test_route_mystery_does_not_move_the_rest() -> void:
	DB.balance.override("phase.route.encounters.enabled", false)  # staja w salach, ktore zostaly wolne
	var made: Array = []
	for chance: float in [0.0, 1.0, 1.0]:
		DB.balance.override(PATH + "mystery.route.chance", chance)
		Rng.set_seed(4)
		made.append(Gen.make_run(5))
	assert_eq(JSON.stringify(made[1]), JSON.stringify(made[2]))
	assert_ne(JSON.stringify(made[0]), JSON.stringify(made[1]))
	for plan: Array in made[1]:
		for e: Dictionary in plan:
			e["stops"].erase("mystery")
	assert_eq(JSON.stringify(made[0]), JSON.stringify(made[1]))


func test_no_route_mystery_in_tutorial_or_when_off() -> void:
	DB.balance.override(PATH + "mystery.route.chance", 1.0)
	Run.tutorial.active = true
	var taught := Gen.make_run(5)
	Run.tutorial.active = false
	DB.balance.override(PATH + "mystery.route.max_per_floor", 0)
	for plan: Array in taught + Gen.make_run(5):
		assert_eq(_mysteries(plan), [])


## Przed wejsciem stan jest ten sam bez wzgledu na to, co moze byc w srodku.
func test_route_mystery_tells_nothing_before_entry() -> void:
	var seen: Array[String] = []
	for id: String in ROOMS:
		_start_route(id)
		var node: Dictionary = _snap()["route"][1]
		assert_eq([node["kind"], node["room"], node["mystery"], node["inside"], node["count"], node["template"]],
			["mystery", "mystery", true, "", 0, ""])
		assert_true(Flow.act(&"start_wave"))
		assert_eq(_of("room_mystery_revealed").size(), 0)
		seen.append(JSON.stringify([_snap(), GameAPI.available_actions()]))
		Flow.stop()
	for s in seen:
		assert_true(s == seen[0], "stan nie zalezy od zawartosci: %d znak" % _first_difference(s, seen[0]))


## „?” przed wejsciem, w srodku i po nim; w srodku zwykly pokoj wylosowanego rodzaju, bez zadnej decyzji.
func test_route_room_plays_like_its_kind_and_stays_a_question_mark() -> void:
	var phases := {"shop": PhaseSystem.SHOP, "event": PhaseSystem.EVENT, "mini_boss": PhaseSystem.HORDE_READY}
	for id: String in MEETINGS:
		phases[id] = PhaseSystem.ENCOUNTER
	for id: String in ROOMS:
		rec.call(&"stop")
		rec = Recorder.new(NAMES + ["route_node_entered"])
		_start_route(id)
		var kind := id if phases.has(id) else "battle"
		_enter_route_room()
		assert_eq(Run.phase.phase, phases.get(id, PhaseSystem.BREAK), id)
		assert_eq(_of("choice_offered").size() + _of("choice_picked").size(), 0, id)
		var told: Array = _of("room_mystery_revealed")
		assert_eq(told.size(), 1, id)
		assert_eq([told[0]["id"], told[0]["kind"], told[0]["index"], told[0]["wave"], told[0]["source"]],
			[id, kind, -1, 2, "route"], id)
		assert_eq(_of("route_node_entered").back()["kind"], "mystery", id)
		_check_sign("current", kind, id)
		if kind == "battle":
			assert_eq(Run.phase.entry()["template"], id)
		_check_save(id)
		_check_sign("current", kind, id + " po wczytaniu")
		if kind == "battle":
			assert_true(Flow.act(&"start_wave"))
			_check_sign("current", kind, id + " w walce")
		assert_true(Flow.until(PhaseSystem.BREAK) if id != "mini_boss" else _beat_mini(), id)
		_check_sign("done", kind, id)
		assert_eq(_snap()["route"][2]["state"], "current", id)
		assert_true(Flow.until(PhaseSystem.HORDE_READY), id)
		assert_eq(Run.phase.wave_idx, Run.phase.plan.size() - 1, id)
		Flow.stop()


func _check_sign(state: String, inside: String, what: String) -> void:
	var route: Array = _snap()["route"]
	var n: Dictionary = route[1]
	assert_eq([route.size(), n["kind"], n["state"], n["room"], n["mystery"], n["inside"]],
		[4, "mystery", state, "mystery", true, inside], what)


func test_route_mini_boss_next_to_mini_boss() -> void:
	for at: int in [0, 2]:
		var plan := _route_plan()
		plan[at] = {"kind": "horde", "count": 1, "stops": [], "template": ""}
		plan.insert(3, {"kind": "wave", "count": 1, "stops": [], "template": "standard"})
		Flow.start({PATH + "mystery.weights": {"mini_boss": 1}}, [plan, plan])
		if at == 0:
			assert_true(Flow.until(PhaseSystem.OFFER))
			assert_eq(_snap()["offer"]["next_wave"], {"kind": "mystery", "count": 0}, "oferta nie zdradza sali")
			assert_true(Flow.act(&"stay_floor"))
			Flow.go_on()
		else:
			_enter_route_room()
		assert_eq(Run.phase.phase, PhaseSystem.HORDE_READY)
		assert_eq(Run.phase.entry_kind(1), "mini")
		assert_eq(Run.phase.entry_kind(at), "mini")
		assert_true(_beat_mini() or Run.phase.phase == PhaseSystem.HORDE_READY)
		Flow.stop()


func test_two_mysteries_and_choice_in_a_row() -> void:
	for first: String in ["mystery", "choice"]:
		var plan := _route_plan()
		plan[1]["stops"] = [first]
		plan[2]["stops"] = ["mystery"]
		Flow.start(FIRM, [plan, plan])
		assert_true(Flow.until(PhaseSystem.HORDE_READY if first == "mystery" else PhaseSystem.CHOICE))
		if first == "choice":
			assert_false(Choice._doors(Run.phase).has("shop"), "jeden wpis pamieta jeden pokoj")
			assert_true(Flow.until(PhaseSystem.HORDE_READY))
		assert_eq(_snap()["route"].size(), 4)
		assert_eq(_snap()["route"][2]["kind"], "mystery")
		Flow.stop()


func test_route_room_same_seed_and_save_before_entry() -> void:
	var rooms: Array = []
	for s: int in [5, 5, 6, 7, 8, 9]:
		_start_route("", s)
		var copy: Dictionary = JSON.parse_string(JSON.stringify(Save.run_to_dict()))
		_enter_route_room()
		rooms.append(_snap()["choice"]["revealed"]["id"])
		assert_true(bool(GameAPI.resume_from_save(copy)["ok"]))
		_enter_route_room()
		assert_eq(_snap()["choice"]["revealed"]["id"], rooms.back(), "zapis nie zmienia zawartosci")
		Flow.stop()
	assert_eq(rooms[0], rooms[1])
	assert_true(rooms.any(func(id: String) -> bool: return id != rooms[0]), "inny seed, inny pokoj")


func test_bot_walks_through_route_mystery() -> void:
	for id: String in ROOMS:
		_start_route(id)
		var bot := BotBase.new(3)
		for _i in 4000:
			if not Run.is_alive or Run.phase.wave_idx >= 2 or Run.phase.depth > 1 or Run.phase.plan.size() < 4:
				break
			if not Run.phase.is_fighting():
				bot.phase_step()
			GameAPI.advance(1)
		assert_eq(_of("room_mystery_revealed").back()["id"], id)
		assert_true(Run.phase.wave_idx >= 2 or Run.phase.plan.size() < 4 or Run.phase.depth > 1, id)
		Flow.stop()


static func _mysteries(plan: Array) -> Array:
	return range(plan.size()).filter(func(i: int) -> bool: return plan[i]["stops"].has("mystery"))


static func _blind(e: Dictionary) -> bool:
	return e["stops"].has("mystery") or e["stops"].has("choice")


static func _route_plan() -> Array:
	var plan := PLAN.duplicate(true)
	plan[1]["stops"] = ["mystery"]
	return plan


## Zycie z „?” zamiast drugiej sali; `only` – jedyny pokoj, ktory moze w nim byc.
func _start_route(only: String, life_seed: int = Flow.SEED) -> void:
	var o := FIRM.duplicate()
	if only != "":
		o[PATH + "mystery.weights"] = {only: 1}
	Flow.start(o, [_route_plan(), _route_plan()], life_seed)


## Konczy pierwsza sale i idzie dalej, na nastepny przystanek.
func _enter_route_room() -> void:
	assert_true(Flow.act(&"start_wave"))
	for _i in DB.balance.s_to_ticks(200.0):
		if Run.phase.phase != PhaseSystem.WAVE:
			Flow.go_on()
			return
		GameAPI.advance(1)
	fail_test("pierwsza sala sie nie skonczyla")
