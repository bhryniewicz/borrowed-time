extends GutTest
# Reguly szczegolne M5 (§12): Sloj Krwi (3 wyniki, odbicie −0:15 z progiem), Cewka Losu (role), Klatka Wstydu (piasek
# −20% przez 10 s, odswiezanie), Komora Oddechu (Ocalony), Grzech (Zelazna Panna / Pycha, Obroza / Lenistwo),
# slot krysztalu tylko tier II+, Kwarc w Zelaznej Pannie. Liczby z danych.

const Recorder := preload("res://tests/fixtures/event_recorder.gd")

var rec: RefCounted = null


func before_each() -> void:
	EventBus.disable_log()
	GameAPI.max_ticks = 0
	Meta.reset()
	GameAPI.start_life({"seed": 71})
	Hourglass.add_sand(DB.balance.s_to_ticks(600.0), &"test")
	Run.slots_total = 15


func after_each() -> void:
	if rec != null:
		rec.call(&"stop")
		rec = null
	GameAPI.end_life(&"test")
	DB.reset_overrides()


func _b(path: String) -> float:
	return float(DB.balance.get_value(path, 0.0))


func _v(weight: StringName = &"medium") -> VictimSystem.VictimInst:
	return Run.victims.make_victim(weight, &"plain")


func _run(m: MachineSystem.MachineInst, n: int) -> void:
	for i in n:
		Run.machines.place_victim(m, _v())
	GameAPI.advance(m.work_total_ticks + 1)


func test_blood_jar_three_outcomes_sum_100() -> void:
	var m := Run.machines.build(&"blood_jar", true)
	var pv := Run.resolve.preview(m, _v())
	assert_almost_eq(float(pv["p_survive"]), 0.40, 0.0001)
	assert_almost_eq(float(pv["p_backfire"]), _b("resolve.jar_backfire_pct") / 100.0, 0.0001)
	assert_almost_eq(float(pv["p_die"]), 0.45, 0.0001)
	assert_almost_eq(float(pv["p_survive"]) + float(pv["p_backfire"]) + float(pv["p_die"]), 1.0, 0.0001)
	assert_almost_eq(float(Run.machines.to_json()[1]["p_backfire"]), 0.15, 0.0001, "snapshot Maszyny")


# Q-112: p_die w snapshocie Maszyny = p_die z preview (ta sama funkcja), suma trzech wynikow = 1.
func test_blood_jar_snapshot_p_die_matches_preview() -> void:
	var m := Run.machines.build(&"blood_jar", true)
	var pv := Run.resolve.preview(m, _v())
	var snap: Dictionary = {}
	for d: Dictionary in Run.machines.to_json():
		if d["id"] == m.id:
			snap = d
	assert_true(snap.has("p_die"), "machines[].p_die")
	assert_almost_eq(float(snap["p_die"]), float(pv["p_die"]), 0.0001)
	assert_almost_eq(float(snap["p_survive"]) + float(snap["p_backfire"]) + float(snap["p_die"]), 1.0, 0.0001)
	DB.balance.override("resolve.jar_backfire_pct", 100)
	snap = Run.machines.to_json().filter(func(d: Dictionary) -> bool: return d["id"] == m.id)[0]
	assert_almost_eq(float(snap["p_die"]), 0.0, 0.0001, "odbicie bierze cala reszte")
	var plain := Run.machines.build(&"glass_walk", true)
	for d: Dictionary in Run.machines.to_json():
		if d["id"] == plain.id:
			assert_false(d.has("p_die"), "Proba z dwoma wynikami bez p_die")


