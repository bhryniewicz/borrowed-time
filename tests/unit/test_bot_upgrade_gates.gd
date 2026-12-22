extends GutTest
# Q-199 (P-070 A, D83): bramki polityki drzewka w BotBase – rings_gate (tor RINGS po 1. wave_lost – dawniej
# chute_full – albo Tlumie; D220: zaden wezel nie ma juz rings_start, bramka martwa – Analityk, Q-268)
# i path_whole (lista `nodes` dopiero, gdy budzet pokrywa cala brakujaca sciezke, potem naraz). Bez nowych kluczy
# zachowanie jak przed bramkami. Bot dziala tylko przez available_actions()/decide() (wym. 4).

## Trzy kupowalne wezly haka: hook_dr_1 planowany (przelotowy), hook_dr_3 od 21.12.2026 niekupowalny (martwy Okup).
const PATH := ["hook_dr_0", "hook_dr_2", "hook_wv_0"]

func before_each() -> void:
	EventBus.disable_log()
	GameAPI.max_ticks = 0
	Meta.reset()
	# D255: bramki botow (Q-199) testowane w dawnym trybie ceny w piasku; budzet w walutach – test_currency_budget_*.
	DB.balance.override("upgrade_tree.price_mode", "formula")
	GameAPI.start_life({"seed": 199})
	Run.tutorial.skip_all()


func after_each() -> void:
	GameAPI.end_life(&"test")
	DB.reset_overrides()
	Meta.reset()


## Akcja buy_upgrade w ksztalcie z GameAPI (statyczne testy pick_upgrade).
func _buy(node: String, cost: float, stat: String, branch: String = "hook") -> Dictionary:
	return {"id": &"buy_upgrade", "params": {"node": node}, "cost": {"sand_s": cost},
		"preview": {"branch": branch, "stat": stat}}


func _buys() -> Array[Dictionary]:
	var out: Array[Dictionary] = [_buy("hook_dr_0", 10.0, "rings_start"), _buy("hook_wv_0", 10.0, "wave_size_add"),
		_buy("floor_x_0", 5.0, "rings_start", "floor")]
	return out


func _sand() -> float:
	return DB.balance.ticks_to_s(Run.sand_ticks)


func _path_price() -> float:
	var sum := 0.0
	for id: String in PATH:
		sum += float(UpgradeTreeSystem.price(StringName(id)))
	return sum


func test_rings_gate_open_rules() -> void:
	assert_true(BotBase.rings_gate_open({}, 0, 0), "bez bramki zawsze otwarte")
	var pol := {"rings_gate": {"chute_full_n": 1, "crowd_level": 1}}
	assert_false(BotBase.rings_gate_open(pol, 0, 0))
	assert_true(BotBase.rings_gate_open(pol, 1, 0), "po 1. chute_full")
	assert_true(BotBase.rings_gate_open(pol, 0, 1), "przy Tlumie 1 (OR)")
	assert_false(BotBase.rings_gate_open({"rings_gate": {"chute_full_n": 2}}, 1, 5), "brak klucza nie otwiera")


func test_pick_without_ctx_unchanged() -> void:
	var pol := {"branches": ["hook", "floor"]}
	var a := BotBase.pick_upgrade(_buys(), pol, 100.0)
	assert_eq(String(a["params"]["node"]), "hook_dr_0", "najtanszy w hook, remis – mniejsze id")


func test_pick_skips_rings_when_gate_closed() -> void:
	var pol := {"branches": ["floor", "hook"]}
	var a := BotBase.pick_upgrade(_buys(), pol, 100.0, {"rings_open": false})
	assert_eq(String(a["params"]["node"]), "hook_wv_0", "RINGS (takze w floor) pominiete")
	a = BotBase.pick_upgrade(_buys(), pol, 100.0, {"rings_open": true})
	assert_eq(String(a["params"]["node"]), "floor_x_0")


func test_listed_nodes_exempt_from_rings_gate() -> void:
	var pol := {"nodes": ["hook_dr_0"], "branches": ["floor"]}
	var a := BotBase.pick_upgrade(_buys(), pol, 100.0, {"rings_open": false, "path_open": true})
	assert_eq(String(a["params"]["node"]), "hook_dr_0")


func test_path_closed_excludes_listed_everywhere() -> void:
	var pol := {"nodes": ["hook_dr_0"], "branches": ["hook"]}
	var a := BotBase.pick_upgrade(_buys(), pol, 100.0, {"path_open": false})
	assert_eq(String(a["params"]["node"]), "hook_wv_0", "wezel listy nie wchodzi tez przez branches")


func test_path_cost_counts_missing_only() -> void:
	var ups := {"nodes": [{"id": "hook_dr_0", "state": "installed", "price": 10},
		{"id": "hook_dr_1", "state": "planned", "price": 15}, {"id": "hook_dr_2", "state": "locked", "price": 25},
		{"id": "hook_wv_0", "state": "locked", "price": 40}]}
	var pol := {"nodes": PATH}
	assert_almost_eq(BotBase.path_cost(pol, ups), 65.0, 0.001)
	assert_false(BotBase.path_whole_open(pol, ups, 64.0))
	assert_true(BotBase.path_whole_open(pol, ups, 65.0))


