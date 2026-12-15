extends GutTest
# D255 (decyzja autora 15.11.2026) + D269 (21.11.2026): drzewko Maszyny za waluty – waluta PER WEZEL, ceny pierscieni
# z list ring_cost_<waluta>, piasek tylko doplata NOTABLE/KEYSTONE; powody need_blood / need_souls / need_sand;
# tryb formula (piasek) i node (pola .tres)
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
	assert_eq(UpgradeTreeSystem.price_mode(), "currency", "D255/D269 · ROBOCZE")
	assert_eq(_b("upgrade_tree.currency_by_branch"), null, "D269: waluta per wezel, nie per galaz")


func test_ring_costs_per_currency() -> void:
	assert_eq((_b("upgrade_tree.ring_cost_blood") as Array).map(func(x: Variant) -> int: return int(x)),
		[60, 100, 165, 270, 440], "propozycja 21.11 §2 · ROBOCZE")
	assert_eq((_b("upgrade_tree.ring_cost_souls") as Array).map(func(x: Variant) -> int: return int(x)),
		[35, 60, 100, 165, 265])
	for k in 5:
		assert_eq(UpgradeTreeSystem.ring_cost(k, "blood"), int(_b("upgrade_tree.ring_cost_blood")[k]))
		assert_eq(UpgradeTreeSystem.ring_cost(k, "souls"), int(_b("upgrade_tree.ring_cost_souls")[k]))
	assert_eq(UpgradeTreeSystem.ring_cost(9, "blood"), 440, "ponad liste – ostatnia cena")


func test_costs_by_node_currency_and_kind() -> void:
	assert_eq(UpgradeTreeSystem.cost(&"drive_tm_0"), {"blood": 60, "souls": 0, "sand_s": 0})
	assert_eq(UpgradeTreeSystem.cost(&"drive_bs_4"), {"blood": 0, "souls": 265, "sand_s": 0}, "Dusze w DRIVE")
	assert_eq(UpgradeTreeSystem.cost(&"hook_wv_0"), {"blood": 0, "souls": 35, "sand_s": 0})
	assert_eq(UpgradeTreeSystem.cost(&"hook_wv_3"), {"blood": 270, "souls": 0, "sand_s": 0}, "Krew w HOOK")
	assert_eq(UpgradeTreeSystem.cost(&"spring_so_3"), {"blood": 600, "souls": 0, "sand_s": 15}, "jedyny NOTABLE")
	assert_eq(UpgradeTreeSystem.cost(&"drive_keystone"), {"blood": 1500, "souls": 0, "sand_s": 45})
	assert_eq(UpgradeTreeSystem.cost(&"hook_keystone"), {"blood": 0, "souls": 900, "sand_s": 45})
	assert_eq(UpgradeTreeSystem.cost(&"hub"), {"blood": 0, "souls": 0, "sand_s": 0})
	assert_eq(UpgradeTreeSystem.price_currency(&"drive_tm_0"), &"blood")
	assert_eq(UpgradeTreeSystem.price_currency(&"hook_wv_0"), &"souls")
	assert_eq(UpgradeTreeSystem.node_currency(&"hook_wv_3"), &"blood")
	assert_eq(UpgradeTreeSystem.action_cost(&"spring_so_3"), {"blood": 600, "sand_s": 15})
	assert_eq(UpgradeTreeSystem.action_cost(&"hook_wv_0"), {"souls": 35})


func test_fields_match_formula_and_totals() -> void:
	var tot := {"blood": 0, "souls": 0, "sand_s": 0}
	var per := {"blood": 0, "souls": 0}
	var per_branch := {}
	for d in UpgradeTreeSystem.all_defs():
		var c := UpgradeTreeSystem.cost_in_mode(d.id, UpgradeTreeSystem.MODE_CURRENCY)
		assert_eq([d.cost_blood, d.cost_souls, d.cost_sand_s], [c["blood"], c["souls"], c["sand_s"]],
			"%s: pola .tres = cena currency (generator)" % d.id)
		for k: String in tot:
			tot[k] = int(tot[k]) + int(c[k])
		if not d.is_hub():
			per[String(d.currency)] += 1
			var key := "%s_%s" % [d.branch, d.currency]
			per_branch[key] = int(per_branch.get(key, 0)) + 1
	assert_eq(per, {"blood": 34, "souls": 30}, "D269 §2: 11/5 + 6/10 + 8/8 + 9/7")
	assert_eq(per_branch, {"drive_blood": 11, "drive_souls": 5, "hook_blood": 6, "hook_souls": 10,
		"spring_blood": 8, "spring_souls": 8, "floor_blood": 9, "floor_souls": 7})
	assert_eq(tot["sand_s"], 15 + 4 * 45, "piasek tylko NOTABLE/KEYSTONE – 195 s")
	assert_eq(DB.validate().filter(func(m: String) -> bool:
		return m.begins_with("upgrade_nodes") or m.contains("upgrade_tree")), [])


func test_start_with_zero_currency_blocks() -> void:
	assert_eq(Run.blood, 0)
	assert_eq(Run.souls, 0)
	var a := _action("drive_tm_0")
	assert_false(a["enabled"], "0 Krwi na starcie – naturalna blokada (D255)")
	assert_eq(a["why_disabled"], UpgradeTreeSystem.WHY_NEED_BLOOD)
	assert_eq(a["cost"], {"blood": 60})
	var b := _action("hook_wv_0")
	assert_eq(b["why_disabled"], UpgradeTreeSystem.WHY_NEED_SOULS)
	assert_eq(Run.upgrades.state(&"drive_tm_0"), UpgradeTreeSystem.STATE_POOR)
	assert_eq(_buy("drive_tm_0")["reason"], "not_available")


