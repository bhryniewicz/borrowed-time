extends GutTest
# Reguly kar umownych (CreditSystem; spotkanie Dzialu umow: test_encounters): czy gracza stac, wybor krysztalu,
# pobranie kary z doliczeniem czasu, walidacja danych.

const Calm := preload("res://tests/fixtures/calm.gd")
const Flow := preload("res://tests/fixtures/flow.gd")
const SOURCE: StringName = &"contracts"


func before_each() -> void:
	Calm.apply()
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
	assert_eq([out["term"], out["amount"], out["crystal"]], ["blood", need, ""])


func test_crystal_is_the_cheapest_owned() -> void:
	Run.crystals = {}
	Run.crystals_machines_only = {&"quartz": 1}
	assert_eq(CreditSystem.term_why(_term("crystal")), &"no_crystal", "zapas tylko do Maszyn sie nie liczy")
	var n := int(_term("crystal")["amount"])
	Run.crystals = {&"onyx": n, &"amethyst": n - 1}
	assert_eq(CreditSystem.crystal_for(_term("crystal")), &"onyx", "tanszego jest za malo")
	Run.crystals = {&"quartz": n - 1}
	assert_eq(CreditSystem.term_why(_term("crystal")), &"no_currency", "ma, ale za malo")
	Run.crystals = {&"onyx": n, &"amethyst": n}
	assert_eq(CreditSystem.settle(_term("crystal"), SOURCE)["crystal"], "amethyst")
	assert_eq(Run.crystals, {&"onyx": n})


func test_decree_only_when_one_can_be_issued() -> void:
	Run.blood = 100
	assert_eq(CreditSystem.term_why(_term("decree")), &"")
	Run.years_sys.visit.phase = ControllerVisit.QUEUED
	assert_eq(CreditSystem.term_why(_term("decree")), &"controller_visit", "jedna Kontrola naraz")
	Run.years_sys.visit.phase = ControllerVisit.IDLE
	(DB.defs[&"decrees"] as Dictionary).clear()
	assert_eq(CreditSystem.term_why(_term("decree")), &"no_decree")


func test_data_is_valid() -> void:
	assert_eq(DB.validate().filter(func(m: String) -> bool:
		return m.contains("credit") or m.contains("contracts")), [])
	DB.balance.override("credit.sand_s", 0)
	assert_eq(DB.validate().filter(func(m: String) -> bool: return m.contains("credit.sand_s")).size(), 1)
