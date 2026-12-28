extends GutTest
# Umowy na boku (SideDealSystem, przystanek event na trasie): oferta, podpis kazdego druku, odmowa, podejrzenie,
# uniewaznienie przez kontrolera, zapis, boty.

const Flow := preload("res://tests/fixtures/phase_flow.gd")
const Recorder := preload("res://tests/fixtures/event_recorder.gd")
const Route := preload("res://scripts/systems/floor_route.gd")
const SideDeals := preload("res://scripts/systems/side_deal_system.gd")
const NAMES := ["side_deal_offered", "side_deal_accepted", "side_deal_declined", "side_deal_voided",
	"suspicion_changed", "screen_opened", "screen_closed", "route_node_entered", "phase_changed", "shackle_offer"]
const ACCEPT: StringName = &"side_deal_accept"
const DECLINE: StringName = &"side_deal_decline"
const RICH := 100000

var rec: RefCounted


func before_each() -> void:
	rec = Recorder.new(NAMES)
	_start()


func after_each() -> void:
	rec.call(&"stop")
	Flow.stop()


func _start(overrides: Dictionary = {}, life_seed: int = Flow.SEED) -> void:
	# Oferta przed 2. wpisem = zaraz po pierwszej fali.
	Flow.start({"phase.route.event.enabled": true, "phase.route.event.before": [2],
		"side_deals.doors.enabled": false, "phase.route.firms.from_floor": 1}.merged(overrides, true),
		Flow.PLANS, life_seed)


func _of(event: String) -> Array:
	return rec.call(&"of", event)


func _deals() -> Dictionary:
	return GameAPI.snapshot()["run"]["side_deals"]


func _go() -> void:
	assert_true(Flow.until(PhaseSystem.EVENT))


## Oferta zlozona z podanych drukow (reszta jak po wylosowaniu).
func _put(ids: Array) -> void:
	Run.side_deals.offered.assign(ids)


func _sign(id: String) -> Dictionary:
	return GameAPI.decide({"id": ACCEPT, "params": {"id": id}})


func _rich() -> void:
	Run.blood = RICH
	Run.souls = RICH
	Run.scrap = RICH


func _kinds() -> Array:
	return Run.phase.route_nodes().map(func(n: Dictionary) -> String: return n["kind"])


func test_stop_waits_with_clock_stopped() -> void:
	assert_eq(_kinds(), ["battle", "event", "mini_boss", "battle", "shop", "mini_boss"])
	_go()
	assert_eq(GameAPI.overlay(), &"side_deal")
	assert_true(Run.phase.is_untimed())
	var states: Array = Run.phase.route_nodes().map(func(n: Dictionary) -> String: return n["state"])
	assert_eq(states, ["done", "current", "next", "locked", "locked", "locked"])
	var sand := Run.sand_ticks
	GameAPI.advance(DB.balance.s_to_ticks(300.0))
	assert_eq(Run.phase.phase, PhaseSystem.EVENT, "bez limitu")
	assert_eq(Run.sand_ticks, sand, "zegar stoi")
	assert_eq(_of("side_deal_offered").size(), 1)
	assert_eq(_of("screen_opened").back()["id"], "side_deal")
	assert_eq(_of("route_node_entered").back()["kind"], "event")
	var ids: Array = GameAPI.available_actions().map(func(a: Dictionary) -> StringName: return a["id"])
	assert_eq(ids, [ACCEPT, ACCEPT, ACCEPT, DECLINE, &"open_menu"])


func test_decline_is_free_and_goes_on() -> void:
	_go()
	var before := [Run.blood, Run.souls, Run.scrap, Run.sand_ticks]
	assert_true(Flow.act(DECLINE))
	assert_eq([Run.blood, Run.souls, Run.scrap, Run.sand_ticks], before)
	assert_eq(Run.phase.phase, PhaseSystem.HORDE_READY)
	assert_false(Hourglass.is_paused())
	assert_eq(_of("side_deal_declined").size(), 1)
	assert_eq(_of("suspicion_changed").size(), 0)
	assert_eq(_deals()["offer"], {})
	assert_false(Flow.act(DECLINE), "druga odmowa niemozliwa")
	assert_eq(_of("screen_closed").back()["id"], "side_deal")


func test_draw_only_of_the_floor_firm() -> void:
	for who: String in ["nimbus", "sulphur"]:
		for s in 20:
			Rng.set_seed(s)
			assert_true(Run.side_deals.open(1, who))
			assert_eq(Run.side_deals.offered.size(), 3)
			for id: String in Run.side_deals.offered:
				assert_eq(str(SideDeals.offer_def(id)["firm"]), who)
				assert_eq(Run.side_deals.offered.count(id), 1)
				assert_ne(id, "warranty", "nic nie jest zepsute")
	assert_false(Run.side_deals.open(1, ""))


