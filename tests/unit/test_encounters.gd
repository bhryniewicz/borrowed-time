extends GutTest
# Spotkania na trasie (EncounterSystem, phase.route.encounters): miejsca i limity, Paser, dar, zaklad diabla,
# wezel trasy i przejscie dalej, pokoj „?”, zapis w srodku, boty, walidacja.

const Flow := preload("res://tests/fixtures/phase_flow.gd")
const Recorder := preload("res://tests/fixtures/event_recorder.gd")
const Gen := preload("res://scripts/systems/floor_gen.gd")
const Route := preload("res://scripts/systems/floor_route.gd")
const Encounter := preload("res://scripts/systems/encounter_system.gd")
const PATH := "phase.route.encounters."
const LEAVE: StringName = &"leave_encounter"
const NAMES := ["encounter_opened", "encounter_closed", "crystal_traded", "gift_taken", "wager_resolved",
	"coin_tossed", "route_node_entered", "crystal_spent", "crystal_gained", "play_wait_changed"]
const COMMON := ["porter", "cleaner", "courier", "debtor"]
const PRICES := {"blood": 7, "souls": 5, "scrap": 3}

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


func _phase() -> Dictionary:
	return GameAPI.snapshot()["run"]["phase"]


func _met() -> Dictionary:
	return _phase()["encounter"]


## Oczyszczona pierwsza sala, przed druga stoja `stops`; na wejsciu gracz ma `wallet`.
func _start(stops: Array, overrides: Dictionary = {}, wallet: Dictionary = {}, life_seed: int = Flow.SEED) -> void:
	var plan := [
		{"kind": "wave", "count": 1, "stops": [], "template": "standard"},
		{"kind": "wave", "count": 1, "stops": stops, "template": "standard"},
		{"kind": "wave", "count": 1, "stops": [], "template": "standard"},
		{"kind": "horde", "count": 1, "stops": [], "template": ""},
	]
	Flow.start(overrides, [plan, plan], life_seed)
	assert_true(Flow.until(PhaseSystem.CLEARED))
	Run.blood = int(wallet.get("blood", 0))
	Run.souls = int(wallet.get("souls", 0))
	Run.scrap = int(wallet.get("scrap", 0))
	Run.crystals = {}
	for id: String in wallet.get("crystals", {}):
		Run.crystals[StringName(id)] = int(wallet["crystals"][id])
	Flow.go_on()


func _decide(id: StringName, params: Dictionary = {}) -> bool:
	return bool(GameAPI.decide({"id": id, "params": params})["ok"])


func _action_of(id: StringName) -> Array:
	return GameAPI.available_actions().filter(func(a: Dictionary) -> bool: return a["id"] == id)


func _wallet() -> Array:
	return [Run.blood, Run.souls, Run.scrap, Run.crystals.duplicate()]


# --- miejsca na trasie -----------------------------------------------------------------------------------------

static func _places(plan: Array) -> Array:
	return range(plan.size()).filter(func(i: int) -> bool:
		return Route.ENCOUNTERS.any(func(k: String) -> bool: return plan[i]["stops"].has(k)))


func test_places_and_limits() -> void:
	var bad: Array[String] = []
	var kinds := {}
	DB.balance.override(PATH + "chance", 1.0)
	DB.balance.override(PATH + "max_per_floor", 3)
	for s in 150:
		Rng.set_seed(s)
		for depth in range(1, 6):
			var plan := Gen.make_floor(depth)
			var here: Array = _places(plan).map(func(i: int) -> String: return plan[i]["stops"][0])
			for i: int in _places(plan):
				kinds[plan[i]["stops"][0]] = true
				if i == 0 or plan[i]["kind"] != "wave" or plan[i]["stops"].size() != 1:
					bad.append("seed %d pietro %d wpis %d: %s" % [s, depth, i, plan[i]["stops"]])
			if here.any(func(k: String) -> bool: return here.count(k) > 1):
				bad.append("seed %d pietro %d: dwa razy to samo %s" % [s, depth, here])
	assert_eq(bad, [] as Array[String])
	assert_eq(kinds.size(), 3)


