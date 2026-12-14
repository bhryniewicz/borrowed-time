extends GutTest
# UpgradeTreeSystem (M10 §12, D269): 64 wezly + hub, ceny wykladnicze z danych (tryb formula), dostepnosc po rurach
# (sasiedzi, poprzeczne co 2 pierscienie, keystone po koncu toru), wezly planowane (widoczne, niekupowalne, nie
# blokuja toru), zakup przez GameAPI, sumy, reset po smierci, perki Drzewa Blizn bez wplywu, pauza ekranu,
# samouczek, generator bez diffu, D145 (limity C3 i Okupu na zywo), nodes[].active/.counter.

const LegacyBalance := preload("res://tests/fixtures/legacy_balance.gd")

const Recorder := preload("res://tests/fixtures/event_recorder.gd")

var rec: RefCounted = null


func before_each() -> void:
	LegacyBalance.apply()  # Z24/Z25/D227 neutralnie – test starej mechaniki
	# D255: struktura drzewka testowana w dawnym trybie ceny w piasku (A/B); ceny w walutach –
	# tests/unit/test_upgrade_tree_currency.gd.
	DB.balance.override("upgrade_tree.price_mode", "formula")
	EventBus.disable_log()
	GameAPI.max_ticks = 0
	Meta.reset()
	GameAPI.start_life({"seed": 101})
	rec = Recorder.new(["upgrade_installed", "upgrade_tree_reset", "tutorial_shown", "sand_removed", "rings_changed"])


func after_each() -> void:
	rec.call(&"stop")
	GameAPI.end_life(&"test")
	Hourglass.reset()
	DB.reset_overrides()


func _rich(s: float = 2000.0) -> void:
	Hourglass.add_sand(DB.balance.s_to_ticks(s), &"debug")


func _buy(node: String) -> Dictionary:
	return GameAPI.decide({"id": "buy_upgrade", "params": {"node": node}})


func _action(node: String) -> Dictionary:
	for a in GameAPI.available_actions():
		if a["id"] == &"buy_upgrade" and str(a["params"]["node"]) == node:
			return a
	return {}


func _b(path: String) -> Variant:
	return DB.balance.get_value(path, null)


func test_hub_installed_at_start() -> void:
	assert_eq(Run.upgrades.installed, [&"hub"] as Array[StringName])
	assert_eq(Run.upgrades.state(&"hub"), UpgradeTreeSystem.STATE_INSTALLED)
	assert_eq(rec.call(&"count", "upgrade_tree_reset"), 0, "reset emitowany przed nagrywaniem (start_floor)")
	var snap: Dictionary = GameAPI.snapshot()["run"]["upgrades"]
	assert_eq(snap["installed"], ["hub"])
	assert_eq(int(snap["count"]), 0)
	assert_eq(int(snap["total"]), 64)
	assert_eq(snap["totals"], {})


func test_64_nodes_plus_hub() -> void:
	var defs := UpgradeTreeSystem.all_defs()
	assert_eq(defs.size(), 65)
	var per := {}
	var kinds := {}
	var styles := {}
	for d in defs:
		per[String(d.branch)] = int(per.get(String(d.branch), 0)) + 1
		kinds[String(d.kind)] = int(kinds.get(String(d.kind), 0)) + 1
		if not d.is_hub():
			styles[String(d.style)] = int(styles.get(String(d.style), 0)) + 1
			assert_true(d.currency in [&"blood", &"souls"], "%s: waluta per wezel (D269)" % d.id)
			var lanes: Array = _b("upgrade_tree.lanes")[String(d.branch)]
			if d.kind != &"keystone":
				assert_eq(String(d.id), "%s_%s_%d" % [d.branch, lanes[d.lane], d.ring], "id <galaz>_<tor>_<k>")
	assert_eq(per, {"": 1, "drive": 16, "spring": 16, "hook": 16, "floor": 16}, "5 pierscieni × 3 tory + KEYSTONE")
	assert_eq(kinds, {"hub": 1, "normal": 59, "notable": 1, "keystone": 4})
	assert_eq(int(styles.get("notable", 0)), 1, "jedyny NOTABLE")
	assert_eq(int(styles.get("keystone", 0)), 4)
	assert_eq(int(styles.get("flat", 0)) + int(styles.get("cond", 0)) + int(styles.get("flaw", 0)), 59)
	assert_eq(UpgradeTreeSystem.def_of(&"spring_so_3").kind, &"notable")
	assert_eq(UpgradeTreeSystem.node_count(), 64)
	assert_eq(DB.validate().filter(func(m: String) -> bool: return m.begins_with("upgrade_nodes")), [])