func test_buy_with_blood_keeps_sand() -> void:
	Run.earn(&"blood", 65, &"debug")
	var sand := Run.sand_ticks
	assert_true(_action("drive_tm_0")["enabled"])
	assert_true(bool(_buy("drive_tm_0")["ok"]))
	assert_eq(Run.blood, 5, "65 − 60 Krwi")
	assert_eq(Run.sand_ticks, sand, "zwykly wezel bez piasku")
	var p: Dictionary = rec.call(&"of", "upgrade_installed").back()
	assert_eq(int(p["cost_blood"]), 60)
	assert_eq(int(p["cost_souls"]), 0)
	assert_eq(int(p["cost_sand_s"]), 0)
	assert_eq(p["currency"], "blood")
	assert_eq(p["price_mode"], "currency")
	assert_eq(int(p["spent_blood"]), 60)
	var spent: Array = rec.call(&"of", "currency_changed").filter(func(c: Dictionary) -> bool:
		return str(c.get("source", "")) == "upgrade")
	assert_eq(spent.size(), 1, "Run.spend ze zrodlem upgrade")
	Run.earn(&"souls", 35, &"debug")
	assert_true(bool(_buy("hook_wv_0")["ok"]))
	assert_eq(Run.souls, 0)
	var snap: Dictionary = GameAPI.snapshot()["run"]["upgrades"]
	assert_eq(int(snap["spent_blood"]), 60)
	assert_eq(int(snap["spent_souls"]), 35)
	assert_eq(snap["price_mode"], "currency")
	var row: Dictionary = (snap["nodes"] as Array).filter(func(n: Dictionary) -> bool: return n["id"] == "drive_bs_1")[0]
	assert_eq(row["cost"], {"blood": 100, "souls": 0, "sand_s": 0})
	assert_eq(row["currency"], "blood")
	var summary := GameAPI.end_life(&"test")
	assert_eq(int(summary["upgrade_blood_spent"]), 60)
	assert_eq(int(summary["upgrade_souls_spent"]), 35)
	assert_almost_eq(float(summary["upgrade_sand_spent_s"]), 0.0, 0.001)
	GameAPI.start_life({"seed": 256})


func test_notable_sand_surcharge() -> void:
	Run.upgrades.installed.append(&"spring_so_2")  # rura do NOTABLE (test ceny, nie struktury)
	Run.earn(&"blood", 1000, &"debug")
	Hourglass.remove_sand(Run.sand_ticks - DB.balance.s_to_ticks(15.0), &"debug")
	var a := _action("spring_so_3")
	assert_false(a["enabled"])
	assert_eq(a["why_disabled"], UpgradeTreeSystem.WHY_NEED_SAND, "piasek = doplata – zakup by zabil")
	assert_eq(a["cost"], {"blood": 600, "sand_s": 15})
	Hourglass.add_sand(DB.balance.s_to_ticks(100.0), &"debug")
	var s0 := Run.sand_ticks
	assert_true(bool(_buy("spring_so_3")["ok"]))
	assert_eq(s0 - Run.sand_ticks, DB.balance.s_to_ticks(15.0), "doplata 0:15")
	assert_eq(Run.blood, 400)
	assert_eq(str(rec.call(&"of", "sand_removed").back()["source"]), "upgrade")


func test_blood_checked_before_sand() -> void:
	Run.upgrades.installed.append(&"spring_so_2")
	Hourglass.remove_sand(Run.sand_ticks - DB.balance.s_to_ticks(5.0), &"debug")
	assert_eq(Run.upgrades.can_buy(&"spring_so_3")["why"], UpgradeTreeSystem.WHY_NEED_BLOOD,
		"kolejnosc: Krew, Dusze, piasek")


func test_formula_mode_lever() -> void:
	DB.balance.override("upgrade_tree.price_mode", "formula")
	assert_eq(UpgradeTreeSystem.cost(&"drive_tm_0"), {"blood": 0, "souls": 0, "sand_s": 10})
	assert_eq(UpgradeTreeSystem.cost(&"hook_keystone"), {"blood": 0, "souls": 0, "sand_s": 300})
	var a := _action("drive_tm_0")
	assert_true(a["enabled"], "piasek od startu – dawny tryb (A/B)")
	assert_eq(a["cost"], {"sand_s": 10})
	assert_eq(UpgradeTreeSystem.price_currency(&"drive_tm_0"), &"sand")


func test_overrides_curve_and_node_mode() -> void:
	DB.balance.override("upgrade_tree.ring_cost_blood", [70, 110, 180, 300, 480])
	assert_eq(int(UpgradeTreeSystem.cost(&"drive_tm_0")["blood"]), 70, "--override ring_cost_blood")
	assert_eq(int(UpgradeTreeSystem.cost(&"hook_wv_3")["blood"]), 300)
	DB.balance.override("upgrade_tree.keystone_cost_souls", 1000)
	assert_eq(int(UpgradeTreeSystem.cost(&"floor_keystone")["souls"]), 1000)
	DB.balance.override("upgrade_tree.price_mode", "node")
	DB.override_def("upgrade_nodes/drive_tm_0", "cost_blood", 7)
	assert_eq(UpgradeTreeSystem.cost(&"drive_tm_0"), {"blood": 7, "souls": 0, "sand_s": 0}, "tryb node – pola .tres")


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
	d.currency = &"blood"
	d.cost_blood = 10
	d.cost_souls = 10
	assert_true(Array(d._validate()).any(func(m: String) -> bool: return m.contains("jednej walucie")))
	d.cost_souls = 0
	assert_eq(Array(d._validate()), [])
	d.cost_blood = 0
	assert_true(Array(d._validate()).any(func(m: String) -> bool: return m.contains("jednej walucie")))