func test_chance_from_data_and_one_per_floor() -> void:
	DB.balance.override(PATH + "chance", 0.3)
	var hits := 0
	var n := 3000
	var most := 0
	for s in n:
		Rng.set_seed(s)
		var at := _places(Gen.make_floor(1)).size()
		most = maxi(most, at)
		hits += at
	assert_almost_eq(hits / float(n), 0.3, 0.03)
	assert_eq(most, 1)


## Osobny strumien: reszta trasy taka sama; wylaczone i w samouczku – nie ma.
func test_does_not_move_the_rest() -> void:
	var made: Array = []
	for chance: float in [0.0, 1.0, 1.0]:
		DB.balance.override(PATH + "chance", chance)
		Rng.set_seed(4)
		made.append(Gen.make_run(5))
	assert_eq(JSON.stringify(made[1]), JSON.stringify(made[2]))
	assert_ne(JSON.stringify(made[0]), JSON.stringify(made[1]))
	for plan: Array in made[1]:
		for i: int in _places(plan):
			plan[i]["stops"].clear()
	assert_eq(JSON.stringify(made[0]), JSON.stringify(made[1]))
	Run.tutorial.active = true
	var taught := Gen.make_run(5)
	Run.tutorial.active = false
	DB.balance.override(PATH + "enabled", false)
	for plan: Array in taught + Gen.make_run(5):
		assert_eq(_places(plan), [])


# --- przystanek ------------------------------------------------------------------------------------------------

func test_stop_on_route_and_leave() -> void:
	for kind: String in Route.ENCOUNTERS:
		rec.call(&"stop")
		rec = Recorder.new(NAMES)
		_start([kind], {}, {"blood": 100})
		var node: Dictionary = _phase()["route"][1]
		assert_eq([_phase()["phase"], node["kind"], node["state"]], ["encounter", kind, "current"], kind)
		assert_eq(_of("route_node_entered").back()["kind"], kind)
		assert_eq([_met()["kind"], _met()["source"], _met()["done"]], [kind, "route", false], kind)
		assert_eq(_of("encounter_opened").back()["data"], _met()["data"], kind)
		assert_eq([_phase()["can_advance"], _phase()["advance_action"], _phase()["play"]["action"]],
			[true, "leave_encounter", "leave_encounter"], kind)
		assert_eq(GameAPI.overlay(), Hourglass.PAUSE_ENCOUNTER)
		assert_true(Hourglass.is_paused())
		assert_eq(_action_of(&"build_machine").size(), 0, "tylko akcje spotkania")
		assert_true(_decide(LEAVE), kind)
		assert_eq(_of("encounter_closed").back()["used"], false, kind)
		assert_eq([Run.phase.phase, _met()["kind"]], [PhaseSystem.BREAK, ""], kind)
		assert_false(Hourglass.is_paused(), "zegar rusza")
		assert_eq(_phase()["route"][1]["state"], "done", kind)
		Flow.stop()


func test_next_of_cleared_room_names_the_encounter() -> void:
	_start(["gift"])
	var next: Array = _of("play_wait_changed").map(func(p: Dictionary) -> Dictionary: return p["next"])
	assert_true(next.any(func(n: Dictionary) -> bool: return n.get("entry", "") == "gift" and n["kind"] == "room"))


func test_shop_after_encounter() -> void:
	_start(["gift", "shop"])
	assert_eq(Run.phase.phase, PhaseSystem.ENCOUNTER)
	assert_true(_decide(LEAVE))
	assert_eq(Run.phase.phase, PhaseSystem.SHOP)


