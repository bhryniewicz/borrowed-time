extends GutTest
# Spotkania na trasie (EncounterSystem, phase.route.encounters): miejsca i limity, Paser, dar, zaklad diabla,
# zle eventy (tylko pod „?”), wezel trasy i przejscie dalej, pokoj „?”, zapis w srodku, boty, walidacja.
# Dzial umow: test_encounter_contracts.

const Flow := preload("res://tests/fixtures/phase_flow.gd")
const Recorder := preload("res://tests/fixtures/event_recorder.gd")
const Gen := preload("res://scripts/systems/floor_gen.gd")
const Route := preload("res://scripts/systems/floor_route.gd")
const Encounter := preload("res://scripts/systems/encounter_system.gd")
const PATH := "phase.route.encounters."
const MYSTERY := "phase.route.choice.mystery.weights"
const LEAVE: StringName = &"leave_encounter"
const NAMES := ["encounter_opened", "encounter_closed", "crystal_traded", "gift_taken", "wager_resolved",
	"encounter_resolved", "alembic_escaped", "reels_spun", "reels_bonus_spun", "battle_reels_spun", "spell_cast",
	"floor_entered", "coin_tossed", "route_node_entered", "crystal_spent", "crystal_gained", "play_wait_changed"]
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
	for _i in int(wallet.get("vessels", 0)):
		Run.survivors.brew(Run.survivors.spawn(1))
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
		return Route.OPEN.any(func(k: String) -> bool: return plan[i]["stops"].has(k)))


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
	assert_false(Route.BAD.any(func(k: String) -> bool: return kinds.has(k)), "zle eventy tylko pod „?”")
	assert_false(kinds.has("contracts"), "Dzial umow tylko pod „?”")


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
	for kind: String in Route.OPEN:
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
	for kind: String in Route.OPEN:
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


func test_mentor_gives_a_new_perk_when_nothing_to_upgrade() -> void:
	for leave: bool in [false, true]:
		_start(["gift"], _only(["mentor"]))
		var had := Run.perks.duplicate()
		var r: Dictionary = _met()["data"]["reward"]
		assert_eq([_met()["data"]["variant"], r["kind"], r["level_from"], r["level_to"]], ["mentor", "perk", 0, 1])
		assert_has(DB.balance.get_value("phase.reward.pool"), r["perk"])
		assert_ne(tr(r["name_key"]), r["name_key"])
		assert_true(_decide(LEAVE if leave else &"gift_take"))
		assert_eq(Run.perks, had + [StringName(str(r["perk"]))])
		assert_eq([_of("gift_taken").back()["variant"], _of("gift_taken").back()["perk"]], ["mentor", r["perk"]])
		assert_eq([_of("gift_taken").back()["level_from"], _of("gift_taken").back()["level_to"]], [0, 1])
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


# --- zle eventy ------------------------------------------------------------------------------------------------

## Pokoj „?”, w ktorym jest ten event.
func _bad(kind: String, wallet: Dictionary = {}, over: Dictionary = {}, life_seed: int = Flow.SEED) -> void:
	_start(["mystery"], over.merged({MYSTERY: {kind: 1, "standard": 0.000001}}), wallet, life_seed)
	assert_eq([_met()["kind"], _met()["source"], _met()["done"]], [kind, "mystery", false])


func _price(kind: String) -> int:
	return int(DB.balance.get_value(PATH + kind + ".price"))


func test_bad_event_content_and_leaving_takes_the_penalty() -> void:
	for kind: String in Route.BAD:
		_bad(kind, {"blood": 500, "vessels": 2})
		var d: Dictionary = _met()["data"]
		for key: String in [d["name_key"], d["desc_key"], d["penalty"]["desc_key"]]:
			assert_ne(tr(key), key)
		assert_eq(d["price"], _price(kind), kind)
		assert_eq(_action_of(&"encounter_accept").size(), 1, kind)
		assert_eq(_action_of(&"encounter_pay").size(), int(_price(kind) > 0), kind)
		assert_true(_decide(LEAVE), kind)
		assert_eq([_of("encounter_resolved").back()["kind"], _of("encounter_resolved").back()["outcome"]],
			[kind, "accepted"])
		assert_eq(_of("encounter_closed").back()["used"], false, kind)
		assert_eq(Run.blood, 500, kind)
		Flow.stop()


