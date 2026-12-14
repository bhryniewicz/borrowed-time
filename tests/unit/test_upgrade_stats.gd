extends GutTest
# Premie drzewka Maszyny w systemach (M10 §12, AC 3; id wezlow D269): SHARED BOWL (utrzymanie), DOUBLE ×2, BUILD
# (min 0), czas Proby tylko Proby, ALEMBIC TIME, CRUCIBLE (tabela Alembiku), DRAGNET (co 5. fala), WAVES, BLOOD/SOULS,
# SURVIVOR %/TROPHY % (szanse w podgladzie – F9). Wezly kupowane przez GameAPI.decide(buy_upgrade) – jak gracz i bot;
# oczekiwane wartosci czytane z definicji wezla (tresc tabeli – Projektant).

const Recorder := preload("res://tests/fixtures/event_recorder.gd")

var rec: RefCounted = null


func before_each() -> void:
	EventBus.disable_log()
	GameAPI.max_ticks = 0
	Meta.reset()
	# D255: premie wezlow testowane w dawnym trybie ceny w piasku (ceny w walutach – test_upgrade_tree_currency.gd).
	DB.balance.override("upgrade_tree.price_mode", "formula")
	GameAPI.start_life({"seed": 111})
	Hourglass.add_sand(DB.balance.s_to_ticks(3000.0), &"debug")
	rec = Recorder.new(["cycle_doubled", "wave_fell", "currency_changed"])


func after_each() -> void:
	rec.call(&"stop")
	GameAPI.end_life(&"test")
	Hourglass.reset()
	DB.reset_overrides()


func _buy(node: String) -> void:
	assert_true(bool(GameAPI.decide({"id": "buy_upgrade", "params": {"node": node}})["ok"]), "zakup %s" % node)


func _node_effect(stat: String, op: String, value: float, node: String) -> void:
	Run.effects.apply_effect({"type": "upgrade_stat_mod", "stat": stat, "op": op, "value": value},
		StringName("node:%s" % node))


func _cycle(m: MachineSystem.MachineInst, weight: StringName) -> Dictionary:
	m.victims.append(Run.victims.make_victim(weight, &"plain"))
	var out: Array = Run.resolve.resolve(m)
	m.victims.clear()
	return out[0]


## SHARED BOWL (drive_hp_2): mody glowny + extra – utrzymanie obu klas pomocnikow × value (D269).
func test_shared_bowl_upkeep_node() -> void:
	for n: String in ["drive_hp_0", "drive_hp_1"]:
		_buy(n)
	var d := UpgradeTreeSystem.def_of(&"drive_hp_2")
	var mods := d.mods()
	var before := {}
	for m in mods:
		before[m["stat"]] = Run.effects.stat(StringName(str(m["stat"])))
	_buy("drive_hp_2")
	for m in mods:
		var st := StringName(str(m["stat"]))
		assert_almost_eq(Run.effects.stat(st), float(before[m["stat"]]) * float(m["value"]), 0.0001, String(st))


func test_cycle_double_x2() -> void:
	var m := Run.machines.build(&"sand_cage", true)
	var base: Dictionary = _cycle(m, &"heavy")
	assert_false(base.has("doubled"), "bez DOUBLE – bez rzutu")
	Run.effects.add_mod(&"double_cycle_chance_pct", &"add", 1.0, &"node:test")
	assert_almost_eq(Run.effects.stat(&"double_cycle_chance_pct"), 0.15, 0.0001, "max z rejestru")
	var doubled := {}
	var gained := 0
	for i in 200:
		var b := Run.blood
		var o := _cycle(m, &"heavy")
		if o.has("doubled"):
			doubled = o
			gained = Run.blood - b
			break
	assert_false(doubled.is_empty(), "przy 15% DOUBLE w 200 cyklach")
	var ev: Dictionary = rec.call(&"of", "cycle_doubled")[0]
	assert_gt(int(ev["blood"]), 0)
	assert_eq(int(doubled["blood"]), int(ev["blood"]) * 2, "łup ofiary ×2 (Passa w cenie)")
	assert_eq(gained, int(ev["blood"]) * 2, "łup ×2 trafia do Krwi")
	assert_eq(ev["family"], "verdict")
	assert_true(rec.call(&"of", "currency_changed").any(func(p: Dictionary) -> bool: return p["source"] == "double"))
	assert_almost_eq(float(Run.resolve.preview(m, Run.victims.make_victim(&"heavy", &"plain"))["double_chance"]),
		0.15, 0.0001, "preview pokazuje szanse (F9)")