func test_same_seed_same_offer() -> void:
	_go()
	var first: Array = Run.side_deals.offered.duplicate()
	_start()
	_go()
	assert_eq(Run.side_deals.offered, first)


func test_accept_pays_and_raises_suspicion() -> void:
	_go()
	_put(["procedure", "head_contract"])
	Run.scrap = 0
	var a := Flow.action(ACCEPT)
	assert_eq(a["cost"], {"scrap": 4})
	assert_eq(a["why_disabled"], &"no_currency")
	assert_false(bool(_sign("procedure")["ok"]))
	assert_false(bool(_sign("onyx")["ok"]), "druku spoza oferty nie da sie podpisac")
	Run.scrap = 6
	var base := Run.effects.stat(&"trap_damage_mult")
	assert_true(bool(_sign("procedure")["ok"]))
	assert_eq(Run.scrap, 2)
	assert_almost_eq(Run.effects.stat(&"trap_damage_mult"), base * 1.1, 0.001)
	assert_eq(Run.phase.phase, PhaseSystem.HORDE_READY)
	var d := _deals()
	assert_eq(float(d["suspicion"]), 50.0)
	assert_eq(d["at_risk"], "procedure")
	assert_eq(d["signed"][0]["id"], "procedure")
	assert_eq(_of("side_deal_accepted")[0]["cost"], {"scrap": 4})
	assert_eq(_of("suspicion_changed")[0]["reason"], "accepted")
	assert_almost_eq(float(d["controller_chance"]), float(a["preview"]["chance_after"]), 0.000001)
	assert_false(Run.side_deals._pool("nimbus").has("procedure"), "podpisana nie wraca")


## Kazdy druk sie wykonuje: zysk od razu albo w petli pietra.
func test_every_offer_works() -> void:
	for o: Dictionary in DB.side_deals["offers"].duplicate(true):
		var id := str(o["id"])
		_start()
		_go()
		_rich()
		if id == "warranty":
			Run.machines.instances[0].hp = 1.0
		_put([id])
		var was := {"blood": Run.blood, "souls": Run.souls, "scrap": Run.scrap, "sand": Run.sand_ticks,
			"quartz": Run.crystal_count(&"quartz"), "onyx": Run.crystal_count(&"onyx"),
			"mods": Run.effects.layer.mods.size()}
		assert_true(bool(_sign(id)["ok"]), id)
		assert_eq(Run.currency_value(&"souls"), was["souls"] - (int(o["cost"]) if o.get("currency") == "souls" else 0), id)
		var mods: int = (o["effects"] as Array).filter(func(e: Dictionary) -> bool: return e["type"] == "stat_mod").size()
		assert_eq(Run.effects.layer.mods.size(), int(was["mods"]) + mods, id)
		match id:
			"warranty":
				assert_eq(MachineHealth.points(Run.machines.instances[0]), Run.machines.instances[0].hp_max)
			"quartz":
				assert_eq(Run.crystal_count(&"quartz"), int(was["quartz"]) + 2)
			"onyx":
				assert_eq(Run.crystal_count(&"onyx"), int(was["onyx"]) + 1)
				assert_eq(int(was["sand"]) - Run.sand_ticks, DB.balance.s_to_ticks(40.0))
			"valves":
				assert_eq(Run.scrap, int(was["scrap"]) + 8)
			"advance":
				assert_eq(Run.blood, int(was["blood"]) + 150)
				_loses_after(180.0, 45.0)
			"overpressure":
				_loses_after(90.0, 10.0)
				_loses_after(90.0, 10.0)
			"merit_bonus":
				var blood := Run.blood
				EventBus.emit(&"wave_cleared", {"depth": 1, "wave": 2, "kind": "horde", "time_s": 1.0})
				assert_eq(Run.blood, blood + 25)


## Po `s` sekundach gry (czekanie w HORDE_READY) z zegara znika dodatkowe `lost`.
func _loses_after(s: float, lost: float) -> void:
	Run.sand_ticks = DB.balance.s_to_ticks(5000.0)
	GameAPI.advance(DB.balance.s_to_ticks(s))
	assert_almost_eq(Hourglass.sand_s(), 5000.0 - s - lost, 0.2)


func test_hook_cannot_end_the_run() -> void:
	_go()
	_put(["onyx"])
	Run.sand_ticks = DB.balance.s_to_ticks(20.0)
	assert_true(bool(_sign("onyx")["ok"]))
	assert_almost_eq(Hourglass.sand_s(), Run.effects.stat(&"curse_floor_s"), 0.01)
	assert_true(Run.is_alive)