func test_saboteur_changes_nothing() -> void:
	_bad("saboteur", {"blood": 100, "vessels": 1})
	var before := [_wallet(), JSON.stringify(Run.machines.to_json()), JSON.stringify(Run.survivors.alembic_json())]
	assert_true(_decide(&"encounter_accept"))
	assert_eq([_wallet(), JSON.stringify(Run.machines.to_json()), JSON.stringify(Run.survivors.alembic_json())], before)
	assert_eq(_of("encounter_resolved").size(), 1)
	assert_true(_met()["done"])
	assert_false(_decide(&"encounter_accept"), "tylko raz")


func test_capsule_escape_pay_or_lose_one_vessel() -> void:
	var cost := _price("capsule_escape")
	_bad("capsule_escape", {"blood": cost, "vessels": 2})
	assert_eq([_met()["data"]["penalty"]["random"], _met()["data"]["penalty"]["filled"]], [true, 2])
	assert_eq(_action_of(&"encounter_pay")[0]["cost"], {"blood": cost})
	assert_true(_decide(&"encounter_pay"))
	assert_eq([Run.blood, Run.survivors.free_cauldrons(), _met()["result"]["vessel"]], [0, 1, {}])
	assert_eq([_met()["result"]["outcome"], _met()["result"]["paid"]], ["paid", cost])
	assert_true(_decide(LEAVE))
	assert_eq(_of("encounter_resolved").size(), 1, "po wykupie nie ma kary")
	Flow.stop()
	_bad("capsule_escape", {"blood": cost - 1, "vessels": 2})
	assert_eq(_action_of(&"encounter_pay")[0]["why_disabled"], &"no_currency")
	assert_false(_decide(&"encounter_pay"))
	assert_true(_decide(&"encounter_accept"))
	var lost: Dictionary = _met()["result"]["vessel"]
	assert_eq([Run.blood, Run.survivors.free_cauldrons()], [cost - 1, 2])
	assert_false(Run.survivors.cauldrons[int(lost["cauldron"])].occupied())
	assert_eq([lost["state"], _of("alembic_escaped").back()], ["working", lost])


func test_capsule_escape_is_random_and_takes_ready_ones_too() -> void:
	var seen := {}
	for s in 20:
		_bad("capsule_escape", {"vessels": 3}, {}, s)
		Run.survivors._alembic_finish(1)
		assert_true(_decide(&"encounter_accept"))
		var lost: Dictionary = _met()["result"]["vessel"]
		seen[int(lost["cauldron"])] = true
		assert_eq([lost["state"] == "ready", lost["crystal"] != ""], [lost["cauldron"] == 1, lost["cauldron"] == 1])
		Flow.stop()
	assert_eq(seen.size(), 3)


func test_capsule_escape_needs_a_filled_vessel() -> void:
	_start(["mystery"], {MYSTERY: {"capsule_escape": 1, "standard": 0.000001}})
	assert_eq(Run.phase.phase, PhaseSystem.BREAK, "pusty Alembik: zwykla sala")
	assert_false(Encounter.can_open("capsule_escape", []))
	assert_eq(Encounter.CapsuleEscape.draw(), {})
	Run.survivors.brew(Run.survivors.spawn(1))
	assert_true(Encounter.can_open("capsule_escape", []))


