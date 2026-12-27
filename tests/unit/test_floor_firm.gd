extends GutTest
# Z ktora firma gracz trzyma (FloorFirm): stan w snapshot, pieczec w ofercie zejscia, drzwi konkurencji. Trasa, ceny,
# zaplata i Maszyny nie zaleza od umow.

const Flow := preload("res://tests/fixtures/phase_flow.gd")
const Recorder := preload("res://tests/fixtures/event_recorder.gd")
const Firm := preload("res://scripts/systems/floor_firm.gd")
const NAMES := ["descend_offered"]
const DEALS := {"nimbus": ["merit_bonus", "staff_rate"], "sulphur": ["overpressure", "head_contract"]}
const ROLLS := 10000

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


## Plan bez skladu fali, ktory WavePaths dopisuje dopiero na pietrze.
static func _bare(plan: Array) -> String:
	return JSON.stringify(plan.map(func(e: Dictionary) -> Dictionary:
		var out := e.duplicate()
		for key: String in ["paths", "spawns", "boss_path"]:
			out.erase(key)
		return out))


func _down() -> void:
	assert_true(Flow.act(PhaseSystem.ACTION_DESCEND))


func test_no_contracts_no_firm() -> void:
	assert_eq(_offer(1), "")
	assert_eq(_ally(), {})
	_down()
	assert_eq(Run.phase.to_json()["floor_firm"], {})


func test_last_contract_decides_and_voided_stops_counting() -> void:
	assert_eq(_offer(3, ["overpressure", "staff_rate"]), "nimbus")
	assert_eq(_ally(), {"firm": "nimbus", "because": "staff_rate", "signatures": 1})
	assert_eq(rec.call(&"of", "descend_offered").back()["firm"], "nimbus")
	Run.side_deals.signed.pop_back()
	assert_eq(_ally(), {"firm": "sulphur", "because": "overpressure", "signatures": 1})
	Run.side_deals.signed.clear()
	assert_eq(_ally(), {})


func test_contracts_change_nothing_but_doors() -> void:
	_offer(5)
	var plans := JSON.stringify(Run.phase.floor_plans)
	var second: Array = Run.phase.floor_plans[1]
	for firm: String in DEALS:
		assert_eq(_offer(5, DEALS[firm]), firm)
		Run.machines.instances[0].hp = 1.0
		_down()
		assert_eq(Run.phase.floor_firm["firm"], firm)
		assert_eq(JSON.stringify(Run.phase.floor_plans), plans, "ta sama trasa")
		assert_eq(_bare(Run.phase.plan), _bare(second))
		assert_eq(Run.effects.stat(&"price_mult_all"), 1.0)
		assert_eq(Run.machines.instances[0].hp, 1.0, "bez darmowej naprawy")


func test_rival_door_closed_as_in_data() -> void:
	for n in [1, 2]:
		_offer(5, DEALS["sulphur"].slice(0, n))
		_down()
		var shut := 0
		for _i in ROLLS:
			Run.side_deals.open(2)
			var doors: Array = Run.side_deals.doors
			assert(doors[1]["open"])
			if not doors[0]["open"]:
				shut += 1
				assert(doors[0]["why"] == "door_rival")
		assert_almost_eq(shut / float(ROLLS), Firm.rival_closed_chance(n), 0.015)
	assert_gt(Firm.rival_closed_chance(2), Firm.rival_closed_chance(1))
	assert_eq(Firm.rival_closed_chance(9), Firm.rival_closed_chance(2))


func test_switch_off_keeps_only_the_state() -> void:
	assert_eq(_offer(3, ["overpressure"], {"phase.route.firms.enabled": false}), "")
	assert_eq(_ally()["firm"], "sulphur")
	_down()
	assert_eq(Run.phase.floor_firm, {})


func test_save_during_offer() -> void:
	_offer(6, DEALS["nimbus"])
	var before := JSON.stringify(Run.snapshot())
	var copy: Dictionary = JSON.parse_string(JSON.stringify(Save.run_to_dict()))
	assert_true(bool(GameAPI.resume_from_save(copy)["ok"]))
	assert_eq(JSON.stringify(Run.snapshot()), before)
	_down()
	assert_eq(Run.phase.floor_firm["firm"], "nimbus")


func test_validate() -> void:
	assert_eq(DB._validate_side_deals(), [] as Array[String])
	for bad: Array in [[], [1.5]]:
		DB.balance.override("phase.route.firms.rival_closed_chance", bad)
		assert_eq(DB._validate_side_deals().size(), 1)
