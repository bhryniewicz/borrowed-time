extends "res://tests/fixtures/legacy_test.gd"
# MachineSystem (M2 §12): budowa, koszt, Gniazda, stany cyklu w tickach, pauza, rozbiorka, bezczynnosc.

const LegacyBalance := preload("res://tests/fixtures/legacy_balance.gd")

const Recorder := preload("res://tests/fixtures/event_recorder.gd")

var rec: RefCounted = null


func before_each() -> void:
	LegacyBalance.apply()  # Z24/Z25/D227 neutralnie – test starej mechaniki
	EventBus.disable_log()
	GameAPI.max_ticks = 0
	Meta.reset()
	GameAPI.start_life({"seed": 11})
	Run.schematics.grant(&"sand_cage", &"debug")  # M5: schemat tier I podarowany (test budowy, nie Stolu)
	Run.schematics.grant(&"glass_walk", &"debug")


func after_each() -> void:
	if rec != null:
		rec.call(&"stop")
		rec = null
	GameAPI.end_life(&"test")
	DB.reset_overrides()


func _fixture_scrap_machine(scrap: int) -> MachineDef:
	var d := MachineDef.new()
	d.id = &"fixture_scrap_cage"
	d.name_key = "MACHINE_SAND_CAGE_NAME"
	d.family = &"verdict"
	d.tier = 1
	d.cost_sand_s = 10.0
	d.cost_scrap = scrap
	d.work_time_s = 6.0
	(DB.defs[&"machines"] as Dictionary)[d.id] = d
	return d


func _medium() -> VictimSystem.VictimInst:
	return Run.victims.make_victim(&"medium", &"plain")


func test_free_start_machine() -> void:
	assert_eq(Run.machines.instances.size(), 1)
	var m: MachineSystem.MachineInst = Run.machines.instances[0]
	assert_eq(m.def_id, &"key_chest")
	assert_true(m.is_free)
	assert_eq(m.cells, [0] as Array[int])
	assert_eq(Run.slots_used, 1)
	assert_eq(Run.slots_total, 4)
	assert_almost_eq(Hourglass.sand_s(), Run.effects.stat(&"start_sand"), 0.001, "Maszyna startowa nic nie kosztuje")


func test_build_costs_sand_and_scrap() -> void:
	var s0 := Run.sand_ticks
	var m := Run.machines.build(&"sand_cage")
	assert_not_null(m)
	assert_eq(s0 - Run.sand_ticks, DB.balance.s_to_ticks(15.0), "Klatka z Piaskiem: 0:15")
	assert_eq(m.cells, [1] as Array[int], "pierwsze wolne miejsce")
	_fixture_scrap_machine(2)
	Run.scrap = 2
	assert_true(Run.machines.can_build(&"fixture_scrap_cage")["ok"])
	Run.machines.build(&"fixture_scrap_cage")
	assert_eq(Run.scrap, 0)
	assert_eq(Run.slots_used, 3)


## Autor 24.12.2026: limit Gniazd wylaczony w danych – budowa ponad slots_total az do pelnej siatki (no_place).
func test_build_over_slot_limit_when_disabled() -> void:
	assert_false(bool(DB.balance.get_value("floor.slots_block", true)), "domyslnie bez limitu Gniazd")
	Hourglass.add_sand(DB.balance.s_to_ticks(3600.0), &"test")
	var grid := Run.floor_sys.size()
	while Run.machines.instances.size() < grid:
		var a := _find_action(&"build_machine", {"machine": "sand_cage"})
		assert_true(a["enabled"], "budowa nr %d" % Run.machines.instances.size())
		if not bool(GameAPI.decide({"id": "build_machine", "params": {"machine": "sand_cage"}})["ok"]):
			fail_test("budowa odrzucona")
			return
	assert_gt(Run.slots_used, Run.slots_total, "ponad dawny limit")
	assert_eq(int(GameAPI.snapshot()["run"]["cellar_panel"]["build"]["slots_free"]), 0, "nigdy ujemne")
	for act: Dictionary in GameAPI.available_actions():
		assert_ne(act["why_disabled"], &"no_slots")
	assert_eq(_find_action(&"build_machine", {"machine": "sand_cage"})["why_disabled"], &"no_place", "pelna siatka")


func test_disabled_limit_still_checks_cost() -> void:
	Run.slots_total = 0
	Hourglass.remove_sand(Run.sand_ticks - DB.balance.s_to_ticks(10.0), &"test")
	assert_eq(Run.machines.can_build(&"sand_cage")["why"], &"no_sand")