func test_blood_jar_backfire_removes_15s() -> void:
	DB.balance.override("resolve.jar_backfire_pct", 100)
	var m := Run.machines.build(&"blood_jar", true)
	rec = Recorder.new(["machine_backfired", "trial_resolved"])
	var tries := 0
	while rec.call(&"count", "machine_backfired") == 0 and tries < 20:
		var s0 := Hourglass.sand_ticks
		_run(m, 2)
		tries += 1
		GameAPI.advance(DB.balance.s_to_ticks(2.0))
		if rec.call(&"count", "machine_backfired") > 0:
			var p: Dictionary = rec.call(&"of", "machine_backfired")[0]
			assert_almost_eq(float(p["removed_s"]), _b("resolve.jar_backfire_s"), 0.06)
			assert_lt(Hourglass.sand_ticks, s0)
	assert_gt(rec.call(&"count", "machine_backfired"), 0)
	var outs: Array = rec.call(&"of", "trial_resolved").map(func(x: Dictionary) -> String: return x["outcome"])
	assert_false(outs.has("died"), "przy 100 pkt odbicia cala pula smierci to odbicie")


func test_blood_jar_backfire_does_not_kill() -> void:
	DB.balance.override("resolve.jar_backfire_pct", 100)
	var m := Run.machines.build(&"blood_jar", true)
	Hourglass.remove_sand(Hourglass.sand_ticks - DB.balance.s_to_ticks(30.0), &"test")
	rec = Recorder.new(["machine_backfired"])
	Hourglass.stop_for_ticks(DB.balance.s_to_ticks(200.0))
	for i in 10:
		_run(m, 2)
		GameAPI.advance(DB.balance.s_to_ticks(2.0))
	assert_gt(rec.call(&"count", "machine_backfired"), 0)
	assert_gte(Hourglass.sand_ticks, DB.balance.s_to_ticks(Run.effects.stat(&"curse_floor_s")), "prog jak Onyks (D83)")
	assert_true(Run.is_alive)


func test_coil_first_dies_second_lives() -> void:
	var m := Run.machines.build(&"coil_of_fate", true)
	rec = Recorder.new(["trial_resolved"])
	_run(m, 3)
	var t: Array[Dictionary] = rec.call(&"of", "trial_resolved")
	assert_eq(t.size(), 3)
	assert_eq([t[0]["role"], t[1]["role"], t[2]["role"]], ["die", "live", "roll"])
	assert_eq([t[0]["outcome"], t[1]["outcome"]], ["died", "survived"])


func test_coil_two_victims() -> void:
	var m := Run.machines.build(&"coil_of_fate", true)
	rec = Recorder.new(["trial_resolved"])
	Run.machines.place_victim(m, _v())
	Run.machines.place_victim(m, _v())
	GameAPI.advance(DB.balance.s_to_ticks(_b("machines.series_wait_s")) + m.work_total_ticks + 400)
	var t: Array[Dictionary] = rec.call(&"of", "trial_resolved")
	assert_eq([t[0]["role"], t[1]["role"]], ["die", "roll"], "ROBOCZE: przy 2 – pierwsza ginie, druga los")


func test_coil_preview_role() -> void:
	var m := Run.machines.build(&"coil_of_fate", true)
	assert_eq(Run.resolve.preview(m, _v())["role"], "die")
	assert_almost_eq(float(Run.resolve.preview(m, _v())["p_survive"]), 0.0, 0.0001)
	Run.machines.place_victim(m, _v())
	assert_almost_eq(float(Run.resolve.preview(m, _v())["p_survive"]), 1.0, 0.0001)
	Run.machines.place_victim(m, _v())
	assert_almost_eq(float(Run.resolve.preview(m, _v())["p_survive"]), Run.resolve.trial_chance(m, null), 0.0001)