func test_path_whole_waits_then_buys_all_at_once() -> void:
	var total := _path_price()
	# rezerwa tak, by budzet (piasek − rezerwa) byl o 5 s mniejszy niz cala sciezka
	var pol := {"nodes": PATH, "branches": ["none"], "path_whole": true, "reserve_s": _sand() - total + 5.0,
		"spend_pct": 1.0}
	var b := _PolicyBot.new(pol)
	b.cache_reads = false
	assert_gt(_sand() - float(pol["reserve_s"]), float(UpgradeTreeSystem.price(&"hook_dr_0")), "pierwszy wezel w budzecie")
	assert_eq(b.upgrade_step(), 0, "budzet < cala sciezka – nic")
	assert_eq(int(Run.upgrades.to_json()["count"]), 0)
	Hourglass.add_sand(DB.balance.s_to_ticks(10.0), &"debug")
	assert_eq(b.upgrade_step(), PATH.size(), "cala sciezka w jednym kroku")
	for id: String in PATH:
		assert_true(Run.upgrades.installed.has(StringName(id)), id)


func test_path_without_gate_buys_piecewise() -> void:
	var reserve := _sand() - float(UpgradeTreeSystem.price(&"hook_dr_0")) - 1.0
	var b := _PolicyBot.new({"nodes": PATH, "reserve_s": reserve, "spend_pct": 1.0})
	b.cache_reads = false
	assert_eq(b.upgrade_step(), 1, "bez path_whole – jak dawniej, wezel po wezle")


## D220 (Q-268): zaden wezel drzewka nie ma juz statu rings_start – bramka rings_gate nie blokuje toru hook_dr_*
## (GOLD CHAIN, rare_pct_add). Licznik bramki liczy wave_lost (D204, dawniej chute_full) per zycie.
func test_rings_gate_counts_wave_lost_per_life_and_no_longer_blocks_hook_rg() -> void:
	var pol := {"branches": ["hook"], "rings_gate": {"chute_full_n": 1}, "reserve_s": 0.0, "spend_pct": 1.0}
	var b := _PolicyBot.new(pol)
	b.cache_reads = false
	Hourglass.add_sand(DB.balance.s_to_ticks(500.0), &"debug")
	var ok := false
	for i in 4:
		b.upgrade_step()
		if Run.upgrades.installed.has(&"hook_dr_0"):
			ok = true
			break
	assert_true(ok, "hook_dr_0 (rare_pct_add) bez bramki RINGS")
	EventBus.emit(&"wave_lost", {"n": 1, "wave": 1, "total": 1, "rings": 4})
	assert_eq(b.chute_full_count(), 1)
	GameAPI.end_life(&"test")
	GameAPI.start_life({"seed": 200})
	Run.tutorial.skip_all()
	assert_eq(b.chute_full_count(), 0, "licznik per zycie")


class _PolicyBot extends BotBase:
	var params: Dictionary = {}

	func _init(pol: Dictionary) -> void:
		super(0)
		params = {"upgrades": pol}


## D255: budzet bota per waluta – wezel miesci sie, gdy kazdy skladnik ceny <= budzet tej waluty.
func test_currency_budget_per_currency() -> void:
	var buys: Array[Dictionary] = [
		{"id": &"buy_upgrade", "params": {"node": "drive_tm_0"}, "cost": {"blood": 20}, "preview": {"branch": "drive"}},
		{"id": &"buy_upgrade", "params": {"node": "spring_so_0"}, "cost": {"souls": 10}, "preview": {"branch": "spring"}},
		{"id": &"buy_upgrade", "params": {"node": "spring_so_3"}, "cost": {"blood": 240, "sand_s": 15},
			"preview": {"branch": "spring"}},
	]
	var pol := {"branches": ["drive", "spring"]}
	var a := BotBase.pick_upgrade(buys, pol, {"sand_s": 100.0, "blood": 10.0, "souls": 50.0})
	assert_eq(String(a["params"]["node"]), "spring_so_0", "Krwi za malo – Dusze")
	a = BotBase.pick_upgrade(buys, {"nodes": ["spring_so_3"]}, {"sand_s": 10.0, "blood": 500.0, "souls": 0.0})
	assert_eq(String(a["params"]["node"]), "drive_tm_0", "doplata piasku 15 > budzet 10 – NOTABLE pominiety")
	a = BotBase.pick_upgrade(buys, {"nodes": ["spring_so_3"]}, {"sand_s": 20.0, "blood": 500.0, "souls": 0.0})
	assert_eq(String(a["params"]["node"]), "spring_so_3")
	assert_true(BotBase.pick_upgrade(buys, pol, {"sand_s": 0.0, "blood": 0.0, "souls": 0.0}).is_empty())


func test_currency_budget_from_state() -> void:
	var b := BotBase._budget({"reserve_s": 120, "reserve_blood": 50, "spend_pct": 0.5},
		{"sand_s": 320.0, "blood": 150, "souls": 40})
	assert_almost_eq(float(b["sand_s"]), 100.0, 0.001)
	assert_almost_eq(float(b["blood"]), 50.0, 0.001)
	assert_almost_eq(float(b["souls"]), 20.0, 0.001)
	var ups := {"nodes": [{"id": "a", "state": "available", "price": 0, "cost": {"blood": 30, "souls": 0, "sand_s": 0}},
		{"id": "b", "state": "available", "price": 15, "cost": {"blood": 240, "souls": 0, "sand_s": 15}}]}
	var pol := {"nodes": ["a", "b"]}
	assert_eq(BotBase.path_costs(pol, ups), {"sand_s": 15.0, "blood": 270.0, "souls": 0.0})
	assert_false(BotBase.path_whole_open(pol, ups, {"sand_s": 20.0, "blood": 200.0, "souls": 0.0}))
	assert_true(BotBase.path_whole_open(pol, ups, {"sand_s": 20.0, "blood": 300.0, "souls": 0.0}))
