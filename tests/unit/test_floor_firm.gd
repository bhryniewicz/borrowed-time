extends GutTest
# Obca firma na pietrze (FloorFirm): na 1. pietrze zadnej, od 2. dokladnie jedna, waga dobra–zla przechylana umowami;
# z kim gracz trzyma (pieczec w ofercie zejscia). Trasa, ceny, zaplata i Maszyny nie zaleza od umow.

const Flow := preload("res://tests/fixtures/phase_flow.gd")
const Recorder := preload("res://tests/fixtures/event_recorder.gd")
const Firm := preload("res://scripts/systems/floor_firm.gd")
const NAMES := ["descend_offered", "event_doors_offered"]
const DEALS := {"nimbus": ["merit_bonus", "staff_rate"], "sulphur": ["overpressure", "head_contract"]}
const ROLLS := 10000
const TWO_FIRMS := {"side_deals.one_firm_per_run": false}

var rec: RefCounted


func before_each() -> void:
	rec = Recorder.new(NAMES)


func after_each() -> void:
	rec.call(&"stop")
	Flow.stop()


## Zycie na prawdziwych danych z umowami `ids`; stoi przy „Co dalej?” na pietrze 1. Zwraca offer.firm.
func _offer(life_seed: int, ids: Array = [], overrides: Dictionary = {}) -> String:
	GameAPI.max_ticks = 0
	Meta.reset()
	GameAPI.start_life({"seed": life_seed, "overrides": overrides})
	_sign(ids)
	Run.phase.wave_idx = 0
	Run.phase._open_offer()
	return str(GameAPI.snapshot()["run"]["phase"]["offer"]["firm"])


func _sign(ids: Array) -> void:
	for id: String in ids:
		var firm := str(Run.side_deals.offer_def(id)["firm"])
		Run.side_deals.signed.append({"id": id, "firm": firm, "risk_pct": 50.0, "annullable": true, "depth": 1})


func _ally() -> Dictionary:
	return GameAPI.snapshot()["run"]["side_deals"]["ally"]


func _num(key: String) -> float:
	return float(DB.balance.get_value("phase.route.firms." + key))


## Plan bez skladu fali, ktory WavePaths dopisuje dopiero na pietrze.
static func _bare(plan: Array) -> String:
	return JSON.stringify(plan.map(func(e: Dictionary) -> Dictionary:
		var out := e.duplicate()
		for key: String in ["paths", "spawns", "boss_path"]:
			out.erase(key)
		return out))


func _down() -> void:
	assert_true(Flow.act(PhaseSystem.ACTION_DESCEND))


func test_no_firm_on_first_floor_then_exactly_one() -> void:
	var seen := {}
	for life_seed in 12:
		GameAPI.max_ticks = 0
		Meta.reset()
		GameAPI.start_life({"seed": life_seed})
		for d in range(1, Run.phase.depths_total + 1):
			if d > 1:
				Run.phase._enter_floor(d)
			var p: Dictionary = Run.phase.to_json()
			var stops: Array = p["route"].filter(func(n: Dictionary) -> bool: return n["kind"] == "event")
			assert_eq(stops.size(), int(d > 1), "seed %d pietro %d" % [life_seed, d])
			if d == 1:
				assert_eq(p["floor_firm"], {})
				continue
			var firm := str(p["floor_firm"]["firm"])
			assert_eq([stops[0]["firm"], stops[0]["door"]], [firm, ""])
			seen[firm] = true
			assert_true(Run.side_deals.open(d, firm))
			assert_eq(Run.side_deals.to_json()["doors"].map(func(x: Dictionary) -> String: return x["firm"]), [firm])
	assert_eq(seen.size(), 2)


func test_second_floor_is_even() -> void:
	_offer(1)
	assert_eq(Run.phase.to_json()["ahead"]["firms"], {"nimbus": 0.5, "sulphur": 0.5})
	_down()
	assert_eq(Run.phase.to_json()["floor_firm"]["chance"], 0.5)