func test_broken_drum_has_no_way_out_and_waits_once() -> void:
	_bad("broken_drum", {"blood": 100000})
	assert_eq(_action_of(&"encounter_pay"), [])
	assert_false(_decide(&"encounter_pay"))
	assert_false(GameAPI.snapshot()["run"]["reels"]["dud_next"])
	assert_true(_decide(&"encounter_accept"))
	assert_true(GameAPI.snapshot()["run"]["reels"]["dud_next"])
	assert_true(GameAPI.snapshot()["run"]["battle_reels"]["dud_next"])
	assert_false(Encounter.can_open("broken_drum", []), "drugi nie przyjdzie, poki pierwszy czeka")
	var copy: Dictionary = JSON.parse_string(JSON.stringify(Save.run_to_dict()))
	assert_true(bool(GameAPI.resume_from_save(copy)["ok"]))
	assert_true(Run.reels.dud_next, "zapis pamieta")


## Same zwyciezkie siatki, a zepsute krecenie nic nie daje; nastepne placi.
func test_dud_spin_on_the_prep_machine() -> void:
	_bad("broken_drum", {}, {"reels.fuel": "coins", "reels.symbols": [
		{"id": "blood", "weight": 1, "res": "blood", "amount": 50, "grade": 1}]})
	assert_true(_decide(LEAVE))
	Run.blood = 1000
	var cost := int(_action_of(&"pull_lever")[0]["cost"]["blood"])
	assert_gt(cost, 0)
	assert_true(_decide(&"pull_lever"))
	var spun: Dictionary = _of("reels_spun").back()
	assert_eq([spun["dud"], spun["wins"], spun["lines"], spun["tier"], spun["grid"].size()], [true, [], [], 0, 9])
	assert_eq([Run.blood, Run.reels.spins, Run.reels.dud_next], [1000 - cost, 1, false], "koszt tak, wyplata nie")
	assert_false(Run.reels.class_power.last_ok, "respin nie odzyska wygranej")
	assert_true(_decide(&"pull_lever"))
	assert_false(_of("reels_spun").back()["dud"])
	assert_gt(Run.blood, 1000 - cost * 2)


## Same czaszki: zepsute krecenie nie uruchamia bonusu, nastepne juz tak (autor 31.12.2026).
func test_dud_spin_never_starts_the_bonus() -> void:
	_bad("broken_drum", {}, {"reels.fuel": "coins", "reels.symbols": [
		{"id": "skull", "weight": 1, "res": "blood", "amount": 6, "grade": 2}]})
	assert_true(_decide(LEAVE))
	Run.blood = 1000
	assert_true(Run.reels.dud_now())
	assert_true(_decide(&"pull_lever"))
	assert_eq([_of("reels_spun").back()["bonus_triggered"], Run.reels.mode, Run.reels.bonus_spins_left],
		[false, ReelSystem.MODE_NORMAL, 0])
	assert_eq(Run.reels.dud_next, false)
	assert_true(_decide(&"pull_lever"))
	assert_eq([_of("reels_spun").back()["bonus_triggered"], Run.reels.mode], [true, ReelSystem.MODE_BONUS])


## Darmowe krecenia – beben bonusowy i moc klasy – placa normalnie, a zepsuty beben czeka dalej na platne.
func test_dud_spares_free_spins() -> void:
	_bad("broken_drum", {}, {"reels.fuel": "coins", "reels.bonus.drum": ["big_blood"], "reels.symbols": [
		{"id": "blood", "weight": 1, "res": "blood", "amount": 50, "grade": 1}]})
	assert_true(_decide(LEAVE))
	Run.reels.mode = ReelSystem.MODE_BONUS
	Run.reels.bonus_spins_left = 1
	Run.blood = 0
	assert_false(Run.reels.dud_now(), "wajcha bez X")
	assert_true(_decide(&"pull_lever"))
	assert_eq(int(_of("reels_bonus_spun").back()["amount"]), Run.blood)
	assert_gt(Run.blood, 0)
	assert_true(Run.reels.dud_next and Run.reels.dud_now(), "czeka na platne")
	Run.reels.class_power.armed = ReelClassPower.FX_FREE_SPIN
	assert_false(Run.reels.dud_now())
	var before := Run.blood
	assert_true(_decide(&"pull_lever"))
	assert_false(_of("reels_spun").back()["dud"])
	assert_gt(Run.blood, before)
	assert_true(Run.reels.dud_next)
	assert_true(_decide(&"pull_lever"))
	assert_eq([_of("reels_spun").back()["dud"], Run.reels.dud_next], [true, false])