func test_costs_exponential_rounded_5() -> void:
	var want: Array = (_b("upgrade_tree.cost_5") as Array).map(func(x: Variant) -> int: return int(x))
	assert_eq(want, [10, 15, 25, 40, 65], "D3 · tryb formula · ROBOCZE")
	for k in want.size():
		assert_eq(UpgradeTreeSystem.ring_price(k), int(want[k]), "k=%d" % k)
	assert_eq(UpgradeTreeSystem.price(&"spring_so_3"), 120)
	assert_eq(UpgradeTreeSystem.price(&"hook_keystone"), 300)
	assert_eq(UpgradeTreeSystem.price(&"hook_wv_3"), 40)
	var total := 0
	for d in UpgradeTreeSystem.all_defs():
		total += UpgradeTreeSystem.price(d.id)
	assert_eq(total, 12 * 155 - 40 + 120 + 4 * 300, "cale drzewko w trybie formula (12 torow, NOTABLE, 4 KEYSTONE)")
	DB.balance.override("upgrade_tree.cost_growth", 1.4)
	assert_eq(UpgradeTreeSystem.ring_price(6), roundi(10 * pow(1.4, 6) / 5.0) * 5, "--override cost_growth dziala")


func test_any_neighbor_unlocks() -> void:
	_rich()
	assert_eq(Run.upgrades.state(&"drive_bs_0"), UpgradeTreeSystem.STATE_AVAILABLE, "k=0 sasiaduje z hubem")
	assert_eq(Run.upgrades.state(&"drive_bs_1"), UpgradeTreeSystem.STATE_LOCKED)
	assert_true(bool(_buy("drive_bs_0")["ok"]))
	assert_eq(Run.upgrades.state(&"drive_bs_1"), UpgradeTreeSystem.STATE_AVAILABLE)
	assert_true(_action("drive_bs_1")["enabled"])
	assert_true(_action("drive_bs_2").is_empty(), "zablokowane nie sa na liscie akcji")


func test_cross_pipes_only_even_rings() -> void:
	var m1 := UpgradeTreeSystem.def_of(&"floor_hk_1")
	assert_false(m1.neighbors.has(&"floor_ch_1"))
	assert_false(m1.neighbors.has(&"floor_sc_1"))
	var m2 := UpgradeTreeSystem.def_of(&"floor_hk_2")
	assert_true(m2.neighbors.has(&"floor_ch_2") and m2.neighbors.has(&"floor_sc_2"), "k=2 – rury poprzeczne")
	assert_false(UpgradeTreeSystem.def_of(&"floor_ch_2").neighbors.has(&"floor_sc_2"), "tylko sasiednie tory")
	assert_true(UpgradeTreeSystem.def_of(&"hook_sz_4").neighbors.has(&"hook_wv_4"), "k=4 – rury poprzeczne")
	# Feedback 14.11 (Z1): rura poprzeczna bok -> srodek jednokierunkowa; dawna regula v2 – join_rule any_neighbor.
	assert_true(UpgradeTreeSystem.def_of(&"floor_ch_2").one_way_to.has(&"floor_hk_2"))
	_rich()
	DB.balance.override("upgrade_tree.join_rule", "any_neighbor")
	for n in ["floor_hk_0", "floor_hk_1", "floor_hk_2"]:
		assert_true(bool(_buy(n)["ok"]), n)
	assert_eq(Run.upgrades.state(&"floor_ch_2"), UpgradeTreeSystem.STATE_AVAILABLE, "v2: poprzecznie z hk_2")
	assert_eq(Run.upgrades.state(&"floor_ch_1"), UpgradeTreeSystem.STATE_LOCKED, "k=1 bez rury poprzecznej")
	DB.balance.override("upgrade_tree.join_rule", "requires_all")
	assert_eq(Run.upgrades.state(&"floor_ch_2"), UpgradeTreeSystem.STATE_LOCKED, "Z1: ze srodka nie w bok")


