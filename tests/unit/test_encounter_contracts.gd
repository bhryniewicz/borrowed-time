extends GutTest
# Dzial umow (encounters/contracts.gd, autor 30.12.2026): spotkanie tylko pod „?” – dodatkowy czas za jedna z kar albo
# odmowa bez skutkow, bez hazardu. Reguly samych kar: test_credit_system.

const Flow := preload("res://tests/fixtures/phase_flow.gd")
const Recorder := preload("res://tests/fixtures/event_recorder.gd")
const Encounter := preload("res://scripts/systems/encounter_system.gd")
const MYSTERY := "phase.route.choice.mystery.weights"
const LEAVE: StringName = &"leave_encounter"
const NAMES := ["encounter_closed", "contract_signed", "sand_added", "coin_tossed"]
const SHACKLES := {"years.shackles_offered": true}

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


func _met() -> Dictionary:
	return GameAPI.snapshot()["run"]["phase"]["encounter"]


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


func _contracts(wallet: Dictionary, over: Dictionary = {}, life_seed: int = Flow.SEED) -> void:
	_start(["mystery"], over.merged({MYSTERY: {"contracts": 1, "standard": 0.000001}}), wallet, life_seed)
	assert_eq([_met()["kind"], _met()["source"], _met()["done"]], ["contracts", "mystery", false])


func _signable() -> Array:
	return _action_of(&"contracts_sign").map(func(a: Dictionary) -> bool: return a["enabled"])


func test_contracts_content_shows_every_penalty() -> void:
	_contracts({"blood": 250, "crystals": {"onyx": 1, "quartz": 1}}, SHACKLES)
	var d: Dictionary = _met()["data"]
	assert_eq(d["seconds"], CreditSystem.sand_s())
	assert_eq(d["terms"].map(func(t: Dictionary) -> String: return t["kind"]), ["blood", "crystal", "shackle"])
	assert_eq(d["terms"].map(func(t: Dictionary) -> bool: return t["affordable"]), [true, true, true])
	assert_eq(d["terms"][1]["crystal"], "quartz", "przepadnie najtanszy")
	for key: String in [d["name_key"], d["desc_key"]] + d["terms"].map(func(t: Dictionary) -> String:
			return t["label_key"]):
		assert_ne(tr(key), key)
	assert_eq(_action_of(&"contracts_sign").map(func(a: Dictionary) -> Dictionary: return a["cost"]),
		[{"blood": 250}, {"crystal": 1}, {"shackle": 1}])
	assert_ne(tr("ACTION_CONTRACTS_SIGN"), "ACTION_CONTRACTS_SIGN")


## Kazda kara: pobrana tylko ona, czas z danych, jeden podpis, zadnego rzutu.
func test_contracts_sign_each_penalty() -> void:
	var gain := DB.balance.s_to_ticks(CreditSystem.sand_s())
	for i in 3:
		_contracts({"blood": 300, "crystals": {"quartz": 2}}, SHACKLES)
		var sand := Run.sand_ticks
		assert_true(_decide(&"contracts_sign", {"index": i}))
		assert_eq(Run.sand_ticks - sand, gain)
		assert_eq([Run.blood, Run.crystal_count(&"quartz"), Run.years_sys.shackles.size()],
			[50 if i == 0 else 300, 1 if i == 1 else 2, 1 if i == 2 else 0])
		var told: Dictionary = _of("contract_signed").back()
		assert_eq([told["index"], told["kind"], told["sand_s"]],
			[i, ["blood", "crystal", "shackle"][i], CreditSystem.sand_s()])
		assert_eq(_met()["result"]["shackles"], Run.years_sys.shackles.map(func(id: StringName) -> String:
			return String(id)))
		assert_eq(_of("sand_added").back()["source"], "contracts")
		assert_eq(_action_of(&"contracts_sign"), [], "jeden podpis")
		assert_true(_decide(LEAVE))
		assert_true(_of("encounter_closed").back()["used"])
		Flow.stop()
	assert_eq(_of("coin_tossed"), [], "bez hazardu")


func test_contracts_refusal_costs_nothing() -> void:
	_contracts({"blood": 300, "crystals": {"quartz": 1}}, SHACKLES)
	var before := [_wallet(), Run.sand_ticks, Run.years_sys.shackles.size()]
	assert_true(_decide(LEAVE))
	assert_eq([_wallet(), Run.sand_ticks, Run.years_sys.shackles.size()], before)
	assert_eq([_of("contract_signed").size(), _of("encounter_closed").back()["used"]], [0, false])
	assert_eq(Run.phase.phase, PhaseSystem.BREAK)


func test_contracts_blocked_penalties_have_reasons() -> void:
	_contracts({"blood": 249, "crystals": {"quartz": 1}})
	assert_eq(_signable(), [false, true, false])
	assert_eq(_action_of(&"contracts_sign").map(func(a: Dictionary) -> StringName: return a["why_disabled"]),
		[&"no_currency", &"", &"no_shackle"])
	assert_eq(_met()["data"]["terms"].map(func(t: Dictionary) -> String: return t["why"]["key"]),
		["WHY_NO_CURRENCY", "", "WHY_NO_SHACKLE"])
	assert_false(_decide(&"contracts_sign", {"index": 0}))
	assert_false(_met()["done"], "nieudana proba niczego nie zamyka")


## Gracz bez zadnej kary do wyboru nie trafia do Dzialu umow.
func test_contracts_stay_away_when_nothing_can_be_paid() -> void:
	_start(["mystery"], {MYSTERY: {"contracts": 1, "standard": 0.000001}})
	assert_eq(Run.phase.phase, PhaseSystem.BREAK, "zwykla sala")
	assert_false(Encounter.can_open("contracts", []))
	assert_eq(Encounter.Contracts.draw(), {})
	Run.blood = 250
	assert_true(Encounter.can_open("contracts", []))
	DB.balance.override("phase.time_sources", ["reels"])
	assert_false(Encounter.can_open("contracts", []), "umowa bez czasu nie ma sensu")


func test_contracts_weight_from_data() -> void:
	_start([], {}, {"blood": 300})
	var pool := PhaseSystem.RoomChoice.mystery_pool(Run.phase)
	assert_eq(pool["contracts"], float(DB.balance.get_value(MYSTERY + ".contracts")))


func test_contracts_save_in_the_middle_and_bots() -> void:
	for used: bool in [false, true]:
		_contracts({"blood": 300})
		if used:
			assert_true(_decide(&"contracts_sign", {"index": 0}))
		var before := JSON.stringify(Run.snapshot())
		var copy: Dictionary = JSON.parse_string(JSON.stringify(Save.run_to_dict()))
		assert_true(bool(GameAPI.resume_from_save(copy)["ok"]))
		assert_true(JSON.stringify(Run.snapshot()) == before, "po wczytaniu")
		Flow.stop()
	for chance: float in [0.0, 1.0]:
		_contracts({"blood": 300})
		var bot := BotBase.new(3)
		bot.contract_chance = chance
		bot.encounter_step()
		assert_ne(Run.phase.phase, PhaseSystem.ENCOUNTER)
		assert_eq(Run.blood, 50 if chance > 0.0 else 300)
		Flow.stop()
