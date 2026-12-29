extends GutTest
# Drzwi „?” na „Co dalej?” (RoomChoice, phase.route.choice.mystery): szansa, tajemnica do wejscia, pula bez bossa
# glownego, dwa mini-bossy pod rzad, pokoj dziala jak wylosowany rodzaj, zapis, seed, boty, samouczek.

const Flow := preload("res://tests/fixtures/phase_flow.gd")
const Recorder := preload("res://tests/fixtures/event_recorder.gd")
const Gen := preload("res://scripts/systems/floor_gen.gd")
const Choice := preload("res://scripts/systems/room_choice.gd")
const NAMES := ["choice_offered", "choice_picked", "room_mystery_revealed", "route_changed", "boss_started",
	"wave_paid"]
const PICK: StringName = &"choice_pick"
const PATH := "phase.route.choice."
const FIRM := {"phase.route.event.enabled": true, "phase.route.firms.from_floor": 1}
const ROOMS := ["standard", "swarm", "trickle", "elite", "mini_boss", "shop", "event"]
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
	assert_almost_eq(hits["mini_boss"] / float(n), 3.0 / 16.0, 0.02)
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
		assert_eq([_snap()["route"].size(), node["kind"], node["state"], node["room"], node["mystery"]],
			[4, "choice", "current", kind, true], id)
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