func test_dud_spin_on_the_battle_machine() -> void:
	_bad("broken_drum")
	assert_true(_decide(LEAVE))
	assert_true(Flow.act(&"start_wave"))
	Run.blood = 1000
	Run.souls = 1000
	var meters := Run.battle.meters.duplicate()
	assert_true(_decide(&"battle_pull"))
	var spun: Dictionary = _of("battle_reels_spun").back()
	assert_eq([spun["dud"], spun["spells"], spun["gained"], spun["grid"].size()], [true, [], {}, 9])
	assert_eq([Run.battle.meters, _of("spell_cast").size(), Run.reels.dud_next], [meters, 0, false])
	assert_lt(Run.blood + Run.souls, 2000, "koszt normalny")
	assert_true(_decide(&"battle_pull"))
	assert_false(_of("battle_reels_spun").back()["dud"])
	assert_ne(Run.battle.meters, meters)


func test_clockmaker_range_and_price() -> void:
	var low := int(DB.balance.get_value(PATH + "clockmaker.cut_s.min"))
	var high := int(DB.balance.get_value(PATH + "clockmaker.cut_s.max"))
	assert_gt(_price("clockmaker"), _price("capsule_escape") * 2, "wykup za duza cene")
	_bad("clockmaker", {"blood": _price("clockmaker")})
	var seen := {}
	for _i in 500:
		seen[int(Encounter.Clockmaker.draw()["penalty"]["cut_s"])] = true
	assert_eq([seen.keys().min(), seen.keys().max(), seen.size()], [low, high, high - low + 1])
	assert_eq(_met()["data"]["penalty"]["desc_args"], {"n": _met()["data"]["penalty"]["cut_s"]})
	assert_true(_decide(&"encounter_pay"))
	assert_eq([Run.blood, _phase()["next_floor_cut_s"], _met()["result"]["cut_s"]], [0, 0, 0])


## Zegar pietra: dokladnie tyle sekund mniej, ile pokazal event, i tylko raz. Na dnie nie ma czego skracac.
func test_clockmaker_cuts_only_the_next_floor() -> void:
	_bad("clockmaker", {}, {"phase.floor_time_s": {"min": 600, "max": 600}})
	var cut := int(_met()["data"]["penalty"]["cut_s"])
	var sand := Run.sand_ticks
	assert_true(_decide(&"encounter_accept"))
	assert_eq([_phase()["next_floor_cut_s"], _met()["result"]["cut_s"]], [cut, cut])
	assert_eq(Run.sand_ticks, sand, "to pietro bez zmian")
	assert_eq(PhaseSystem.Readout._time_s("min"), 600.0 - cut, "oferta zejscia pokazuje skrocony czas")
	var copy: Dictionary = JSON.parse_string(JSON.stringify(Save.run_to_dict()))
	assert_true(bool(GameAPI.resume_from_save(copy)["ok"]))
	assert_eq(Run.phase.next_floor_cut_s, cut, "zapis pamieta")
	Run.phase._enter_floor(2)
	assert_eq([Hourglass.sand_s(), _of("floor_entered").back()["cut_s"], Run.phase.next_floor_cut_s],
		[600.0 - cut, cut, 0])
	Run.phase._enter_floor(1)
	assert_eq([Hourglass.sand_s(), _of("floor_entered").back()["cut_s"]], [600.0, 0], "nastepne juz pelne")
	Flow.stop()
	_start(["mystery"])
	assert_true(Encounter.can_open("clockmaker", []))
	Run.phase.depth = Run.phase.depths_total
	assert_false(Encounter.can_open("clockmaker", []))