func test_keystone_requires_lane_end() -> void:
	_rich(5000.0)
	for n: String in ["drive_bs_0", "drive_bs_1", "drive_bs_2", "drive_bs_3"]:
		assert_true(bool(_buy(n)["ok"]), "tor boczny %s (Z1: srodkowy wymaga bokow)" % n)
	assert_eq(Run.upgrades.state(&"drive_keystone"), UpgradeTreeSystem.STATE_LOCKED, "koniec toru niezainstalowany")
	assert_true(bool(_buy("drive_bs_4")["ok"]))
	assert_eq(Run.upgrades.state(&"drive_keystone"), UpgradeTreeSystem.STATE_PLANNED,
		"any_lane_end (v2) – NIGHT SHIFT osiagalny, ale planowany (D269)")
	# floor: konce torow ch_4 / hk_4 / sc_4 planowane – planowany koniec toru przepuszcza (nie blokuje toru).
	for n2: String in ["floor_ch_0", "floor_ch_1", "floor_ch_2"]:
		assert_true(bool(_buy(n2)["ok"]), n2)
	assert_eq(Run.upgrades.state(&"floor_ch_3"), UpgradeTreeSystem.STATE_PLANNED)
	assert_eq(Run.upgrades.state(&"floor_ch_4"), UpgradeTreeSystem.STATE_PLANNED)
	assert_eq(Run.upgrades.state(&"floor_keystone"), UpgradeTreeSystem.STATE_AVAILABLE, "przez planowane ch_3, ch_4")
	DB.balance.override("upgrade_tree.keystone_requires", "all_lane_ends")
	assert_eq(Run.upgrades.state(&"floor_keystone"), UpgradeTreeSystem.STATE_LOCKED, "A/B: wszystkie konce torow")
	DB.balance.override("upgrade_tree.keystone_requires", "any_lane_end")
	assert_eq(UpgradeTreeSystem.def_of(&"hook_keystone").neighbors.size(), 3)
	assert_eq(Run.upgrades.state(&"hook_keystone"), UpgradeTreeSystem.STATE_LOCKED)
	var r := _buy("floor_keystone")
	assert_true(bool(r["ok"]))
	assert_eq(rec.call(&"of", "upgrade_installed").back()["kind"], "keystone")
	assert_eq(int(GameAPI.snapshot()["run"]["upgrades"]["keystones"]), 1)


func test_buy_costs_sand_and_applies_stat() -> void:
	var s := Run.sand_ticks
	var r := _buy("drive_tm_0")
	assert_true(bool(r["ok"]))
	assert_eq(s - Run.sand_ticks, DB.balance.s_to_ticks(10.0), "10 s piasku od razu")
	assert_eq(str(rec.call(&"of", "sand_removed").back()["source"]), "upgrade")
	var d0 := UpgradeTreeSystem.def_of(&"drive_tm_0")
	assert_eq(d0.stat, &"machine_cycle_mult")
	assert_almost_eq(Run.effects.stat(&"machine_cycle_mult"), d0.value, 0.0001, "OIL CAN (wartosc z danych)")
	var p: Dictionary = rec.call(&"of", "upgrade_installed")[0]
	for key: String in ["id", "cost", "stat", "value", "total", "kind", "branch", "lane", "ring", "rank", "shown",
			"unit", "installed", "spent_s", "sand_s", "life_time_s"]:
		assert_true(p.has(key), "upgrade_installed ma %s" % key)
	assert_eq(p["id"], "drive_tm_0")
	assert_eq(int(p["cost"]), 10)
	assert_eq(p["stat"], "machine_cycle_mult")
	assert_almost_eq(float(p["total"]), d0.value - 1.0, 0.0001)
	assert_eq(Run.effects.mods_json().filter(func(m: Dictionary) -> bool:
		return m["source"] == "node:drive_tm_0").size(), 1, "zrodlo node:<id>")


func test_totals_sum() -> void:
	_rich()
	DB.balance.override("upgrade_tree.join_rule", "any_neighbor")  # sumy, nie struktura (Z1 – test_feedback_14_11)
	var coin := UpgradeTreeSystem.def_of(&"spring_so_0")
	var press := UpgradeTreeSystem.def_of(&"spring_so_3")
	assert_eq(coin.stat, press.stat, "MONETA i PRASA – ten sam stat (souls_mult)")
	var pv: Dictionary = Run.upgrades.total_preview(&"spring_so_0")
	assert_almost_eq(float(pv["shown_from"]), 0.0, 0.0001)
	assert_almost_eq(float(pv["shown_to"]), coin.shown, 0.0001, "TOTAL · SOULS 0% → +8%")
	_buy("spring_so_0")
	_buy("spring_so_1")
	assert_eq(Run.upgrades.state(&"spring_so_2"), UpgradeTreeSystem.STATE_PLANNED)
	pv = Run.upgrades.total_preview(&"spring_so_3")
	assert_almost_eq(float(pv["shown_from"]), coin.shown, 0.0001)
	assert_almost_eq(float(pv["shown_to"]), coin.shown + press.shown, 0.0001, "PRASA dokłada do sumy")
	_buy("drive_tm_0")
	var t: Dictionary = Run.upgrades.totals()
	assert_almost_eq(float(t["souls_mult"]), coin.value - 1.0, 0.0001)
	assert_almost_eq(float(t["machine_cycle_mult"]), UpgradeTreeSystem.def_of(&"drive_tm_0").value - 1.0, 0.0001)
	assert_eq(GameAPI.snapshot()["run"]["upgrades"]["totals"], t)
	var a := _action("spring_so_3")
	assert_eq(a["preview"]["total"], pv, "preview akcji = total_preview")


