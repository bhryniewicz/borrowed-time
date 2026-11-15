extends GutTest
# UpgradeTreeSystem (M10 §12): 70 wezlow + hub, ceny wykladnicze z danych, dostepnosc po rurach (sasiedzi,
# poprzeczne co 2 pierscienie, keystone po koncu toru), zakup za piasek przez GameAPI, sumy, reset po smierci,
# perki Drzewa Blizn bez wplywu, pauza ekranu, samouczek, generator bez diffu, D145 (limity C3 i Okupu na zywo).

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
	assert_eq(int(snap["total"]), 70)
	assert_eq(snap["totals"], {})


func test_70_nodes_plus_hub() -> void:
	var defs := UpgradeTreeSystem.all_defs()
	assert_eq(defs.size(), 71)
	var per := {}
	var kinds := {}
	for d in defs:
		per[String(d.branch)] = int(per.get(String(d.branch), 0)) + 1
		kinds[String(d.kind)] = int(kinds.get(String(d.kind), 0)) + 1
	assert_eq(per, {"": 1, "drive": 22, "spring": 22, "hook": 13, "floor": 13}, "proporcje 22/22/13/13 (D3)")
	assert_eq(kinds, {"hub": 1, "normal": 64, "notable": 2, "keystone": 4})
	assert_eq(UpgradeTreeSystem.node_count(), 70)
	assert_eq(DB.validate().filter(func(m: String) -> bool: return m.begins_with("upgrade_nodes")), [])


func test_costs_exponential_rounded_5() -> void:
	var want: Array = (_b("upgrade_tree.cost_7") as Array).map(func(x: Variant) -> int: return int(x))
	assert_eq(want, [10, 15, 25, 40, 65, 105, 170], "D3 · ROBOCZE")
	for k in want.size():
		assert_eq(UpgradeTreeSystem.ring_price(k), int(want[k]), "k=%d" % k)
	assert_eq(UpgradeTreeSystem.price(&"drive_notable"), 120)
	assert_eq(UpgradeTreeSystem.price(&"hook_keystone"), 300)
	assert_eq(UpgradeTreeSystem.price(&"hook_wv_3"), 40)
	var total := 0
	for d in UpgradeTreeSystem.all_defs():
		total += UpgradeTreeSystem.price(d.id)
	assert_eq(total, 4480, "cale drzewko 4480 s (perki/02 §2.1)")
	DB.balance.override("upgrade_tree.cost_growth", 1.4)
	assert_eq(UpgradeTreeSystem.ring_price(6), roundi(10 * pow(1.4, 6) / 5.0) * 5, "--override cost_growth dziala")


func test_any_neighbor_unlocks() -> void:
	_rich()
	assert_eq(Run.upgrades.state(&"drive_sp_0"), UpgradeTreeSystem.STATE_AVAILABLE, "k=0 sasiaduje z hubem")
	assert_eq(Run.upgrades.state(&"drive_sp_1"), UpgradeTreeSystem.STATE_LOCKED)
	assert_true(bool(_buy("drive_sp_0")["ok"]))
	assert_eq(Run.upgrades.state(&"drive_sp_1"), UpgradeTreeSystem.STATE_AVAILABLE)
	assert_true(_action("drive_sp_1")["enabled"])
	assert_true(_action("drive_sp_2").is_empty(), "zablokowane nie sa na liscie akcji")