func _bound() -> String:
	return GameAPI.snapshot()["run"]["side_deals"]["bound"]


## Pierwszy podpis wiaze do konca przebiegu: nizej stoi tylko ta firma, takze po uniewaznieniu umowy.
func test_first_signature_binds_the_run() -> void:
	for firm: String in DEALS:
		var id: String = {"nimbus": "staff_rate", "sulphur": "head_contract"}[firm]
		for life_seed in 4:
			_offer(life_seed)
			assert_eq(_bound(), "")
			Run.phase._enter_floor(2)
			assert_true(Run.side_deals.open(2, firm))
			Run.side_deals.accept(id)
			assert_eq(_bound(), firm)
			assert_eq(Run.phase.to_json()["ahead"]["firms"][firm], 1.0)
			for d in range(3, Run.phase.depths_total + 1):
				if d == 4:
					assert_eq(Run.side_deals.on_controller(), id)
					assert_eq([_ally(), _bound()], [{}, firm])
				Run.phase._enter_floor(d)
				assert_eq(Run.phase.floor_firm, {"firm": firm, "chance": 1.0})


## Bez podpisu (odmowa, ominiecie) kolejne pietro losuje dalej 50/50.
func test_refusal_does_not_bind() -> void:
	_offer(4)
	Run.phase._enter_floor(2)
	assert_true(Run.side_deals.open(2, "sulphur"))
	Run.side_deals.decline()
	assert_eq(_bound(), "")
	assert_eq(Firm.chances_on(3), {"nimbus": 0.5, "sulphur": 0.5})


## Firma przebiegu bez drukow: nie ma przystanku ani wezla na trasie, druga nie zajmuje jej miejsca.
func test_bound_firm_out_of_papers_leaves_no_stop() -> void:
	_offer(2, ["merit_bonus", "quartz", "staff_rate", "procedure"])
	assert_eq(Firm.chances(), {})
	Run.phase._enter_floor(2)
	assert_eq(Run.phase.floor_firm, {})
	assert_false(Run.phase.route_nodes().any(func(n: Dictionary) -> bool: return n["kind"] == "event"))


## Zapis trzyma firme przebiegu (takze po samym uniewaznieniu); w starym zapisie druga firma znika z pietra.
func test_save_keeps_bound_firm() -> void:
	_offer(6, ["overpressure"])
	assert_eq(Run.side_deals.on_controller(), "overpressure")
	Run.phase._enter_floor(3)
	Run.phase.floor_firm = {"firm": "nimbus", "chance": 0.4}
	assert_eq(Save.apply_run_dict(JSON.parse_string(JSON.stringify(Save.run_to_dict()))), "")
	assert_eq(_bound(), "sulphur")
	assert_eq(Run.phase.floor_firm, {"firm": "sulphur", "chance": 1.0})


## Bez przelacznika: losowanie zgadza sie z szansa pokazana w snapshocie; umowa przechyla o krok, uniewazniona tez.
func test_contracts_tilt_the_draw() -> void:
	var cases := [[[], [], 0], [["overpressure"], [], -1], [["overpressure", "onyx"], ["advance"], -3],
		[["staff_rate", "quartz"], [], 2], [["staff_rate", "onyx"], [], 0]]
	for c: Array in cases:
		_offer(2, c[0], TWO_FIRMS)
		assert_eq(_bound(), "")
		Run.side_deals.voided.assign(c[1])
		var p := _num("good_chance") + _num("step") * int(c[2])
		assert_almost_eq(float(Run.phase.to_json()["ahead"]["firms"]["nimbus"]), p, 0.0001)
		var good := 0
		for _i in ROLLS:
			good += int(Firm.roll(2)["firm"] == "nimbus")
		assert_almost_eq(good / float(ROLLS), p, 0.015)


func test_tilt_has_a_floor() -> void:
	_offer(2, DEALS["sulphur"], {"phase.route.firms.step": 0.4}.merged(TWO_FIRMS))
	assert_almost_eq(float(Firm.chances()["nimbus"]), _num("min_chance"), 0.0001)


