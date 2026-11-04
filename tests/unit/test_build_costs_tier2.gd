extends GutTest
# Koszty budowy tier II/III (M5 §12, D14, D15): waluta rodziny + ~20% drugiej + Zlom, Proba po polowie, tier I tylko
# piasek, kazda sztuka platna, MISSING SCRAP (why no_scrap), definicje 12 Maszyn spojne z danymi.


func before_each() -> void:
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


func test_twelve_machines_four_per_family() -> void:
	var count := {}
	for d: MachineDef in DB.all(&"machines"):
		count[d.family] = int(count.get(d.family, 0)) + 1
		assert_not_null(SchematicSystem.def_of(d.id), "schemat dla %s" % d.id)
	assert_eq(count, {&"verdict": 4, &"penance": 4, &"trial": 4})


func test_tier2_needs_family_currency_and_20pct() -> void:
	var def := DB.machine(&"iron_maiden") as MachineDef
	var c := Run.machines.build_cost(def)
	assert_eq(int(c["blood"]), def.cost_blood)
	assert_eq(int(c["souls"]), def.cost_souls)
	assert_almost_eq(float(def.cost_souls) / float(def.cost_blood), 0.2, 0.001, "~20% drugiej waluty")
	assert_eq(int(c["scrap"]), def.cost_scrap)
	var n := DB.machine(&"needle_chair") as MachineDef
	assert_gt(n.cost_souls, n.cost_blood, "Pokuta placi Duszami")


func test_trial_half_half() -> void:
	for id: StringName in [&"clock_collar", &"blood_jar", &"coil_of_fate"]:
		var d := DB.machine(id) as MachineDef
		assert_eq(d.cost_blood, d.cost_souls, "Proba po polowie: %s" % id)


func test_series_needs_more_scrap() -> void:
	var a := DB.machine(&"iron_maiden") as MachineDef
	var b := DB.machine(&"acid_vat") as MachineDef
	var c := DB.machine(&"great_wheel") as MachineDef
	assert_lt(a.cost_scrap, b.cost_scrap)
	assert_lt(b.cost_scrap, c.cost_scrap)


func test_tier1_costs_only_sand() -> void:
	for d: MachineDef in DB.all(&"machines"):
		if d.tier == 1:
			assert_eq(Run.machines.build_cost(d).keys(), ["sand_s"], "tier I tylko piasek (D14): %s" % d.id)
			assert_eq(d.crystal_slots, 0)


func test_schematic_unlocks_only_no_free_unit() -> void:
	assert_true(_build_action("iron_maiden").is_empty(), "bez schematu – brak akcji budowy")
	Run.schematics.grant(&"iron_maiden", &"debug")
	var a := _build_action("iron_maiden")
	assert_false(a["enabled"])
	assert_eq(a["why_disabled"], &"no_scrap", "MISSING 3 SCRAP")
	assert_eq(int(a["preview"]["built"]), 0)
	Run.scrap = 3
	assert_eq(_build_action("iron_maiden")["why_disabled"], &"no_blood")
	Run.blood = 75
	Run.souls = 15
	var r := GameAPI.decide({"id": "build_machine", "params": {"machine": "iron_maiden"}})
	assert_true(r["ok"])
	assert_eq([Run.scrap, Run.blood, Run.souls], [0, 0, 0], "pierwsza sztuka tez platna (D15)")
	assert_eq(int(_build_action("iron_maiden")["preview"]["built"]), 1)


func test_character_build_cost_mult_applies_to_currencies() -> void:
	Run.effects.add_mod(&"build_cost_mult_verdict", &"mult", 0.85, &"character:test")
	var c := Run.machines.build_cost(DB.machine(&"iron_maiden"))
	assert_eq(int(c["blood"]), ResolveSystem.round_currency(75 * 0.85))


func test_four_slot_needs_square() -> void:
	Run.slots_total = 4
	Run.schematics.grant(&"great_wheel", &"debug")
	var a := _build_action("great_wheel")
	assert_eq(a["why_disabled"], &"no_slots", "1 + 4 > 4 Gniazda")