func test_save_in_the_middle() -> void:
	for kind: String in Route.ENCOUNTERS:
		for used: bool in [false, true]:
			_start([kind], {}, {"blood": 500, "souls": 500, "scrap": 500})
			if used:
				BotBase.new(1).decide(GameAPI.available_actions()[0])
				assert_true(_met()["done"], kind)
			assert_eq(GameAPI.run_save_block(), &"", kind)
			var before := JSON.stringify(Run.snapshot())
			var copy: Dictionary = JSON.parse_string(JSON.stringify(Save.run_to_dict()))
			assert_true(bool(GameAPI.resume_from_save(copy)["ok"]), kind)
			assert_true(JSON.stringify(Run.snapshot()) == before, kind + " po wczytaniu")
			assert_true(_decide(LEAVE), kind)
			assert_eq(Run.phase.phase, PhaseSystem.BREAK, kind)
			Flow.stop()


# --- Paser -----------------------------------------------------------------------------------------------------

func _cheap() -> Dictionary:
	var out := {}
	for c: CrystalDef in DB.all(&"crystals"):
		out[String(c.id)] = PRICES
	return {PATH + "crystal.prices": out}


func test_crystal_offers_and_trade() -> void:
	var over := _cheap()
	_start(["crystal"], over, {"blood": 7, "souls": 4, "scrap": 3})
	var offers: Array = _met()["data"]["offers"]
	assert_eq(offers.size(), 3)
	var seen := {}
	for o: Dictionary in offers:
		assert_eq(o["amount"], PRICES[o["pay"]])
		seen[o["pay"]] = true
		seen[o["crystal"]] = true
	assert_eq(seen.size(), 6, "kazda wymiana za co innego i za inny krysztal")
	for a: Dictionary in _action_of(&"crystal_trade_take"):
		var o: Dictionary = offers[a["params"]["index"]]
		assert_eq(a["cost"], {o["pay"]: o["amount"]})
		assert_eq([a["enabled"], a["why_disabled"]], [false, &"no_currency"] if o["pay"] == "souls" else [true, &""])
		if o["pay"] == "souls":
			assert_false(_decide(a["id"], a["params"]))
	var take: Dictionary = offers.filter(func(o: Dictionary) -> bool: return o["pay"] == "blood")[0]
	assert_true(_decide(&"crystal_trade_take", {"index": take["index"]}))
	assert_eq(_wallet(), [0, 4, 3, {StringName(str(take["crystal"])): 1}])
	assert_eq(_of("crystal_traded").back()["crystal"], take["crystal"])
	assert_eq(_met()["result"], take)
	assert_eq(_action_of(&"crystal_trade_take").size(), 0, "tylko jedna wymiana")
	assert_eq(Run.phase.phase, PhaseSystem.ENCOUNTER, "gracz sam idzie dalej")
	assert_true(_decide(LEAVE))
	assert_true(_of("encounter_closed").back()["used"])


func test_crystal_swap_two_for_a_rarer_one() -> void:
	var swaps := 0
	for s in 30:
		_start(["crystal"], {}, {"crystals": {"garnet": 2, "opal": 5, "onyx": 1}}, s)
		for o: Dictionary in _met()["data"]["offers"]:
			if o["pay"] != "crystal":
				continue
			swaps += 1
			assert_eq([o["pay_crystal"], o["amount"]], ["garnet", 2], "od opalu nic nie jest rzadsze, onyks jeden")
			assert_has(["onyx", "opal"], o["crystal"])
			var before := Run.crystal_count(StringName(str(o["crystal"])))
			assert_true(_decide(&"crystal_trade_take", {"index": o["index"]}))
			assert_eq([Run.crystal_count(&"garnet"), Run.crystal_count(StringName(str(o["crystal"])))], [0, before + 1])
			assert_eq(_of("crystal_spent").back()["target"], "crystal_trade")
		Flow.stop()
	assert_gt(swaps, 0)


# --- dar -------------------------------------------------------------------------------------------------------