## Firma, ktorej zostaly tylko druki z warunkiem, nie wchodzi w gre; bez drukow obu firm nie ma przystanku.
func test_firm_without_papers_never_comes() -> void:
	_offer(2, ["merit_bonus", "quartz", "staff_rate", "procedure"], TWO_FIRMS)
	assert_eq(Firm.chances(), {"nimbus": 0.0, "sulphur": 1.0})
	for o: Dictionary in DB.side_deals["offers"]:
		Run.side_deals.voided.append(str(o["id"]))
	assert_eq(Firm.roll(2), {})


func test_last_contract_decides_and_voided_stops_counting() -> void:
	assert_eq(_offer(1), "")
	assert_eq(_offer(3, ["overpressure", "staff_rate"]), "nimbus")
	assert_eq(_ally(), {"firm": "nimbus", "because": "staff_rate", "signatures": 1})
	assert_eq(rec.call(&"of", "descend_offered").back()["firm"], "nimbus")
	Run.side_deals.signed.pop_back()
	assert_eq(_ally(), {"firm": "sulphur", "because": "overpressure", "signatures": 1})
	Run.side_deals.signed.clear()
	assert_eq(_ally(), {})


func test_contracts_change_nothing_else() -> void:
	_offer(5)
	var plans := JSON.stringify(Run.phase.floor_plans)
	var second: Array = Run.phase.floor_plans[1]
	for firm: String in DEALS:
		assert_eq(_offer(5, DEALS[firm]), firm)
		Run.machines.instances[0].hp = 1.0
		_down()
		assert_eq(JSON.stringify(Run.phase.floor_plans), plans, "ta sama trasa")
		assert_eq(_bare(Run.phase.plan), _bare(second))
		assert_eq(Run.effects.stat(&"price_mult_all"), 1.0)
		assert_eq(Run.machines.instances[0].hp, 1.0, "bez darmowej naprawy")


## Odroczony koszt czasu z druku przepada przy zejsciu; staly haczyk (co 90 s) i zyski zostaja.
func test_delayed_time_cost_stays_on_its_floor() -> void:
	_offer(5)
	for id: String in ["advance", "overpressure"]:
		Run.side_deals.accept(id)
	assert_eq(Run.effects.timers.size(), 1)
	_down()
	assert_eq(Run.effects.timers.size(), 0)
	assert_eq(Run.effects.periodics.size(), 1)
	assert_eq(Run.effects.stat(&"trap_damage_mult"), 1.25)
	assert_eq(Run.sand_ticks, Run.phase.floor_time_ticks)


func test_save_during_offer() -> void:
	_offer(6, DEALS["nimbus"])
	var before := JSON.stringify(Run.snapshot())
	var copy: Dictionary = JSON.parse_string(JSON.stringify(Save.run_to_dict()))
	assert_true(bool(GameAPI.resume_from_save(copy)["ok"]))
	assert_eq(JSON.stringify(Run.snapshot()), before)
	_down()
	before = JSON.stringify(Run.phase.floor_firm)
	assert_eq(Save.apply_run_dict(JSON.parse_string(JSON.stringify(Save.run_to_dict()))), "")
	assert_eq(JSON.stringify(Run.phase.floor_firm), before)


func test_validate() -> void:
	assert_eq(DB._validate_side_deals(), [] as Array[String])
	for bad: Array in [["evil", "nimbus"], ["min_chance", 0.6], ["good_chance", 1.5], ["from_floor", 0]]:
		DB.balance.override("phase.route.firms." + str(bad[0]), bad[1])
		assert_eq(DB._validate_side_deals().size(), 1, str(bad[0]))
		DB.reset_overrides()
	DB.balance.override("side_deals.one_firm_per_run", 1)
	assert_eq(DB._validate_side_deals().size(), 1)
	DB.reset_overrides()