func test_reset_on_new_life() -> void:
	_rich()
	_buy("drive_tm_0")
	_buy("spring_bl_0")
	assert_eq(Run.upgrades.installed.size(), 3)
	var summary := GameAPI.end_life(&"test")
	assert_eq(int(summary["upgrades_bought"]), 2)
	assert_eq(summary["upgrades_installed"], ["drive_tm_0", "spring_bl_0"])
	assert_almost_eq(float(summary["upgrade_sand_spent_s"]), 20.0, 0.001)
	GameAPI.start_life({"seed": 102})
	assert_eq(Run.upgrades.installed, [&"hub"] as Array[StringName], "U1: tylko naped")
	assert_almost_eq(Run.effects.stat(&"machine_cycle_mult"), 1.0, 0.0001)
	assert_almost_eq(Run.effects.stat(&"blood_mult"), 1.0, 0.0001)
	assert_eq(rec.call(&"count", "upgrade_tree_reset"), 1)


func test_cannot_buy_twice() -> void:
	assert_true(bool(_buy("drive_tm_0")["ok"]))
	var r := _buy("drive_tm_0")
	assert_false(bool(r["ok"]))
	assert_eq(r["reason"], "not_available")
	assert_eq(Run.upgrades.can_buy(&"drive_tm_0")["why"], UpgradeTreeSystem.WHY_INSTALLED)
	assert_eq(Run.upgrades.can_buy(&"hub")["why"], UpgradeTreeSystem.WHY_UNKNOWN)


func test_poor_state() -> void:
	Hourglass.remove_sand(Run.sand_ticks - DB.balance.s_to_ticks(10.0), &"debug")
	assert_eq(Run.upgrades.state(&"drive_tm_0"), UpgradeTreeSystem.STATE_POOR, "piasek = cena – zakup by zabil")
	var a := _action("drive_tm_0")
	assert_false(a["enabled"])
	assert_eq(a["why_disabled"], UpgradeTreeSystem.WHY_NO_SAND)
	assert_eq(int(a["cost"]["sand_s"]), 10)
	assert_eq(_buy("drive_tm_0")["reason"], "not_available")
	assert_eq(Run.upgrades.installed.size(), 1)


func test_open_upgrade_tree_does_not_pause() -> void:
	# M12: kwestie startu zycia juz widziane – kolejka samouczka nie zaslania kwestii drzewka.
	for f: String in ["INTRO", "FIRST_WAVE", "FULL_FLOOR", "FIRST_YEARS", "FIRST_PLACE"]:
		Meta.tutorial_flags[f] = true
	Run.tutorial.pending.clear()
	Run.demon.clear()  # D250: INTRO mowi od startu zycia (testy: okna wylaczone – dymek)
	var r := GameAPI.decide({"id": "open_upgrade_tree", "params": {}})
	assert_true(bool(r["ok"]))
	assert_false(Hourglass.is_paused(), "D237: drzewko nie pauzuje")
	assert_eq(Run.screen(), &"upgrade_tree")
	var s := Run.sand_ticks
	GameAPI.advance(40)
	assert_eq(Run.sand_ticks, s - 40, "piasek leci")
	assert_true(bool(_buy("drive_tm_0")["ok"]), "zakup przy otwartym ekranie")
	assert_true(bool(GameAPI.decide({"id": "close_screen", "params": {}})["ok"]))
	assert_false(Hourglass.is_paused())
	# M12: kwestie samouczka w kolejce z priorytetem – druga czeka, az demon skonczy pierwsza.
	GameAPI.advance(DB.balance.s_to_ticks(float(DB.balance.get_value("tutorial.speech_ttl_s", 0.0)) + 1.0))
	assert_true(rec.call(&"of", "tutorial_shown").any(func(p: Dictionary) -> bool:
		return p["flag"] == "FIRST_UPGRADE_TREE"))
	assert_true(rec.call(&"of", "tutorial_shown").any(func(p: Dictionary) -> bool:
		return p["flag"] == "FIRST_UPGRADE_INSTALLED"))


