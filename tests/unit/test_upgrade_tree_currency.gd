extends GutTest
# D255 (decyzja autora 15.11.2026): drzewko Maszyny za waluty – DRIVE + FLOOR Krew, SPRING + HOOK Dusze, piasek tylko
# doplata NOTABLE/KEYSTONE; powody need_blood / need_souls / need_sand; tryb formula (piasek) i node (pola .tres)
# jako dzwignie; pola .tres = wzor (generator); snapshot i zdarzenie z cenami.

const LegacyBalance := preload("res://tests/fixtures/legacy_balance.gd")
const Recorder := preload("res://tests/fixtures/event_recorder.gd")

var rec: RefCounted = null


func before_each() -> void:
	LegacyBalance.apply()
	EventBus.disable_log()
	GameAPI.max_ticks = 0
	Meta.reset()
	GameAPI.start_life({"seed": 255})
	rec = Recorder.new(["upgrade_installed", "sand_removed", "currency_changed"])


func after_each() -> void:
	rec.call(&"stop")
	GameAPI.end_life(&"test")
	Hourglass.reset()
	DB.reset_overrides()


func _b(path: String) -> Variant:
	return DB.balance.get_value(path, null)


func _action(node: String) -> Dictionary:
	for a in GameAPI.available_actions():
		if a["id"] == &"buy_upgrade" and str(a["params"]["node"]) == node:
			return a
	return {}


func _buy(node: String) -> Dictionary:
	return GameAPI.decide({"id": "buy_upgrade", "params": {"node": node}})


func test_mode_currency_in_data() -> void:
	assert_eq(UpgradeTreeSystem.price_mode(), "currency", "D255 · ROBOCZE")
	assert_eq(_b("upgrade_tree.currency_by_branch"),
		{"drive": "blood", "floor": "blood", "spring": "souls", "hook": "souls"})


func test_ring_curves_per_currency() -> void:
	for pair: Array in [["cost_blood_7", "cost_blood_base"], ["cost_souls_7", "cost_souls_base"]]:
		var want: Array = _b("upgrade_tree.%s" % pair[0])
		for k in want.size():
			assert_eq(UpgradeTreeSystem.ring_price(k, String(pair[1])), int(want[k]), "%s k=%d" % [pair[0], k])
	assert_eq((_b("upgrade_tree.cost_blood_7") as Array).map(func(x: Variant) -> int: return int(x)),
		[20, 30, 50, 80, 130, 210, 335], "propozycja §1.3")
	assert_eq((_b("upgrade_tree.cost_souls_7") as Array).map(func(x: Variant) -> int: return int(x)),
		[10, 20, 30, 50, 80, 125, 200])


func test_costs_by_branch_and_kind() -> void:
	assert_eq(UpgradeTreeSystem.cost(&"drive_sp_0"), {"blood": 20, "souls": 0, "sand_s": 0})
	assert_eq(UpgradeTreeSystem.cost(&"floor_sv_0"), {"blood": 20, "souls": 0, "sand_s": 0})
	assert_eq(UpgradeTreeSystem.cost(&"spring_bl_0"), {"blood": 0, "souls": 10, "sand_s": 0})
	assert_eq(UpgradeTreeSystem.cost(&"hook_rg_0"), {"blood": 0, "souls": 10, "sand_s": 0})
	assert_eq(UpgradeTreeSystem.cost(&"drive_sp_6"), {"blood": 335, "souls": 0, "sand_s": 0})
	assert_eq(UpgradeTreeSystem.cost(&"drive_notable"), {"blood": 240, "souls": 0, "sand_s": 15})
	assert_eq(UpgradeTreeSystem.cost(&"spring_notable"), {"blood": 0, "souls": 145, "sand_s": 15})
	assert_eq(UpgradeTreeSystem.cost(&"floor_keystone"), {"blood": 600, "souls": 0, "sand_s": 45})
	assert_eq(UpgradeTreeSystem.cost(&"hook_keystone"), {"blood": 0, "souls": 360, "sand_s": 45})
	assert_eq(UpgradeTreeSystem.cost(&"hub"), {"blood": 0, "souls": 0, "sand_s": 0})
	assert_eq(UpgradeTreeSystem.price_currency(&"drive_sp_0"), &"blood")
	assert_eq(UpgradeTreeSystem.price_currency(&"hook_wv_3"), &"souls")
	assert_eq(UpgradeTreeSystem.action_cost(&"drive_notable"), {"blood": 240, "sand_s": 15})
	assert_eq(UpgradeTreeSystem.action_cost(&"spring_bl_0"), {"souls": 10})