func test_suspicion_raises_controller_weight() -> void:
	DB.balance.override("reels.visit.first_floor_min_spins", 0)
	var at := ReelSystem.symbol_ids().find("controller")
	assert_gte(at, 0)
	var clean := float(ReelSystem.symbol_weights()[at])
	var others := ReelSystem.symbol_weights().slice(0, at)
	Run.side_deals.signed.assign([{"id": "advance", "firm": "sulphur", "risk_pct": 30.0, "annullable": false, "depth": 1}])
	assert_almost_eq(float(ReelSystem.symbol_weights()[at]), clean * 1.3, 0.000001)
	assert_eq(ReelSystem.symbol_weights().slice(0, at), others, "reszta wag bez zmian")
	var total := 0.0
	for w: float in ReelSystem.symbol_weights():
		total += w
	var p := 1.0 - pow(1.0 - clean * 1.3 / total, 9)
	assert_almost_eq(float(_deals()["controller_chance"]), p, 0.000001, "liczba dla gracza = szansa z wag")
	for i in 9:
		Run.side_deals.signed.append({"id": "x%d" % i, "firm": "sulphur", "risk_pct": 30.0, "annullable": false,
			"depth": 1})
	assert_eq(Run.side_deals.suspicion(), 150.0, "sufit")


## Pokazana szansa = czestosc kontrolera na siatce (wagi podniesione, zeby proba byla mala).
func test_shown_chance_matches_rolls() -> void:
	DB.balance.override("reels.symbols", [{"id": "dud", "weight": 20}, {"id": "controller", "weight": 0.5, "visit": true}])
	DB.balance.override("reels.visit.first_floor_min_spins", 0)
	Run.side_deals.signed.assign([{"id": "advance", "firm": "sulphur", "risk_pct": 60.0, "annullable": false, "depth": 1}])
	var ids := ReelSystem.symbol_ids()
	var weights := ReelSystem.symbol_weights()
	var n := 10000
	var hits := 0
	for _i in n:
		var any := false
		for _c in 9:
			any = str(Rng.pick_weighted(&"reels", ids, weights)) == "controller" or any
		hits += int(any)
	assert_almost_eq(hits / float(n), float(_deals()["controller_chance"]), 0.015)


func test_controller_voids_shown_contract() -> void:
	DB.balance.override("side_deals.risk_cap_pct", 1000)  # suma bez sufitu, zeby bylo widac spadek
	_go()
	_put(["overpressure"])
	assert_true(bool(_sign("overpressure")["ok"]))
	Run.side_deals.signed.push_front({"id": "procedure", "firm": "nimbus", "risk_pct": 50.0, "annullable": true,
		"depth": 1})
	Run.side_deals.signed.append({"id": "advance", "firm": "sulphur", "risk_pct": 100.0, "annullable": false, "depth": 1})
	assert_eq(_deals()["at_risk"], "overpressure", "najwieksze ryzyko z uniewaznialnych")
	DB.balance.override("reels.visit.first_floor_min_spins", 0)
	Run.years_sys.visit.request([4] as Array[int], 1)
	assert_eq(_of("side_deal_voided").size(), 0, "najpierw wejscie kontrolera")
	GameAPI.advance(DB.balance.s_to_ticks(float(DB.balance.get_value("reels.visit.delay_s", 0.0))) + 2)
	assert_eq(_of("side_deal_voided"), [{"id": "overpressure", "firm": "sulphur", "risk_pct": 100.0, "depth": 1}])
	assert_eq(_of("shackle_offer").size(), 1, "potem zwykla oferta")
	assert_eq(Run.effects.stat(&"trap_damage_mult"), 1.0, "zysk zniknal")
	assert_eq(Run.effects.periodics.size(), 0, "haczyk zniknal")
	assert_eq(Run.side_deals.suspicion(), 150.0)
	assert_eq(_of("suspicion_changed").back()["reason"], "voided")
	assert_eq(_deals()["voided"], ["overpressure"])
	assert_eq(_deals()["at_risk"], "procedure")
	assert_false(Run.side_deals._pool("sulphur").has("overpressure"))


func test_controller_without_contracts() -> void:
	assert_eq(Run.side_deals.on_controller(), "")
	assert_eq(_of("side_deal_voided").size(), 0)


## Druk pokazuje przed podpisem, co przepadnie przy kontroli po podpisie.
func test_paper_shows_what_inspection_takes() -> void:
	assert_eq(Run.side_deals.offer_json("onyx")["at_risk_after"], "", "nieuniewaznialna")
	assert_eq(Run.side_deals.offer_json("procedure")["at_risk_after"], "SIDE_PROCEDURE_NAME")
	Run.side_deals.signed.append({"id": "overpressure", "firm": "sulphur", "risk_pct": 100.0, "annullable": true,
		"depth": 1})
	assert_eq(Run.side_deals.offer_json("procedure")["at_risk_after"], "SIDE_OVERPRESSURE_NAME", "wieksze ryzyko")
	assert_eq(Run.side_deals.offer_json("head_contract")["at_risk_after"], "SIDE_HEAD_CONTRACT_NAME", "remis: nowsza")