func test_scar_perks_dont_affect_tree() -> void:
	var prices := {}
	var states := {}
	for d in UpgradeTreeSystem.all_defs():
		prices[d.id] = UpgradeTreeSystem.price(d.id)
		states[d.id] = Run.upgrades.state(d.id)
	GameAPI.end_life(&"test")
	Meta.reset()
	for p: Resource in DB.all(&"perks"):
		Meta.perks_owned.append(p.get(&"id"))
	GameAPI.start_life({"seed": 103})
	assert_eq(Run.upgrades.installed, [&"hub"] as Array[StringName], "perki nie instaluja wezlow")
	for d in UpgradeTreeSystem.all_defs():
		assert_eq(UpgradeTreeSystem.price(d.id), int(prices[d.id]), "%s: cena bez zmian" % d.id)
		if d.ring > 0:
			assert_eq(Run.upgrades.state(d.id), states[d.id], "%s: dostepnosc bez zmian" % d.id)
	Meta.reset()


func test_path_from_hub() -> void:
	_rich()
	DB.balance.override("upgrade_tree.join_rule", "any_neighbor")  # BFS rur; kierunek Z1 – test_feedback_14_11
	assert_eq(Run.upgrades.path_from_hub(&"drive_tm_0"), [&"hub", &"drive_tm_0"] as Array[StringName])
	_buy("floor_ch_0")
	_buy("floor_ch_1")
	_buy("floor_ch_2")
	_buy("floor_hk_2")
	assert_eq(Run.upgrades.path_from_hub(&"floor_hk_2"),
		[&"hub", &"floor_ch_0", &"floor_ch_1", &"floor_ch_2", &"floor_hk_2"] as Array[StringName],
		"piasek plynie przez zainstalowane (rura poprzeczna k=2)")
	var flow: Dictionary = GameAPI.snapshot()["run"]["upgrades"]["flow"]
	assert_eq(flow["floor_hk_2"], "floor_ch_2")
	assert_eq(flow.get("floor_ch_3", ""), "floor_ch_2", "D269: planowany osiagalny jest przelotowy")
	assert_eq(Run.upgrades.path_from_hub(&"hook_keystone").size(), 6, "bez zainstalowanych – najkrotsza (P-105.1)")
	assert_eq(Run.upgrades.path_from_hub(&"nope"), [] as Array[StringName])


## D220 (Q-268): wezel hook_dr_0 (GOLD CHAIN) nie dodaje pierscienia – rare_pct_add.
func test_gold_chain_node_no_ring() -> void:
	var before := Run.chute.rings.size()
	var r0 := Run.victims.rare_share()
	assert_true(bool(_buy("hook_dr_0")["ok"]))
	assert_eq(Run.chute.rings.size(), before, "Maszyny nie dodaja pierscieni (D207/D220)")
	assert_eq(rec.call(&"count", "rings_changed"), 0)
	assert_gt(Run.victims.rare_share(), r0)


func test_generated_data_matches_table() -> void:
	var script := ProjectSettings.globalize_path("res://tools/data/gen_upgrade_nodes.py")
	var out: Array = []
	var code := OS.execute("python3", [script, "--check"], out, true)
	if code < 0:
		pending("python3 niedostepny – sprawdz recznie: python3 tools/data/gen_upgrade_nodes.py --check")
		return
	assert_eq(code, 0, "generator bez diffu: %s" % str(out))


func _stat_entry(id: String) -> Dictionary:
	for e: Dictionary in DB.stats:
		if str(e.get("id", "")) == id:
			return e
	return {}


## Wezly D145 z danych (DB): kazdy, ktorego mody (glowny + extra) dotykaja limitu C3 albo Okupu.
func _d145_nodes() -> Array[StringName]:
	var out: Array[StringName] = []
	for d in UpgradeTreeSystem.all_defs():
		for m in d.mods():
			if StringName(str(m["stat"])) in [&"kill_bonus_cap_s_per_min", &"ransom_cap"]:
				out.append(d.id)
				break
	return out


## Oczekiwana wartosc statu add po zakupie wezlow D145 – baza + Σ wartosci z danych wezlow, clamp do stats.json.
func _expected_after(stat: StringName, nodes: Array[StringName]) -> float:
	var e := _stat_entry(String(stat))
	var v := float(e["default"])
	for id in nodes:
		for m in UpgradeTreeSystem.def_of(id).mods():
			if StringName(str(m["stat"])) == stat:
				assert_eq(StringName(str(m["op"])), &"add", "%s: %s jako add" % [id, stat])
				v += float(m["value"])
	return clampf(v, float(e["min"]), float(e["max"]))