func test_fields_match_formula_and_totals() -> void:
	var tot := {"blood": 0, "souls": 0, "sand_s": 0}
	var per := {"blood": 0, "souls": 0}
	for d in UpgradeTreeSystem.all_defs():
		var c := UpgradeTreeSystem.cost_in_mode(d.id, UpgradeTreeSystem.MODE_CURRENCY)
		assert_eq([d.cost_blood, d.cost_souls, d.cost_sand_s], [c["blood"], c["souls"], c["sand_s"]],
			"%s: pola .tres = wzor (generator)" % d.id)
		for k: String in tot:
			tot[k] = int(tot[k]) + int(c[k])
		if not d.is_hub():
			per[String(UpgradeTreeSystem.branch_currency(d.id))] += 1
	assert_eq(per, {"blood": 35, "souls": 35}, "podzial 35 / 35 (D255)")
	assert_eq(tot["sand_s"], 2 * 15 + 4 * 45, "piasek tylko NOTABLE/KEYSTONE – 210 s")
	assert_gt(int(tot["blood"]), int(tot["souls"]), "Dusze ≈ 0,6 × Krew")
	assert_eq(DB.validate().filter(func(m: String) -> bool:
		return m.begins_with("upgrade_nodes") or m.contains("upgrade_tree")), [])


func test_start_with_zero_currency_blocks() -> void:
	assert_eq(Run.blood, 0)
	assert_eq(Run.souls, 0)
	var a := _action("drive_sp_0")
	assert_false(a["enabled"], "0 Krwi na starcie – naturalna blokada (D255)")
	assert_eq(a["why_disabled"], UpgradeTreeSystem.WHY_NEED_BLOOD)
	assert_eq(a["cost"], {"blood": 20})
	var b := _action("spring_bl_0")
	assert_eq(b["why_disabled"], UpgradeTreeSystem.WHY_NEED_SOULS)
	assert_eq(Run.upgrades.state(&"drive_sp_0"), UpgradeTreeSystem.STATE_POOR)
	assert_eq(_buy("drive_sp_0")["reason"], "not_available")


func test_buy_with_blood_keeps_sand() -> void:
	Run.earn(&"blood", 25, &"debug")
	var sand := Run.sand_ticks
	assert_true(_action("drive_sp_0")["enabled"])
	assert_true(bool(_buy("drive_sp_0")["ok"]))
	assert_eq(Run.blood, 5, "25 − 20 Krwi")
	assert_eq(Run.sand_ticks, sand, "zwykly wezel bez piasku")
	var p: Dictionary = rec.call(&"of", "upgrade_installed").back()
	assert_eq(int(p["cost_blood"]), 20)
	assert_eq(int(p["cost_souls"]), 0)
	assert_eq(int(p["cost_sand_s"]), 0)
	assert_eq(p["currency"], "blood")
	assert_eq(p["price_mode"], "currency")
	assert_eq(int(p["spent_blood"]), 20)
	var spent: Array = rec.call(&"of", "currency_changed").filter(func(c: Dictionary) -> bool:
		return str(c.get("source", "")) == "upgrade")
	assert_eq(spent.size(), 1, "Run.spend ze zrodlem upgrade")
	Run.earn(&"souls", 10, &"debug")
	assert_true(bool(_buy("spring_bl_0")["ok"]))
	assert_eq(Run.souls, 0)
	var snap: Dictionary = GameAPI.snapshot()["run"]["upgrades"]
	assert_eq(int(snap["spent_blood"]), 20)
	assert_eq(int(snap["spent_souls"]), 10)
	assert_eq(snap["price_mode"], "currency")
	var row: Dictionary = (snap["nodes"] as Array).filter(func(n: Dictionary) -> bool: return n["id"] == "drive_sp_1")[0]
	assert_eq(row["cost"], {"blood": 30, "souls": 0, "sand_s": 0})
	assert_eq(row["currency"], "blood")
	var summary := GameAPI.end_life(&"test")
	assert_eq(int(summary["upgrade_blood_spent"]), 20)
	assert_eq(int(summary["upgrade_souls_spent"]), 10)
	assert_almost_eq(float(summary["upgrade_sand_spent_s"]), 0.0, 0.001)
	GameAPI.start_life({"seed": 256})