func test_double_zero_does_not_roll() -> void:
	var m := Run.machines.build(&"sand_cage", true)
	var st := Rng.stream(&"upgrade").state
	for i in 20:
		_cycle(m, &"heavy")
	assert_eq(Rng.stream(&"upgrade").state, st, "szansa 0 – strumien upgrade stoi")


func test_build_cost_sand_add_floor_0() -> void:
	var def := DB.machine(&"sand_cage") as MachineDef
	var base := float(Run.machines.build_cost(def)["sand_s"])
	_buy("drive_bs_0")
	var lever := UpgradeTreeSystem.def_of(&"drive_bs_0")
	assert_eq(lever.stat, &"build_cost_sand_add_s")
	assert_almost_eq(float(Run.machines.build_cost(def)["sand_s"]), maxf(0.0, base + lever.value), 0.0001,
		"STURDY LEVER (wartosc z danych)")
	for x in GameAPI.available_actions():
		if x["id"] == &"build_machine":
			var d := DB.machine(StringName(str(x["params"]["machine"]))) as MachineDef
			assert_almost_eq(float(x["cost"]["sand_s"]), float(Run.machines.build_cost(d)["sand_s"]), 0.0001,
				"koszt w akcji = build_cost (%s)" % d.id)
	_node_effect("build_cost_sand_add_s", "add", -1000.0, "test")
	assert_almost_eq(float(Run.machines.build_cost(def)["sand_s"]), 0.0, 0.0001, "nie mniej niz 0")


func test_trial_time_only_trials() -> void:
	var tr := Run.machines.build(&"key_chest", true)
	var vd := Run.machines.build(&"sand_cage", true)
	var t0 := Run.machines.work_ticks(tr)
	var v0 := Run.machines.work_ticks(vd)
	# D269: tor TRIAL TIME usuniety z drzewka – stat machine_cycle_mult_trial nadal dziala (zrodlo node:).
	_node_effect("machine_cycle_mult_trial", "mult", 0.98, "test")
	assert_eq(Run.machines.work_ticks(tr), maxi(1, DB.balance.s_to_ticks(DB.balance.ticks_to_s(t0) * 0.98)),
		"czas Proby −2%")
	assert_eq(Run.machines.work_ticks(vd), v0, "Wyrok bez zmian")
	_buy("drive_tm_0")
	assert_lt(Run.machines.work_ticks(vd), v0, "SPEED skraca wszystkie")


func test_alembic_time_mult() -> void:
	var t0 := Run.survivors.alembic_ticks()
	_buy("floor_ch_0")
	var v := UpgradeTreeSystem.def_of(&"floor_ch_0").value
	assert_eq(Run.survivors.alembic_ticks(), DB.balance.s_to_ticks(DB.balance.ticks_to_s(t0) * v), "CAULDRON (dane)")


func test_crystal_find_shifts_table() -> void:
	var common := DB.alembic_weights(&"common")
	var special := DB.alembic_weights(&"special")
	assert_eq(Run.survivors.alembic_weights(&"common"), common, "bez CRUCIBLE – tabela z danych")
	_node_effect("crystal_find_mult", "add", 1.0, "floor_keystone")
	var w := Run.survivors.alembic_weights(&"common")
	var pts := float(DB.balance.get_value("survivors.crystal_find_shift_pts", 0.0))
	assert_almost_eq(float(w["souls_x3"]), float(common["souls_x3"]) - pts, 0.0001)
	assert_almost_eq(float(w["quartz"]), float(common["quartz"]) + pts / 2.0, 0.0001)
	assert_almost_eq(float(w["garnet"]), float(common["garnet"]) + pts / 2.0, 0.0001)
	assert_almost_eq(float(w["onyx"]), float(common["onyx"]), 0.0001)
	var total := 0.0
	for k: Variant in w:
		total += float(w[k])
	assert_almost_eq(total, 100.0, 0.0001, "suma wag bez zmian")
	assert_eq(Run.survivors.alembic_weights(&"special"), special, "bez souls_x3 – bez zmian")
	assert_eq(Run.survivors.alembic_json()["tables"]["common"], w, "UI czyta przesunieta tabele")