## P-069 A: lista cen Okupu pokrywa maksimum ransom_cap (8 stopni × 0,05 = 0,40) – kazdy stopien do kupienia.
func test_ransom_prices_cover_cap_max() -> void:
	var step := float(_b("counter.ransom_step"))
	var max_cap := float(_stat_entry("ransom_cap")["max"])
	var prices: Array = _b("counter.ransom_prices")
	assert_eq(prices.size(), roundi(max_cap / step), "stopnie Okupu = max ransom_cap / ransom_step")
	for i in range(1, prices.size()):
		assert_gt(int(prices[i]), int(prices[i - 1]), "ceny rosnace")


## D145 (P-068 A / P-069 A): wezly z danych podnoszace kill_bonus_cap_s_per_min i ransom_cap (takze przez `extra`) –
## Hourglass i Lada czytaja na zywo; przy max obu statow odplyw netto > 0 (brak nieskonczonego zycia).
## Wartosci czytane z data/upgrade_nodes/ i stats.json – test nie zalezy od liczb Projektanta.
func test_d145_caps_live_and_net_drain() -> void:
	_rich(5000.0)
	var nodes := _d145_nodes()
	assert_false(nodes.is_empty(), "drzewko ma wezly D145")
	var step := float(_b("counter.ransom_step"))
	var exp_kc := _expected_after(&"kill_bonus_cap_s_per_min", nodes)
	var exp_rc := _expected_after(&"ransom_cap", nodes)
	assert_almost_eq(Hourglass.kill_cap_s(), float(_b("hourglass.kill_bonus_cap_s_per_min")), 0.001)
	Run.earn(&"souls", 10000, &"debug")
	var base_steps := roundi(float(_b("counter.ransom_cap")) / step)
	for i in base_steps:
		assert_true(bool(GameAPI.decide({"id": "buy_counter", "params": {"item": "ransom"}})["ok"]))
	assert_eq(Run.counter.can_buy(&"ransom")["why"], CounterSystem.WHY_LIMIT, "baza")
	for id in nodes:
		for n in Run.upgrades.path_from_hub(id):
			# D269: wezly planowane na sciezce sa przelotowe (nie kupuje sie ich).
			if not Run.upgrades.is_installed(n) and not UpgradeTreeSystem.def_of(n).planned:
				assert_true(bool(_buy(String(n))["ok"]), String(n))
	assert_almost_eq(Hourglass.kill_cap_s(), exp_kc, 0.001, "limit C3 na zywo po zakupie")
	assert_almost_eq(Run.effects.stat(&"ransom_cap"), exp_rc, 0.0001)
	var steps := floori(exp_rc / step + ResolveSystem.EPS)
	for i in range(base_steps, steps):
		assert_true(bool(GameAPI.decide({"id": "buy_counter", "params": {"item": "ransom"}})["ok"]), "Okup %d" % (i + 1))
	assert_eq(Run.counter.can_buy(&"ransom")["why"], CounterSystem.WHY_LIMIT, "limit z wezlow")
	assert_almost_eq(Hourglass.rate(), 1.0 - step * steps, 0.0001)
	# Max obu statow (stats.json) – najgorszy przypadek: odplyw netto > 0.
	Run.effects.add_mod(&"kill_bonus_cap_s_per_min", &"add", 1000.0, &"node:test")
	Run.effects.add_mod(&"ransom_cap", &"add", 1.0, &"node:test")
	var max_steps := roundi(float(_stat_entry("ransom_cap")["max"]) / step)
	for i in range(steps, max_steps):
		assert_true(bool(GameAPI.decide({"id": "buy_counter", "params": {"item": "ransom"}})["ok"]), "Okup %d" % (i + 1))
	assert_eq(Run.counter.can_buy(&"ransom")["why"], CounterSystem.WHY_LIMIT, "max ransom_cap")
	assert_almost_eq(Hourglass.kill_cap_s(), float(_stat_entry("kill_bonus_cap_s_per_min")["max"]), 0.001)
	var window_s := float(_b("hourglass.kill_bonus_window_s"))
	var max_income := Hourglass.kill_cap_s() / window_s
	var calc := Hourglass.rate() - max_income
	assert_gt(calc, 0.0, "odplyw netto %.3f s/s" % calc)
	# Symulacja: zabojstwa co sekunde z max dodatkiem przez 2 okna.
	var s0 := Hourglass.sand_s()
	var per_s := DB.balance.ticks_per_second()
	var secs := roundi(window_s * 2)
	for t in secs:
		Hourglass.add_kill_sand(Hourglass.kill_cap_s() * 2.0, &"kill")
		GameAPI.advance(per_s)
	var net := (s0 - Hourglass.sand_s()) / float(secs)
	assert_almost_eq(net, calc, 0.02, "zmierzony odplyw netto %.3f s/s = wzor" % net)
	assert_gt(net, 0.0)