func test_cross_pipes_only_even_rings() -> void:
	var sp1 := UpgradeTreeSystem.def_of(&"drive_sp_1")
	assert_false(sp1.neighbors.has(&"drive_hs_1"))
	assert_false(sp1.neighbors.has(&"drive_dc_1"))
	var sp2 := UpgradeTreeSystem.def_of(&"drive_sp_2")
	assert_true(sp2.neighbors.has(&"drive_hs_2") and sp2.neighbors.has(&"drive_dc_2"), "k=2 – rury poprzeczne")
	assert_false(UpgradeTreeSystem.def_of(&"drive_hs_2").neighbors.has(&"drive_dc_2"), "tylko sasiednie tory")
	assert_true(UpgradeTreeSystem.def_of(&"hook_so_2").neighbors.has(&"hook_wv_2"))
	# Feedback 14.11 (Z1): rura poprzeczna bok -> srodek jednokierunkowa; dawna regula v2 – join_rule any_neighbor.
	assert_true(UpgradeTreeSystem.def_of(&"drive_hs_2").one_way_to.has(&"drive_sp_2"))
	_rich()
	DB.balance.override("upgrade_tree.join_rule", "any_neighbor")
	for n in ["drive_sp_0", "drive_sp_1", "drive_sp_2"]:
		assert_true(bool(_buy(n)["ok"]), n)
	assert_eq(Run.upgrades.state(&"drive_hs_2"), UpgradeTreeSystem.STATE_AVAILABLE, "v2: poprzecznie z sp_2")
	assert_eq(Run.upgrades.state(&"drive_hs_1"), UpgradeTreeSystem.STATE_LOCKED, "k=1 bez rury poprzecznej")
	DB.balance.override("upgrade_tree.join_rule", "requires_all")
	assert_eq(Run.upgrades.state(&"drive_hs_2"), UpgradeTreeSystem.STATE_LOCKED, "Z1: ze srodka nie w bok")


func test_keystone_requires_lane_end() -> void:
	_rich(5000.0)
	for n: String in ["hook_rg_0", "hook_rg_1", "hook_rg_2", "hook_rc_3"]:
		assert_true(bool(_buy(n)["ok"]), "tor boczny %s (Z1: srodkowy wymaga bokow)" % n)
	assert_eq(Run.upgrades.state(&"hook_keystone"), UpgradeTreeSystem.STATE_AVAILABLE, "any_lane_end (v2)")
	DB.balance.override("upgrade_tree.keystone_requires", "all_lane_ends")
	assert_eq(Run.upgrades.state(&"hook_keystone"), UpgradeTreeSystem.STATE_LOCKED, "A/B: wszystkie konce torow")
	DB.balance.override("upgrade_tree.keystone_requires", "any_lane_end")
	assert_eq(UpgradeTreeSystem.def_of(&"drive_keystone").neighbors.size(), 3)
	assert_eq(Run.upgrades.state(&"drive_keystone"), UpgradeTreeSystem.STATE_LOCKED)
	var r := _buy("hook_keystone")
	assert_true(bool(r["ok"]))
	assert_eq(rec.call(&"of", "upgrade_installed").back()["kind"], "keystone")
	assert_eq(int(GameAPI.snapshot()["run"]["upgrades"]["keystones"]), 1)


func test_buy_costs_sand_and_applies_stat() -> void:
	var s := Run.sand_ticks
	var r := _buy("drive_sp_0")
	assert_true(bool(r["ok"]))
	assert_eq(s - Run.sand_ticks, DB.balance.s_to_ticks(10.0), "10 s piasku od razu")
	assert_eq(str(rec.call(&"of", "sand_removed").back()["source"]), "upgrade")
	assert_almost_eq(Run.effects.stat(&"machine_cycle_mult"), 0.98, 0.0001, "SPEED −2%")
	var p: Dictionary = rec.call(&"of", "upgrade_installed")[0]
	for key: String in ["id", "cost", "stat", "value", "total", "kind", "branch", "lane", "ring", "rank", "shown",
			"unit", "installed", "spent_s", "sand_s", "life_time_s"]:
		assert_true(p.has(key), "upgrade_installed ma %s" % key)
	assert_eq(p["id"], "drive_sp_0")
	assert_eq(int(p["cost"]), 10)
	assert_eq(p["stat"], "machine_cycle_mult")
	assert_almost_eq(float(p["total"]), -0.02, 0.0001)
	assert_eq(Run.effects.mods_json().filter(func(m: Dictionary) -> bool:
		return m["source"] == "node:drive_sp_0").size(), 1, "zrodlo node:<id>")