func test_dragnet_every_5th_wave() -> void:
	var ws := Run.chute.wave_size()
	_node_effect("wave_size_every_nth", "set", 5.0, "hook_keystone")
	var mult := float(DB.balance.get_value("chute.dragnet_wave_mult", 1.0))
	assert_eq(Run.chute.wave_size_for(4), ws)
	assert_eq(Run.chute.wave_size_for(5), roundi(ws * mult), "co 5. fala podwojna")
	assert_eq(Run.chute.wave_size_for(10), roundi(ws * mult))
	rec.call(&"clear")
	for i in 5:
		Run.chute.spawn_wave()
	var falls: Array = rec.call(&"of", "wave_fell")
	# D204: n = ofiary, ktore spadly na pierscienie, lost = przepadle – razem rozmiar fali
	assert_eq(int(falls[3]["n"]) + int(falls[3]["lost"]), ws)
	assert_eq(int(falls[4]["n"]) + int(falls[4]["lost"]), roundi(ws * mult))
	# Q-196: DRAGNET wprost w wave_fell (dragnet: bool, wave: numer fali).
	assert_false(bool(falls[3]["dragnet"]), "fala 4 zwykla")
	assert_true(bool(falls[4]["dragnet"]), "fala 5 DRAGNET")
	assert_eq(int(falls[4]["wave"]), Run.chute.waves)
	assert_eq(int(Run.chute.to_json()["dragnet_every"]), 5)


## D220 (Q-268): GOLD CHAIN (hook_dr_0) zamiast +1 pierscienia – rare_pct_add, od razu; pierscienie bez zmian.
func test_gold_chain_rare_pct_live() -> void:
	var n := Run.chute.rings.size()
	var r0 := Run.victims.rare_share()
	_buy("hook_dr_0")
	assert_gt(Run.victims.rare_share(), r0, "wiecej rzadkich")
	assert_eq(Run.chute.rings.size(), n, "Maszyny nie dodaja pierscieni (D207/D220)")


func test_waves_shorten_interval() -> void:
	var s0 := Run.chute.interval_s()
	_buy("hook_wv_0")
	assert_almost_eq(Run.chute.interval_s(), s0 * UpgradeTreeSystem.def_of(&"hook_wv_0").value, 0.0001, "LURE LAMP")


func test_blood_and_souls_mult_loot() -> void:
	var vm := Run.machines.build(&"sand_cage", true)
	var pm := Run.machines.build(&"glass_walk", true)
	var b0 := int(_cycle(vm, &"heavy")["blood"])
	var s0 := int(_cycle(pm, &"light")["souls"])
	var bl := UpgradeTreeSystem.def_of(&"spring_bl_0")
	var bl_v := bl.value
	bl.value = 2.0
	var so := UpgradeTreeSystem.def_of(&"spring_so_0")
	var so_v := so.value
	so.value = 2.0
	_buy("spring_bl_0")
	_buy("spring_so_0")
	bl.value = bl_v
	so.value = so_v
	assert_eq(int(_cycle(vm, &"heavy")["blood"]), ResolveSystem.round_currency(b0 * 2.0), "BLOOD mnozy lup")
	assert_eq(int(_cycle(pm, &"light")["souls"]), ResolveSystem.round_currency(s0 * 2.0), "SOULS mnozy lup")


func test_survivor_and_trophy_chance_shown() -> void:
	var vm := Run.machines.build(&"sand_cage", true)
	var pm := Run.machines.build(&"glass_walk", true)
	var v := Run.victims.make_victim(&"heavy", &"plain")
	var t0 := float(Run.resolve.preview(vm, v)["trophy_chance"])
	var s0 := float(Run.resolve.preview(pm, v)["survivor_chance"])
	_buy("floor_hk_0")
	_buy("spring_so_0")
	_buy("spring_so_1")
	var tp := UpgradeTreeSystem.def_of(&"floor_hk_0").value / 100.0
	var sp := UpgradeTreeSystem.def_of(&"spring_so_1").value / 100.0
	assert_almost_eq(float(Run.resolve.preview(vm, v)["trophy_chance"]), t0 + tp, 0.0001, "MEAT HOOK +pkt")
	assert_almost_eq(float(Run.resolve.preview(pm, v)["survivor_chance"]), s0 + sp, 0.0001, "HALO +pkt")
	var js: Array = Run.machines.to_json()
	var pj: Dictionary = js.filter(func(x: Dictionary) -> bool: return int(x["id"]) == pm.id)[0]
	assert_almost_eq(float(pj["survivor_chance"]), s0 + sp, 0.0001, "popup Maszyny (snapshot machines[])")