## Nadpisania: przychodza tylko odmiany z listy.
func _only(ids: Array, over: Dictionary = {}) -> Dictionary:
	var all: Array = DB.balance.get_value(PATH + "gift.variants")
	return over.merged({PATH + "gift.variants": all.filter(func(v: Dictionary) -> bool: return ids.has(v["id"]))})


func test_gift_every_reward() -> void:
	var table: Dictionary = DB.balance.get_value(PATH + "gift.rewards")
	for what: String in table:
		_start(["gift"], _only(COMMON, {PATH + "gift.rewards": {what: table[what]}}))
		var r: Dictionary = _met()["data"]["reward"]
		assert_eq(r["kind"], what)
		if what == "item":
			assert_has(DB.balance.get_value(PATH + "gift.items"), r["item"])
			assert_ne(tr(r["name_key"]), r["name_key"])
		else:
			assert_between(int(r["amount"]), int(table[what]["min"]), int(table[what]["max"]))
		assert_true(_decide(&"gift_take"), what)
		if what != "item":
			assert_eq(Run.currency_value(StringName(what)), int(r["amount"]), what)
		assert_eq(_of("gift_taken").back()["kind"], what)
		assert_false(_decide(&"gift_take"), "tylko raz")
		Flow.stop()


func test_gift_items_work() -> void:
	for id: String in DB.balance.get_value(PATH + "gift.items"):
		_start(["gift"], _only(COMMON, {PATH + "gift.rewards": {"item": {"weight": 1}}, PATH + "gift.items": [id]}))
		assert_true(_decide(&"gift_take"), id)
		match id:
			"quartz":
				assert_eq(Run.crystal_count(&"quartz"), 1)
			"press":
				assert_eq(Run.souls, int(DB.balance.get_value("counter.press_souls")))
			_:
				assert_true(BattleReelSystem.BattleTrigger.has_part(id), id)
		assert_eq(Run.counter.uses, {}, "dar nie podnosi cen w Sklepie")
		Flow.stop()


func test_gift_falls_back_to_crystal_and_comes_with_leaving() -> void:
	_start(["gift"], _only(COMMON, {PATH + "gift.rewards": {"item": {"weight": 1}}, PATH + "gift.items": []}))
	assert_eq([_met()["data"]["reward"]["kind"], _met()["data"]["reward"]["crystal"]], ["crystal", "quartz"])
	assert_true(_decide(LEAVE))
	assert_eq(Run.crystal_count(&"quartz"), 1, "nieodebrany dar nie przepada")
	assert_eq([_of("gift_taken").size(), _of("encounter_closed").back()["used"]], [1, false])


func test_gift_odds_and_variants() -> void:
	_start(["gift"])
	var n := 10000
	var kinds := {}
	var who := {}
	for _i in n:
		var d := Encounter.Gift.draw()
		who[d["variant"]] = int(who.get(d["variant"], 0)) + 1
		assert_true((d["reward"]["kind"] == "perk") == (d["variant"] == "mentor"))
		if d["variant"] != "mentor":
			kinds[d["reward"]["kind"]] = int(kinds.get(d["reward"]["kind"], 0)) + 1
	var common := float(n - int(who["mentor"]))
	assert_almost_eq(kinds["item"] / common, 0.04, 0.01)
	assert_almost_eq(kinds["blood"] / common, 0.40, 0.02)
	var weights := {}
	var total := 0.0
	for v: Dictionary in DB.balance.get_value(PATH + "gift.variants"):
		weights[v["id"]] = float(v["weight"])
		total += float(v["weight"])
	assert_eq(who.size(), 5)
	for id: String in COMMON + ["mentor"]:
		assert_almost_eq(int(who.get(id, 0)) / float(n), weights[id] / total, 0.02, id)