## Pod „?” dary do zlych jak 60 do 40, takze gdy czesc zlych nie moze sie trafic; jawny Dar jest rzadki.
func test_gifts_live_under_the_question_mark() -> void:
	for vessels: int in [0, 1]:
		_start([], {}, {"vessels": vessels})
		Run.phase.plan[1]["stops"] = ["mystery"]
		var pool := PhaseSystem.RoomChoice.mystery_pool(Run.phase)
		var bad: Array = Route.BAD.filter(func(k: String) -> bool: return pool.has(k))
		assert_eq(bad.size(), 3 + vessels)
		var sum: float = bad.reduce(func(t: float, k: String) -> float: return t + pool[k], 0.0)
		assert_almost_eq(pool["gift"] / (pool["gift"] + sum), 0.6, 0.0001)
		assert_eq(pool.values().max(), pool["gift"], "dar najczestszy")
		assert_true(["standard", "swarm", "trickle", "elite", "mini_boss", "crystal"].all(func(k: String) -> bool:
			return pool.has(k)), "dawna zawartosc zostaje")
		Flow.stop()
	var open := {}
	for s in 4000:
		Rng.set_seed(s)
		var plan := Gen.make_floor(1)
		for i: int in _places(plan):
			open[plan[i]["stops"][0]] = int(open.get(plan[i]["stops"][0], 0)) + 1
	assert_between(int(open["gift"]), 1, roundi(4000 * 0.06))
	assert_gt(int(open["wager"]), int(open["gift"]) * 2)


func test_bots_settle_every_bad_event() -> void:
	for kind: String in Route.BAD:
		for pays: float in [0.0, 1.0]:
			_bad(kind, {"blood": 1000, "vessels": 1})
			var bot := BotBase.new(3)
			bot.bad_pay_chance = pays
			bot.encounter_step()
			assert_ne(Run.phase.phase, PhaseSystem.ENCOUNTER, kind)
			assert_eq(_of("encounter_resolved").back()["outcome"],
				"paid" if pays > 0.0 and _price(kind) > 0 else "accepted", kind)
			assert_true(_of("encounter_closed").back()["used"], kind)
			Flow.stop()


func test_save_in_the_middle_of_a_bad_event() -> void:
	for kind: String in Route.BAD:
		for used: bool in [false, true]:
			_bad(kind, {"vessels": 2})
			if used:
				assert_true(_decide(&"encounter_accept"))
			var before := JSON.stringify(Run.snapshot())
			var copy: Dictionary = JSON.parse_string(JSON.stringify(Save.run_to_dict()))
			assert_true(bool(GameAPI.resume_from_save(copy)["ok"]), kind)
			assert_true(JSON.stringify(Run.snapshot()) == before, kind + " po wczytaniu")
			Flow.stop()


# --- „?”, boty, dane -------------------------------------------------------------------------------------------

func test_inside_mystery_room() -> void:
	for kind: String in Route.ENCOUNTERS:
		_start(["mystery"], {"phase.route.choice.mystery.weights": {kind: 1, "standard": 0.000001}},
			{"blood": 300, "vessels": 1})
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
	for kind: String in Route.OPEN:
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
	DB.balance.override(PATH + "clockmaker.cut_s.max", 1)
	DB.balance.override(PATH + "broken_drum.price", 5)
	DB.balance.override(PATH + "capsule_escape.price", 0)
	DB.balance.override(PATH + "saboteur.penalty_key", "nope")
	DB.balance.override(PATH + "bad.weights.saboteur", -1)
	assert_eq(Encounter.validate(keys).size(), 9)