## Q-196 / P-068 A: drugi mod wezla (`extra`) ma wlasny wiersz TOTAL (total_preview.extra_totals) i sume
## w upgrade_installed.extra_totals – UI pokazuje oba limity bez liczenia (F9).
func test_extra_totals_preview_and_event() -> void:
	_rich()
	var d := UpgradeTreeSystem.def_of(&"drive_tm_0")
	var saved := d.extra.duplicate(true)
	d.extra = [{"stat": "kill_bonus_cap_s_per_min", "op": "add", "value": 15.0, "shown": 15.0,
		"unit": "s"}] as Array[Dictionary]
	var pv := Run.upgrades.total_preview(&"drive_tm_0")
	var rows: Array = pv["extra_totals"]
	assert_eq(rows.size(), 1)
	assert_eq(str(rows[0]["stat"]), "kill_bonus_cap_s_per_min")
	assert_eq(str(rows[0]["unit"]), "s")
	assert_almost_eq(float(rows[0]["shown_from"]), 0.0, 0.0001)
	assert_almost_eq(float(rows[0]["shown_to"]), 15.0, 0.0001, "TOTAL · KILL CAP +0 → +15")
	assert_true(bool(_buy("drive_tm_0")["ok"]))
	var p: Dictionary = rec.call(&"of", "upgrade_installed").back()
	var ex: Array = p["extra_totals"]
	assert_eq(ex.size(), 1)
	assert_almost_eq(float(ex[0]["total"]), 15.0, 0.0001)
	assert_almost_eq(float(ex[0]["stat_value"]), Hourglass.kill_cap_s(), 0.0001)
	d.extra = saved
	assert_eq(Run.upgrades.total_preview(&"drive_bs_0")["extra_totals"], [], "wezel bez extra – pusta lista")


# --- D269: wezly planowane, styl, active/counter ---------------------------------------------------------------

## Wezel [N] osiagalny: widoczny (akcja na liscie), niekupowalny (why planned), decide -> not_available.
func test_planned_node_visible_not_buyable() -> void:
	_rich()
	assert_eq(Run.upgrades.state(&"hook_dr_1"), UpgradeTreeSystem.STATE_LOCKED, "bez poprzednika – zablokowany")
	assert_true(_action("hook_dr_1").is_empty())
	assert_true(bool(_buy("hook_dr_0")["ok"]))
	var d := UpgradeTreeSystem.def_of(&"hook_dr_1")
	assert_true(d.planned)
	assert_eq(Run.upgrades.state(&"hook_dr_1"), UpgradeTreeSystem.STATE_PLANNED)
	var a := _action("hook_dr_1")
	assert_false(a.is_empty(), "planowany jest na liscie akcji (widoczny)")
	assert_false(a["enabled"])
	assert_eq(a["why_disabled"], UpgradeTreeSystem.WHY_PLANNED)
	assert_eq(Run.upgrades.can_buy(&"hook_dr_1")["why"], UpgradeTreeSystem.WHY_PLANNED)
	assert_eq(_buy("hook_dr_1")["reason"], "not_available")
	assert_false(Run.upgrades.is_installed(&"hook_dr_1"))
	assert_eq(a["preview"]["state"], "planned")
	assert_true(bool(a["preview"]["planned"]))
	assert_eq(a["preview"]["style"], String(d.style))


## Planowany nie blokuje toru: nastepny wezel otwiera sie przez niego (rura i requires_all).
func test_planned_does_not_block_lane() -> void:
	_rich()
	assert_eq(Run.upgrades.state(&"hook_dr_2"), UpgradeTreeSystem.STATE_LOCKED)
	assert_true(bool(_buy("hook_dr_0")["ok"]))
	assert_eq(Run.upgrades.state(&"hook_dr_2"), UpgradeTreeSystem.STATE_AVAILABLE, "przez planowany dr_1")
	assert_true(bool(_buy("hook_dr_2")["ok"]))
	# Tor srodkowy DRIVE: tm_1 i tm_2 planowane; tm_2 (requires_all) – boki bs_2 i hp_2 + planowany tm_1.
	for n: String in ["drive_tm_0", "drive_bs_0", "drive_bs_1", "drive_bs_2", "drive_hp_0", "drive_hp_1"]:
		assert_true(bool(_buy(n)["ok"]), n)
	assert_eq(Run.upgrades.state(&"drive_tm_1"), UpgradeTreeSystem.STATE_PLANNED)
	assert_eq(Run.upgrades.state(&"drive_tm_2"), UpgradeTreeSystem.STATE_LOCKED, "brak boku hp_2")
	assert_eq(Run.upgrades.state(&"drive_tm_3"), UpgradeTreeSystem.STATE_LOCKED)
	assert_true(bool(_buy("drive_hp_2")["ok"]))
	assert_eq(Run.upgrades.state(&"drive_tm_2"), UpgradeTreeSystem.STATE_PLANNED, "requires_all z planowanym tm_1")
	assert_eq(Run.upgrades.state(&"drive_tm_3"), UpgradeTreeSystem.STATE_AVAILABLE, "przez planowany tm_2")
	var req: Array = Run.upgrades.node_json(UpgradeTreeSystem.def_of(&"drive_tm_2"))["requirements"]
	assert_true(req.any(func(r: Dictionary) -> bool: return r["id"] == "drive_tm_1" and bool(r["planned"])))