func test_newest_goes_first_on_tie() -> void:
	for id: String in ["second_shift", "head_contract"]:
		Run.side_deals.signed.append({"id": id, "firm": "sulphur", "risk_pct": 100.0, "annullable": true, "depth": 1})
	assert_eq(Run.side_deals.at_risk(), "head_contract")


func _reload() -> void:
	var copy: Dictionary = JSON.parse_string(JSON.stringify(Save.run_to_dict()))
	assert_true(bool(GameAPI.resume_from_save(copy)["ok"]))


func test_save_after_signing_keeps_contract() -> void:
	_go()
	assert_eq(GameAPI.run_save_block(), GameAPI.WHY_DECISION_OPEN, "w trakcie oferty jak przy innych decyzjach")
	Run.phase.floor_firm["firm"] = "sulphur"  # druk podlozony recznie: firma pietra musi sie z nim zgadzac
	_put(["overpressure"])
	assert_true(bool(_sign("overpressure")["ok"]))
	assert_eq(GameAPI.run_save_block(), &"")
	var before := JSON.stringify(Run.snapshot())
	_reload()
	assert_eq(JSON.stringify(Run.snapshot()), before)
	assert_eq(Run.side_deals.suspicion(), 100.0)
	_loses_after(90.0, 10.0)
	assert_eq(Run.side_deals.on_controller(), "overpressure")
	assert_eq(Run.effects.stat(&"trap_damage_mult"), 1.0)


func test_state_with_open_offer_survives_codec() -> void:
	_go()
	var before := JSON.stringify(Run.snapshot())
	_reload()
	assert_eq(JSON.stringify(Run.snapshot()), before)
	assert_true(Flow.act(DECLINE))
	assert_eq(Run.phase.phase, PhaseSystem.HORDE_READY)


func test_event_then_shop_before_same_entry() -> void:
	_start({"phase.route.shop_before": [2]})
	assert_eq(_kinds().slice(0, 4), ["battle", "event", "shop", "mini_boss"])
	var states := func() -> Array:
		return Run.phase.route_nodes().slice(0, 4).map(func(n: Dictionary) -> String: return n["state"])
	_go()
	assert_eq(states.call(), ["done", "current", "next", "locked"])
	assert_true(Flow.act(DECLINE))
	assert_eq(Run.phase.phase, PhaseSystem.SHOP)
	assert_eq(states.call(), ["done", "done", "current", "next"])
	assert_true(Flow.act(&"leave_shop"))
	assert_eq(states.call(), ["done", "done", "done", "current"])


func test_switch_and_empty_pool() -> void:
	_start({"phase.route.event.enabled": false})
	assert_false(_kinds().has("event"))
	_start({"phase.route.firms.from_floor": 2})
	assert_false(_kinds().has("event"), "na 1. pietrze nie ma firm")
	_start()
	for o: Dictionary in DB.side_deals["offers"]:
		Run.side_deals.voided.append(str(o["id"]))
	assert_true(Flow.until(PhaseSystem.HORDE_READY))
	assert_eq(_of("side_deal_offered").size(), 0, "bez drukow przystanek pominiety")


func test_bots_never_stuck() -> void:
	_go()
	var bot := BotBase.new()
	bot.phase_step()
	assert_eq(_of("side_deal_declined").size(), 1, "domyslnie odmowa")
	assert_eq(Run.phase.phase, PhaseSystem.HORDE)
	_start()
	_go()
	_put(["advance"])
	bot.side_deal_chance = 1.0
	bot.phase_step()
	assert_true(Run.side_deals.is_signed("advance"))
	assert_eq(Run.phase.phase, PhaseSystem.HORDE)


func test_data_valid() -> void:
	assert_eq(DB._validate_side_deals(), [] as Array[String])
	assert_eq(Route.validate(), [] as Array[String])
	assert_false(Route.event_before(PhaseSystem.plan_of(1), 0, 1), "nie przed pierwszym wpisem")
	for o: Dictionary in DB.side_deals["offers"]:
		var j: Dictionary = Run.side_deals.offer_json(str(o["id"]))
		for part: String in ["gain", "price"]:
			var t: String = tr(j[part + "_key"]).format(j[part + "_args"])
			assert_false(t.contains("{") or t.contains("?") or t.contains("-"), "%s: %s" % [o["id"], t])