func test_build_fails_no_slots() -> void:
	DB.balance.override("floor.slots_block", true)
	for id: StringName in [&"sand_cage", &"glass_walk", &"sand_cage"]:
		assert_true(Run.machines.can_build(id)["ok"])
		Run.machines.build(id)
	assert_eq(Run.slots_used, 4)
	assert_eq(Run.machines.can_build(&"sand_cage")["why"], &"no_slots")
	var a := _find_action(&"build_machine", {"machine": "sand_cage"})
	assert_false(a["enabled"])
	assert_eq(a["why_disabled"], &"no_slots")
	assert_false(GameAPI.decide({"id": "build_machine", "params": {"machine": "sand_cage"}})["ok"])


func test_build_fails_no_scrap_reason() -> void:
	_fixture_scrap_machine(2)
	assert_eq(Run.machines.can_build(&"fixture_scrap_cage")["why"], &"no_scrap")


func test_build_fails_no_sand() -> void:
	Hourglass.remove_sand(Run.sand_ticks - DB.balance.s_to_ticks(10.0), &"test")
	assert_eq(Run.machines.can_build(&"sand_cage")["why"], &"no_sand")


func test_build_action_cost_in_list() -> void:
	var a := _find_action(&"build_machine", {"machine": "glass_walk"})
	assert_almost_eq(float(a["cost"]["sand_s"]), 20.0, 0.001)
	assert_false(a["cost"].has("scrap"), "tier I bez Zlomu (D14)")
	var s0 := Hourglass.sand_s()
	var r := GameAPI.decide({"id": "build_machine", "params": {"machine": "glass_walk"}})
	assert_true(r["ok"])
	assert_almost_eq(Hourglass.sand_s(), s0 - 20.0, 0.001)


func test_fresh_account_life1_zero_scrap_two_tier1_builds_sand_only() -> void:
	# Recenzja M4 uwaga 2 (D14): swieze konto (Meta.reset w before_each), zycie 1 – 0 Zlomu na start,
	# dwie budowy Maszyn tier I przez GameAPI placa wylacznie piaskiem.
	assert_eq(Run.scrap, 0, "0 Zlomu na start swiezego konta")
	for d: MachineDef in DB.all(&"machines"):
		if d.tier == 1:
			assert_eq(d.cost_scrap, 0, "tier I bez Zlomu (D14): %s" % d.id)
	for id: StringName in [&"sand_cage", &"glass_walk"]:
		var a := _find_action(&"build_machine", {"machine": String(id)})
		assert_true(a["enabled"], "budowa %s dostepna bez Zlomu" % id)
		assert_eq(a["cost"].keys(), ["sand_s"], "koszt %s tylko piasek" % id)
		var s0 := Run.sand_ticks
		var b0 := Run.blood
		var so0 := Run.souls
		var r := GameAPI.decide({"id": "build_machine", "params": {"machine": String(id)}})
		assert_true(r["ok"])
		assert_eq(s0 - Run.sand_ticks, DB.balance.s_to_ticks(float(a["cost"]["sand_s"])))
		assert_eq(Run.blood, b0)
		assert_eq(Run.souls, so0)
		assert_eq(Run.scrap, 0)
	assert_eq(Run.machines.instances.size(), 3, "startowa + 2 budowy")


## Autor 19.12.2026: bez przerwy po cyklu – active -> idle w tym samym ticku.
func test_state_cycle_idle_active_idle() -> void:
	var m := Run.machines.build(&"sand_cage", true)
	Run.machines.place_victim(m, _medium())
	assert_eq(m.state, MachineSystem.ACTIVE)
	assert_eq(m.work_total_ticks, 120, "6 s = 120 tickow")
	GameAPI.advance(119)
	assert_eq(m.state, MachineSystem.ACTIVE)
	GameAPI.advance(1)
	assert_eq(m.state, MachineSystem.IDLE)
	assert_eq(m.cycles, 1)


func test_state_events_in_order() -> void:
	rec = Recorder.new(["machine_state_changed", "machine_cycle_started", "machine_cycle_finished"])
	var m := Run.machines.build(&"sand_cage", true)
	Run.machines.place_victim(m, _medium())
	GameAPI.advance(140)
	var states: Array = []
	for p: Dictionary in rec.call(&"of", "machine_state_changed"):
		if int(p["machine"]) == m.id:
			states.append(p["state"])
	assert_eq(states, ["occupied", "active", "idle"])
	assert_eq(rec.call(&"count", "machine_cycle_finished"), 1)