func test_gift_variant_from_seed() -> void:
	var seen := {}
	for s in 40:
		var twice: Array = []
		for _i in 2:
			_start(["gift"], {}, {}, s)
			twice.append(JSON.stringify(_met()["data"]))
			seen[_met()["data"]["variant"]] = true
			assert_eq(_of("encounter_opened").back()["data"]["variant"], _met()["data"]["variant"])
			Flow.stop()
		assert_eq(twice[0], twice[1], "seed %d" % s)
	assert_eq(seen.size(), 5, "kazda odmiana osiagalna w grze")


func test_mentor_gives_a_perk() -> void:
	for leave: bool in [false, true]:
		_start(["gift"], _only(["mentor"]))
		var had := Run.perks.duplicate()
		var r: Dictionary = _met()["data"]["reward"]
		assert_eq([_met()["data"]["variant"], r["kind"], r["level_from"], r["level_to"]], ["mentor", "perk", 1, 2])
		assert_has(DB.balance.get_value("phase.reward.pool"), r["perk"])
		assert_ne(tr(r["name_key"]), r["name_key"])
		assert_true(_decide(LEAVE if leave else &"gift_take"))
		assert_eq(Run.perks, had + [StringName(str(r["perk"]))])
		assert_eq([_of("gift_taken").back()["variant"], _of("gift_taken").back()["perk"]], ["mentor", r["perk"]])
		assert_false(PhaseReward.candidates().has(StringName(str(r["perk"]))), "horda nie da go drugi raz")
		Flow.stop()


func test_mentor_perk_works_and_survives_a_save() -> void:
	_start(["gift"], _only(["mentor"], {"phase.reward.pool": ["quartz_seed"]}))
	var copy: Dictionary = JSON.parse_string(JSON.stringify(Save.run_to_dict()))
	assert_true(bool(GameAPI.resume_from_save(copy)["ok"]))
	assert_true(_decide(&"gift_take"))
	assert_eq(Run.perks, [&"quartz_seed"] as Array[StringName])
	assert_eq(Run.crystal_count(&"quartz"), 1, "efekt perka od razu")


func test_mentor_stays_away_without_a_perk_to_give() -> void:
	for over: Dictionary in [{"phase.reward.pool": []}, {"phase.reward.max_perks": 0}]:
		_start(["gift"], over)
		for _i in 200:
			assert_ne(Encounter.Gift.draw()["variant"], "mentor")
		Flow.stop()


# --- zaklad ----------------------------------------------------------------------------------------------------

func test_wager_only_what_player_has() -> void:
	_start(["wager"], {}, {"scrap": 10})
	var d: Dictionary = _met()["data"]
	assert_eq([d["currency"], d["have"], d["chance"]], ["scrap", 10, 0.5])
	assert_between(int(d["amount"]), 3, 7)
	assert_eq(d["pct"], int(d["amount"]) * 10)
	assert_eq(_action_of(&"wager_accept")[0]["cost"], {"scrap": d["amount"]})


func test_wager_skipped_with_empty_pockets() -> void:
	_start(["wager"])
	assert_eq(Run.phase.phase, PhaseSystem.BREAK)
	assert_eq(_of("encounter_opened").size(), 0)
	assert_eq(_phase()["route"][1]["state"], "done")


func test_wager_win_and_loss() -> void:
	for chance: float in [0.9999, 0.0001]:
		for wallet: Dictionary in [{"blood": 200}, {"souls": 40}, {"scrap": 9}, {"crystals": {"quartz": 3, "opal": 2}}]:
			_start(["wager"], {PATH + "wager.win_chance": chance}, wallet)
			var d: Dictionary = _met()["data"]
			var won := chance > 0.5
			assert_true(_decide(&"wager_accept"))
			var r: Dictionary = _met()["result"]
			assert_eq([r["won"], r["side"]], [won, "demon" if won else "controller"])
			var step := int(d["amount"]) * (1 if won else -1)
			if d["currency"] == "crystal":
				assert_between(int(d["amount"]), 2, 4)  # 30–70% z 5
				for id: String in wallet["crystals"]:
					assert_eq(Run.crystal_count(StringName(id)), int(wallet["crystals"][id])
						+ int(d["crystals"].get(id, 0)) * (1 if won else -1), id)
			else:
				assert_eq(Run.currency_value(StringName(str(d["currency"]))), int(d["have"]) + step)
			assert_eq(_of("coin_tossed").back()["place"], "wager")
			assert_eq(_of("wager_resolved").back()["amount"], d["amount"])
			assert_false(_decide(&"wager_accept"), "jeden rzut")
			Flow.stop()