## Snapshot: nodes[] ma style, planned, active, counter (D269 N12 – etap 1: active = zainstalowany, counter -1).
func test_snapshot_active_counter_style() -> void:
	_rich()
	assert_true(bool(_buy("spring_bl_0")["ok"]))
	var rows := {}
	for r: Dictionary in GameAPI.snapshot()["run"]["upgrades"]["nodes"]:
		rows[r["id"]] = r
	for key: String in ["style", "planned", "active", "counter"]:
		assert_true((rows["spring_bl_0"] as Dictionary).has(key), "nodes[] ma %s" % key)
	assert_true(bool(rows["spring_bl_0"]["active"]))
	assert_eq(int(rows["spring_bl_0"]["counter"]), UpgradeTreeSystem.NO_COUNTER)
	assert_eq(rows["spring_bl_0"]["style"], "flat")
	assert_false(bool(rows["spring_bl_1"]["active"]), "niezainstalowany – nieaktywny")
	assert_false(bool(rows["hub"]["active"]))
	assert_true(bool(rows["hook_sz_1"]["planned"]))
	assert_eq(rows["hook_sz_1"]["style"], "cond")
	assert_eq(rows["spring_keystone"]["style"], "keystone")
	var j := Run.upgrades.node_json(UpgradeTreeSystem.def_of(&"spring_bl_0"))
	assert_true(bool(j["active"]))
	assert_eq(int(j["counter"]), -1)


## _validate: kupowalny tylko z efektami implemented; planowany – typy z katalogu (planned dozwolony); styl zgodny
## z rodzajem; waluta per wezel.
func test_validate_planned_and_style() -> void:
	var d := MachineNodeDef.new()
	d.id = &"x"
	d.branch = &"drive"
	d.lane = 0
	d.ring = 0
	d.rank = 1
	d.style = &"cond"
	d.currency = &"blood"
	d.cost_blood = 10
	d.neighbors = [&"hub"] as Array[StringName]
	d.name_key = "X"
	d.effects = [{"type": "cond_stat_mod", "stat": "machine_cycle_mult", "op": "mult", "value": 0.9,
		"cond": {"kind": "rings_waiting_min", "min": 3}}] as Array[Dictionary]
	assert_true(Array(d._validate()).any(func(m: String) -> bool: return m.contains("kupowalny wezel z efektem")),
		"efekt planned w kupowalnym – blad")
	d.planned = true
	assert_eq(Array(d._validate()), [], "planowany z efektem planned – OK")
	d.effects = [{"type": "no_such_effect"}] as Array[Dictionary]
	assert_true(Array(d._validate()).any(func(m: String) -> bool: return m.contains("spoza effects_catalog")))
	d.effects = [{"type": "event_hook", "event": "choir_joined", "effect": {"type": "alembic_progress_add_s",
		"value": 20}}] as Array[Dictionary]
	assert_eq(Array(d._validate()), [], "zagniezdzony planned w planowanym – OK")
	d.planned = false
	assert_false(Array(d._validate()).is_empty(), "zagniezdzony planned w kupowalnym – blad")
	d.effects = [] as Array[Dictionary]
	d.stat = &"machine_cycle_mult"
	d.op = &"mult"
	d.value = 0.95
	assert_eq(Array(d._validate()), [])
	d.style = &"keystone"
	assert_true(Array(d._validate()).any(func(m: String) -> bool: return m.contains("style")), "normal ze stylem keystone")
	d.style = &"flaw"
	d.currency = &"souls"
	assert_true(Array(d._validate()).any(func(m: String) -> bool: return m.contains("currency")), "cena w innej walucie")