func test_notable_sand_surcharge() -> void:
	Run.upgrades.installed.append(&"drive_sp_2")  # rura do NOTABLE (test ceny, nie struktury)
	Run.earn(&"blood", 1000, &"debug")
	Hourglass.remove_sand(Run.sand_ticks - DB.balance.s_to_ticks(15.0), &"debug")
	var a := _action("drive_notable")
	assert_false(a["enabled"])
	assert_eq(a["why_disabled"], UpgradeTreeSystem.WHY_NEED_SAND, "piasek = doplata – zakup by zabil")
	assert_eq(a["cost"], {"blood": 240, "sand_s": 15})
	Hourglass.add_sand(DB.balance.s_to_ticks(100.0), &"debug")
	var s0 := Run.sand_ticks
	assert_true(bool(_buy("drive_notable")["ok"]))
	assert_eq(s0 - Run.sand_ticks, DB.balance.s_to_ticks(15.0), "doplata 0:15")
	assert_eq(Run.blood, 760)
	assert_eq(str(rec.call(&"of", "sand_removed").back()["source"]), "upgrade")


func test_blood_checked_before_sand() -> void:
	Run.upgrades.installed.append(&"drive_sp_2")
	Hourglass.remove_sand(Run.sand_ticks - DB.balance.s_to_ticks(5.0), &"debug")
	assert_eq(Run.upgrades.can_buy(&"drive_notable")["why"], UpgradeTreeSystem.WHY_NEED_BLOOD,
		"kolejnosc: Krew, Dusze, piasek")


func test_formula_mode_lever() -> void:
	DB.balance.override("upgrade_tree.price_mode", "formula")
	assert_eq(UpgradeTreeSystem.cost(&"drive_sp_0"), {"blood": 0, "souls": 0, "sand_s": 10})
	assert_eq(UpgradeTreeSystem.cost(&"hook_keystone"), {"blood": 0, "souls": 0, "sand_s": 300})
	var a := _action("drive_sp_0")
	assert_true(a["enabled"], "piasek od startu – dawny tryb (A/B)")
	assert_eq(a["cost"], {"sand_s": 10})
	assert_eq(UpgradeTreeSystem.price_currency(&"drive_sp_0"), &"sand")


func test_overrides_curve_and_node_mode() -> void:
	DB.balance.override("upgrade_tree.cost_blood_base", 40)
	assert_eq(int(UpgradeTreeSystem.cost(&"drive_sp_0")["blood"]), 40, "--override cost_blood_base")
	DB.balance.override("upgrade_tree.cost_growth", 1.4)
	assert_eq(int(UpgradeTreeSystem.cost(&"hook_so_3")["souls"]), roundi(12 * pow(1.4, 3) / 5.0) * 5)
	DB.balance.override("upgrade_tree.price_mode", "node")
	DB.override_def("upgrade_nodes/drive_sp_0", "cost_blood", 7)
	assert_eq(UpgradeTreeSystem.cost(&"drive_sp_0"), {"blood": 7, "souls": 0, "sand_s": 0}, "tryb node – pola .tres")


func test_validate_one_currency() -> void:
	var d := MachineNodeDef.new()
	d.id = &"x"
	d.branch = &"drive"
	d.lane = 0
	d.ring = 0
	d.rank = 1
	d.neighbors = [&"hub"] as Array[StringName]
	d.name_key = "X"
	d.stat = &"machine_cycle_mult"
	d.op = &"mult"
	d.cost_blood = 10
	d.cost_souls = 10
	assert_true(Array(d._validate()).any(func(m: String) -> bool: return m.contains("jednej walucie")))
	d.cost_souls = 0
	assert_eq(Array(d._validate()), [])
	d.cost_blood = 0
	assert_true(Array(d._validate()).any(func(m: String) -> bool: return m.contains("jednej walucie")))