func test_wager_stake_range_and_odds() -> void:
	_start(["wager"], {}, {"blood": 1000, "souls": 1000, "scrap": 1, "crystals": {"quartz": 1}})
	var n := 10000
	var pct := []
	var hits := 0
	var seen := {}
	var singles := {}
	for _i in n:
		var d := Encounter.Wager.draw()
		seen[d["currency"]] = true
		if d["have"] == 1:
			singles[d["amount"]] = true
		else:
			pct.append(d["pct"])
		hits += int(Encounter.Wager.CoinToss.toss(Encounter.Wager.TOSS_STREAM, float(d["chance"]))["won"])
	assert_eq(seen.size(), 4)
	assert_eq(singles, {1: true}, "z jednej sztuki stawka to ta sztuka")
	assert_eq([pct.min(), pct.max()], [30, 70])
	assert_almost_eq(hits / float(n), 0.5, 0.015, "szansa pokazana = szansa w kodzie")


# --- „?”, boty, dane -------------------------------------------------------------------------------------------

func test_inside_mystery_room() -> void:
	for kind: String in Route.ENCOUNTERS:
		_start(["mystery"], {"phase.route.choice.mystery.weights": {kind: 1, "standard": 0.000001}}, {"blood": 100})
		var node: Dictionary = _phase()["route"][1]
		assert_eq([_phase()["phase"], node["kind"], node["state"], node["room"], node["inside"]],
			["encounter", "mystery", "current", "mystery", kind], kind)
		assert_eq([_met()["kind"], _met()["source"]], [kind, "mystery"])
		assert_false(Encounter.can_open(kind, Run.phase.plan), "drugiego takiego na pietrze nie bedzie")
		assert_true(_decide(LEAVE))
		assert_eq([Run.phase.phase, _phase()["route"].size()], [PhaseSystem.BREAK, 4], kind)
		Flow.stop()


func test_mystery_pool_without_wager_for_the_broke() -> void:
	_start(["mystery"])
	Run.blood = 0
	Run.phase.plan = Run.phase.plan.duplicate(true)
	for e: Dictionary in Run.phase.plan:
		e["stops"] = []
	assert_false(Encounter.can_open("wager", Run.phase.plan))
	assert_true(Encounter.can_open("gift", Run.phase.plan))


func test_bots_pass_every_encounter() -> void:
	for kind: String in Route.ENCOUNTERS:
		for bot: BotBase in [BotBase.new(3), BotRandom.new(3)]:
			_start([kind], {}, {"blood": 500, "souls": 500, "scrap": 50})
			bot.phase_step()
			assert_ne(Run.phase.phase, PhaseSystem.ENCOUNTER, kind)
			Flow.stop()
	assert_eq(_of("crystal_traded").size(), 2)
	assert_eq(_of("gift_taken").size(), 2)


func test_validate() -> void:
	var keys: Dictionary = DB._string_keys()
	assert_eq(Encounter.validate(keys), [] as Array[String])
	DB.balance.override(PATH + "chance", 2.0)
	DB.balance.override(PATH + "wager.pct_max", 0.1)
	DB.balance.override(PATH + "gift.items", ["nope"])
	DB.balance.override(PATH + "crystal.prices.opal.scrap", 0)
	assert_eq(Encounter.validate(keys).size(), 4)