func test_cage_slow_10s_refresh() -> void:
	var m := Run.machines.build(&"cage_of_shame", true)
	var base := Run.effects.stat(&"sand_rate_mult")
	_run(m, 2)
	assert_almost_eq(Run.effects.stat(&"sand_rate_mult"), base * _b("resolve.cage_slow_mult"), 0.0001)
	var chips: Array = Run.effects.active_chips().filter(func(c: Dictionary) -> bool: return c["id"] == "slow_sand")
	assert_eq(chips.size(), 1, "zeton SLOW SAND")
	assert_almost_eq(float(chips[0]["remaining_s"]), _b("resolve.cage_slow_s"), 0.06)
	GameAPI.advance(DB.balance.s_to_ticks(2.0))
	_run(m, 2)
	var n := Run.effects.layer.mods.filter(func(x: Dictionary) -> bool:
		return String(x["source"]) == "machine:cage_of_shame").size()
	assert_eq(n, 1, "to samo zrodlo odswieza (E6)")
	GameAPI.advance(DB.balance.s_to_ticks(_b("resolve.cage_slow_s")) + 2)
	assert_almost_eq(Run.effects.stat(&"sand_rate_mult"), base, 0.0001, "po 10 s wraca")


func test_breath_chamber_survivor_pts() -> void:
	var m := Run.machines.build(&"breath_chamber", true)
	rec = Recorder.new(["survivor_appeared", "victim_spared"])
	DB.balance.override("resolve.breath_survivor_pts", 0)
	_run(m, 3)
	assert_eq(rec.call(&"count", "victim_spared"), 3)
	assert_eq(rec.call(&"count", "survivor_appeared"), 0, "0 pkt – brak Ocalonych")
	DB.balance.override("resolve.breath_survivor_pts", 90)
	for i in 5:
		GameAPI.advance(DB.balance.s_to_ticks(2.0))
		_run(m, 3)
	assert_gt(rec.call(&"count", "survivor_appeared"), 5, "regula czyta resolve.breath_survivor_pts")


## Z09 (D218): Zelazna Panna i Krzeslo Igiel – stala premia +7% do sumy premii (srednia dawnego SIN MATCH), dla
## kazdej ofiary; bez pola sin_match.
func test_iron_maiden_flat_bonus() -> void:
	for id: StringName in [&"iron_maiden", &"needle_chair"]:
		var m := Run.machines.build(id, true)
		var def := DB.machine(id) as MachineDef
		assert_almost_eq(def.loot_bonus_pct, 0.5 / 7.0, 0.005, "%s: 0,5 × 1/7" % id)
		var v := _v(&"heavy")
		var pv := Run.resolve.preview(m, v)
		assert_false(pv.has("sin_match"))
		var cur := "blood" if def.family == &"verdict" else "souls"
		var base := v.blood if cur == "blood" else v.souls
		var mult := Run.effects.stat(&"blood_mult_verdict") if cur == "blood" else Run.effects.stat(&"souls_mult_penance")
		assert_eq(int(pv[cur]), ResolveSystem.round_currency(base * def.loot_mult * (1.0 + def.loot_bonus_pct) * mult))


func test_clock_collar_base_43() -> void:
	var m := Run.machines.build(&"clock_collar", true)
	var pv := Run.resolve.preview(m, _v())
	assert_almost_eq(float(pv["p_survive"]), 0.43, 0.0001, "40 + 20/7 ≈ 43 (Z09/D218)")


func test_tier1_no_crystal_slot_release() -> void:
	var start: MachineSystem.MachineInst = Run.machines.instances[0]
	assert_false(bool(DB.balance.get_value("floor.debug_crystal_tier1", true)), "Q-092c")
	assert_eq(Run.machines.crystal_slots(start), 0)
	var im := Run.machines.build(&"iron_maiden", true)
	assert_eq(Run.machines.crystal_slots(im), 1)
	Run.add_crystal(&"quartz", 1, &"test")
	assert_eq(Run.machines.can_insert(start.id, &"quartz")["why"], MachineSystem.WHY_NO_SLOT)


func test_quartz_iron_maiden_cycle_6s() -> void:
	var m := Run.machines.build(&"iron_maiden", true)
	Run.add_crystal(&"quartz", 1, &"test")
	Run.machines.insert_crystal(m.id, &"quartz")
	Run.machines.place_victim(m, _v())
	assert_eq(m.work_total_ticks, DB.balance.s_to_ticks(6.0), "10 s × 0,6")