func test_totals_sum() -> void:
	_rich()
	DB.balance.override("upgrade_tree.join_rule", "any_neighbor")  # sumy, nie struktura (Z1 – test_feedback_14_11)
	var pv: Dictionary = Run.upgrades.total_preview(&"drive_sp_0")
	assert_almost_eq(float(pv["shown_from"]), 0.0, 0.0001)
	assert_almost_eq(float(pv["shown_to"]), -2.0, 0.0001, "TOTAL · SPEED 0% → −2%")
	_buy("drive_sp_0")
	_buy("drive_sp_1")
	pv = Run.upgrades.total_preview(&"drive_sp_2")
	assert_almost_eq(float(pv["shown_from"]), -4.0, 0.0001)
	assert_almost_eq(float(pv["shown_to"]), -7.0, 0.0001, "+3 pkt na k=2")
	_buy("drive_hs_0")
	var t: Dictionary = Run.upgrades.totals()
	assert_almost_eq(float(t["machine_cycle_mult"]), -0.04, 0.0001)
	var hs := String(UpgradeTreeSystem.def_of(&"drive_hs_0").get(&"stat"))
	assert_almost_eq(float(t[hs]), 0.03, 0.0001, "HELPER SPEED +3% (stat z danych wezla)")
	assert_eq(GameAPI.snapshot()["run"]["upgrades"]["totals"], t)
	var a := _action("drive_sp_2")
	assert_eq(a["preview"]["total"], pv, "preview akcji = total_preview")


func test_reset_on_new_life() -> void:
	_rich()
	_buy("drive_sp_0")
	_buy("spring_bl_0")
	assert_eq(Run.upgrades.installed.size(), 3)
	var summary := GameAPI.end_life(&"test")
	assert_eq(int(summary["upgrades_bought"]), 2)
	assert_eq(summary["upgrades_installed"], ["drive_sp_0", "spring_bl_0"])
	assert_almost_eq(float(summary["upgrade_sand_spent_s"]), 20.0, 0.001)
	GameAPI.start_life({"seed": 102})
	assert_eq(Run.upgrades.installed, [&"hub"] as Array[StringName], "U1: tylko naped")
	assert_almost_eq(Run.effects.stat(&"machine_cycle_mult"), 1.0, 0.0001)
	assert_almost_eq(Run.effects.stat(&"blood_mult"), 1.0, 0.0001)
	assert_eq(rec.call(&"count", "upgrade_tree_reset"), 1)


func test_cannot_buy_twice() -> void:
	assert_true(bool(_buy("drive_sp_0")["ok"]))
	var r := _buy("drive_sp_0")
	assert_false(bool(r["ok"]))
	assert_eq(r["reason"], "not_available")
	assert_eq(Run.upgrades.can_buy(&"drive_sp_0")["why"], UpgradeTreeSystem.WHY_INSTALLED)
	assert_eq(Run.upgrades.can_buy(&"hub")["why"], UpgradeTreeSystem.WHY_UNKNOWN)


