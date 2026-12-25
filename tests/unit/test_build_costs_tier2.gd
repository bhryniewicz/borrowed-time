extends GutTest
# Koszty budowy tier II/III: waluty z definicji, tier I tylko piasek, kazda sztuka platna, Zlom tymczasowo 0.

# piasek, kazda sztuka platna, Zlom tymczasowo 0 (22.12.2026), definicje 12 Maszyn spojne z danymi.

const Calm := preload("res://tests/fixtures/calm.gd")


func before_each() -> void:
	Calm.apply()
	EventBus.disable_log()
	GameAPI.max_ticks = 0
	Meta.reset()
	GameAPI.start_life({"seed": 81})
	Hourglass.add_sand(DB.balance.s_to_ticks(600.0), &"test")
	Run.slots_total = 15


func after_each() -> void:
	GameAPI.end_life(&"test")
	DB.reset_overrides()


func _build_action(id: String) -> Dictionary:
	for a in GameAPI.available_actions():
		if a["id"] == &"build_machine" and a["params"]["machine"] == id:
			return a
	return {}


## 22.12.2026: Zlom nie ma zrodla (Zlomowisko usuniete) – zadna Maszyna go nie wymaga, az dojdzie nowa mechanika.
func test_no_machine_costs_scrap() -> void:
	for d: MachineDef in DB.all(&"machines"):
		assert_eq(d.cost_scrap, 0, String(d.id))


func test_tier1_costs_only_sand() -> void:
	for d: MachineDef in DB.all(&"machines"):
		if d.tier == 1:
			assert_eq(Run.machines.build_cost(d).keys(), ["sand_s"], "tier I tylko piasek (D14): %s" % d.id)


func test_schematic_unlocks_only_no_free_unit() -> void:
	assert_true(_build_action("exorcism_bell").is_empty(), "bez schematu – brak akcji budowy")
	Run.schematics.grant(&"exorcism_bell", &"debug")
	var a := _build_action("exorcism_bell")
	assert_false(a["enabled"])
	assert_eq(a["why_disabled"], &"no_blood")
	assert_eq(int(a["preview"]["built"]), 0)
	var def := DB.machine(&"exorcism_bell") as MachineDef
	Run.blood = def.cost_blood
	Run.souls = def.cost_souls
	var r := GameAPI.decide({"id": "build_machine", "params": {"machine": "exorcism_bell"}})
	assert_true(r["ok"])
	assert_eq([Run.blood, Run.souls], [0, 0], "pierwsza sztuka tez platna (D15)")
	assert_eq(int(_build_action("exorcism_bell")["preview"]["built"]), 1)


func test_price_mult_applies_to_currencies() -> void:
	var def := DB.machine(&"exorcism_bell") as MachineDef
	Run.effects.add_mod(&"price_mult_all", &"mult", 0.85, &"character:test")
	assert_eq(int(Run.machines.build_cost(def)["blood"]), ResolveSystem.round_currency(def.cost_blood * 0.85))