func test_cycle_frozen_in_pause() -> void:
	var m := Run.machines.build(&"sand_cage", true)
	Run.machines.place_victim(m, _medium())
	GameAPI.advance(10)
	var left := m.work_left_ticks
	Hourglass.push_pause(&"debug")
	GameAPI.advance(200)
	assert_eq(m.work_left_ticks, left)
	assert_eq(m.state, MachineSystem.ACTIVE)
	Hourglass.pop_pause(&"debug")
	GameAPI.advance(1)
	assert_eq(m.work_left_ticks, left - 1)


func test_dismantle_refund_floor() -> void:
	var d := _fixture_scrap_machine(2)
	assert_eq(Run.machines.dismantle_refund(d), 1, "2 × 0.5 = 1")
	d.cost_scrap = 3
	assert_eq(Run.machines.dismantle_refund(d), 1, "3 × 0.5 = 1.5 -> 1 (w dol)")
	var tier1 := DB.machine(&"sand_cage") as MachineDef
	assert_eq(Run.machines.dismantle_refund(tier1), 0, "tier I bez czesci -> 0 (D14)")


func test_dismantle_frees_slot_and_cells() -> void:
	var m := Run.machines.build(&"sand_cage")
	assert_eq(Run.slots_used, 2)
	var r := GameAPI.decide({"id": "dismantle", "params": {"machine": m.id}})
	assert_true(r["ok"])
	assert_eq(r["result"]["refund_scrap"], 0)
	assert_eq(Run.slots_used, 1)
	assert_eq(Run.scrap, 0)
	assert_eq(Run.floor_sys.cells[1], FloorSystem.FREE)
	assert_null(Run.machines.get_inst(m.id))


func test_dismantle_blocked_when_active() -> void:
	var m := Run.machines.build(&"sand_cage", true)
	Run.machines.place_victim(m, _medium())
	var a := _find_action(&"dismantle", {"machine": m.id})
	assert_false(a["enabled"])
	assert_eq(a["why_disabled"], &"busy")
	assert_false(GameAPI.decide({"id": "dismantle", "params": {"machine": m.id}})["ok"])


## Autor 19.12.2026: bez pol prezentacyjnych bezczynnosci i przerwy w snapshocie Maszyny.
func test_snapshot_without_idle_cooldown_fields() -> void:
	GameAPI.advance(DB.balance.s_to_ticks(20.0))
	var d: Dictionary = Run.snapshot()["machines"][0]
	for k: String in ["idle_s", "idle_long", "pull", "cooldown_left_s", "series_wait_left_s"]:
		assert_false(d.has(k), k)
	assert_eq(d["state"], "idle")


func test_victim_work_time_mult() -> void:
	var m: MachineSystem.MachineInst = Run.machines.instances[0]
	var v := _medium()
	v.work_time_mult = 1.5
	Run.machines.place_victim(m, v)
	assert_eq(m.work_total_ticks, 150, "Skrzynia 5 s × 1.5 = 7.5 s")


func test_cycle_mult_stat() -> void:
	Run.effects.add_mod(&"machine_cycle_mult", &"mult", 0.5, &"test:speed")
	var m: MachineSystem.MachineInst = Run.machines.instances[0]
	Run.machines.place_victim(m, _medium())
	assert_eq(m.work_total_ticks, 50)


func test_open_build_does_not_pause() -> void:
	var r := GameAPI.decide({"id": "open_build", "params": {"machine": "sand_cage"}})
	assert_true(r["ok"])
	assert_false(Hourglass.is_paused(), "D237: Budowa nie pauzuje")
	assert_eq(Run.screen(), &"build")
	var s := Run.sand_ticks
	GameAPI.advance(100)
	assert_eq(Run.sand_ticks, s - 100, "piasek leci przy otwartej Budowie")
	assert_false(_find_action(&"open_build", {})["enabled"])
	assert_true(GameAPI.decide({"id": "build_machine", "params": {"machine": "sand_cage"}})["ok"])
	assert_true(GameAPI.decide({"id": "close_screen"})["ok"])
	assert_false(Hourglass.is_paused())
	assert_false(GameAPI.decide({"id": "close_screen"})["ok"], "nic otwartego")


func _find_action(id: StringName, params: Dictionary) -> Dictionary:
	for a in GameAPI.available_actions():
		if a["id"] != id:
			continue
		var same := true
		for k: Variant in params:
			if not a["params"].has(k) or a["params"][k] != params[k]:
				same = false
		if same:
			return a
	return {}