func test_poor_state() -> void:
	Hourglass.remove_sand(Run.sand_ticks - DB.balance.s_to_ticks(10.0), &"debug")
	assert_eq(Run.upgrades.state(&"drive_sp_0"), UpgradeTreeSystem.STATE_POOR, "piasek = cena – zakup by zabil")
	var a := _action("drive_sp_0")
	assert_false(a["enabled"])
	assert_eq(a["why_disabled"], UpgradeTreeSystem.WHY_NO_SAND)
	assert_eq(int(a["cost"]["sand_s"]), 10)
	assert_eq(_buy("drive_sp_0")["reason"], "not_available")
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
	assert_true(bool(_buy("drive_sp_0")["ok"]), "zakup przy otwartym ekranie")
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
	for d in UpgradeTreeSystem.all_defs():
		prices[d.id] = UpgradeTreeSystem.price(d.id)
	GameAPI.end_life(&"test")
	Meta.reset()
	for p: Resource in DB.all(&"perks"):
		Meta.perks_owned.append(p.get(&"id"))
	GameAPI.start_life({"seed": 103})
	assert_eq(Run.upgrades.installed, [&"hub"] as Array[StringName], "perki nie instaluja wezlow")
	for d in UpgradeTreeSystem.all_defs():
		assert_eq(UpgradeTreeSystem.price(d.id), int(prices[d.id]), "%s: cena bez zmian" % d.id)
		if d.ring > 0:
			assert_eq(Run.upgrades.state(d.id), UpgradeTreeSystem.STATE_LOCKED, "%s: dostepnosc bez zmian" % d.id)
	Meta.reset()


func test_path_from_hub() -> void:
	_rich()
	DB.balance.override("upgrade_tree.join_rule", "any_neighbor")  # BFS rur; kierunek Z1 – test_feedback_14_11
	assert_eq(Run.upgrades.path_from_hub(&"drive_sp_0"), [&"hub", &"drive_sp_0"] as Array[StringName])
	_buy("drive_hs_0")
	_buy("drive_hs_1")
	_buy("drive_hs_2")
	_buy("drive_sp_2")
	assert_eq(Run.upgrades.path_from_hub(&"drive_sp_2"),
		[&"hub", &"drive_hs_0", &"drive_hs_1", &"drive_hs_2", &"drive_sp_2"] as Array[StringName],
		"piasek plynie przez zainstalowane (rura poprzeczna k=2)")
	var flow: Dictionary = GameAPI.snapshot()["run"]["upgrades"]["flow"]
	assert_eq(flow["drive_sp_2"], "drive_hs_2")
	assert_eq(Run.upgrades.path_from_hub(&"hook_keystone").size(), 6, "bez zainstalowanych – najkrotsza w grafie")
	assert_eq(Run.upgrades.path_from_hub(&"nope"), [] as Array[StringName])


## D220 (Q-268): wezel hook_rg_0 (GOLD CHAIN) nie dodaje pierscienia – rare_pct_add.
func test_gold_chain_node_no_ring() -> void:
	var before := Run.chute.rings.size()
	var r0 := Run.victims.rare_share()
	assert_true(bool(_buy("hook_rg_0")["ok"]))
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
			if not Run.upgrades.is_installed(n):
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
	var d := UpgradeTreeSystem.def_of(&"drive_sp_0")
	var saved := d.extra.duplicate(true)
	d.extra = [{"stat": "kill_bonus_cap_s_per_min", "op": "add", "value": 15.0, "shown": 15.0,
		"unit": "s"}] as Array[Dictionary]
	var pv := Run.upgrades.total_preview(&"drive_sp_0")
	var rows: Array = pv["extra_totals"]
	assert_eq(rows.size(), 1)
	assert_eq(str(rows[0]["stat"]), "kill_bonus_cap_s_per_min")
	assert_eq(str(rows[0]["unit"]), "s")
	assert_almost_eq(float(rows[0]["shown_from"]), 0.0, 0.0001)
	assert_almost_eq(float(rows[0]["shown_to"]), 15.0, 0.0001, "TOTAL · KILL CAP +0 → +15")
	assert_true(bool(_buy("drive_sp_0")["ok"]))
	var p: Dictionary = rec.call(&"of", "upgrade_installed").back()
	var ex: Array = p["extra_totals"]
	assert_eq(ex.size(), 1)
	assert_almost_eq(float(ex[0]["total"]), 15.0, 0.0001)
	assert_almost_eq(float(ex[0]["stat_value"]), Hourglass.kill_cap_s(), 0.0001)
	d.extra = saved
	assert_eq(Run.upgrades.total_preview(&"drive_sp_1")["extra_totals"], [], "wezel bez extra – pusta lista")
