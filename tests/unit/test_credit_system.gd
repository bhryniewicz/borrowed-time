extends GutTest
# Reguly kar umownych (CreditSystem; spotkanie Dzialu umow: test_encounters): czy gracza stac, wybor krysztalu,
# pobranie kary z doliczeniem czasu, walidacja danych.

const Calm := preload("res://tests/fixtures/calm.gd")
const Flow := preload("res://tests/fixtures/flow.gd")
const SOURCE: StringName = &"contracts"


func before_each() -> void:
	Calm.apply()
	DB.balance.override("years.shackles_offered", true)
	EventBus.disable_log()
	GameAPI.end_life(&"test")
	Flow.reset_between()
	GameAPI.max_ticks = 0
	GameAPI.sim_mode = true
	Meta.reset()
	GameAPI.start_life({"seed": 2212})


func after_each() -> void:
	GameAPI.end_life(&"test")
	DB.reset_overrides()
	Meta.reset()


func _term(id: String) -> Dictionary:
	return CreditSystem.terms().filter(func(t: Dictionary) -> bool: return t["id"] == id)[0]


func test_blood_takes_the_amount_and_adds_time() -> void:
	var need := int(_term("blood")["amount"])
	Run.blood = need - 1
	assert_eq(CreditSystem.term_why(_term("blood")), &"no_currency")
	Run.blood = need
	assert_eq(CreditSystem.term_why(_term("blood")), &"")
	var sand := Run.sand_ticks
	var out := CreditSystem.settle(_term("blood"), SOURCE)
	assert_eq([Run.blood, Run.sand_ticks - sand], [0, DB.balance.s_to_ticks(CreditSystem.sand_s())])
	assert_eq([out["term"], out["amount"], out["crystal"], out["shackles"]], ["blood", need, "", []])


func test_crystal_is_the_cheapest_owned() -> void:
	Run.crystals = {}
	Run.crystals_machines_only = {&"quartz": 1}
	assert_eq(CreditSystem.term_why(_term("crystal")), &"no_crystal", "zapas tylko do Maszyn sie nie liczy")
	Run.crystals = {&"onyx": 1, &"amethyst": 1}
	assert_eq(CreditSystem.settle(_term("crystal"), SOURCE)["crystal"], "amethyst")
	assert_eq(Run.crystals, {&"onyx": 1})


func test_shackle_worn_now() -> void:
	var out := CreditSystem.settle(_term("shackle"), SOURCE)
	assert_eq(Run.years_sys.shackles.size(), 1)
	assert_eq(out["shackles"], [String(Run.years_sys.shackles[0])])
	assert_eq(Run.years_sys.unrest_stage, 0, "etapy Niepokoju bez zmian")
	DB.balance.override("years.shackles_offered", false)
	assert_eq(CreditSystem.term_why(_term("shackle")), &"no_shackle", "pusta pula")


func test_data_is_valid() -> void:
	assert_true(DB.counter_item(&"credit_hour").is_empty())
	assert_eq(DB.validate().filter(func(m: String) -> bool:
		return m.contains("credit") or m.contains("contracts")), [])
	DB.balance.override("credit.sand_s", 0)
	assert_eq(DB.validate().filter(func(m: String) -> bool: return m.contains("credit.sand_s")).size(), 1)
