extends GutTest
# Krysztaly (M4 §12): efekty per rodzina (Kwarc, Granat, Onyks, Opal), slot (tier I tylko debug), insert, rozbiorka,
# zapas machines_only (Quartz Seed). Liczby z danych (balance.json → crystals), nie z testu.

const Recorder := preload("res://tests/fixtures/event_recorder.gd")

var rec: RefCounted = null


func before_each() -> void:
	EventBus.disable_log()
	GameAPI.max_ticks = 0
	Meta.reset()
	# M5 (Q-092c): domyslnie slot tylko tier II+; efekty M4 testowane na Maszynach tier I narzedziem debug.
	DB.balance.override("floor.debug_crystal_tier1", true)
	GameAPI.start_life({"seed": 21})


func after_each() -> void:
	if rec != null:
		rec.call(&"stop")
		rec = null
	GameAPI.end_life(&"test")
	DB.reset_overrides()


func _b(path: String) -> float:
	return float(DB.balance.get_value(path, 0.0))


func _machine(def_id: StringName, crystal: StringName = &"") -> MachineSystem.MachineInst:
	var m: MachineSystem.MachineInst = null
	if def_id == &"key_chest":
		m = Run.machines.instances[0]
	else:
		Run.slots_total += 1
		m = Run.machines.build(def_id, true)
	if crystal != &"":
		Run.add_crystal(crystal, 1, &"test")
		assert_true(Run.machines.can_insert(m.id, crystal)["ok"], "insert %s" % crystal)
		Run.machines.insert_crystal(m.id, crystal)
	return m


func _victim(weight: StringName = &"medium") -> VictimSystem.VictimInst:
	return Run.victims.make_victim(weight, &"greed", &"plain")


func _resolve(m: MachineSystem.MachineInst, v: VictimSystem.VictimInst) -> Dictionary:
	m.victims = [v]
	var out: Array = Run.resolve.resolve(m)
	m.victims.clear()
	return out[0]


func test_quartz_verdict_cycle_60pct() -> void:
	var m := _machine(&"sand_cage", &"quartz")
	var expected := DB.balance.s_to_ticks(6.0 * _b("crystals.quartz_verdict_cycle"))
	assert_eq(Run.machines.work_ticks(m, _victim()), expected)
	assert_almost_eq(DB.balance.ticks_to_s(expected), 3.6, 0.001, "Klatka z Kwarcem: 3,6 s (AC)")
	var plain := _machine(&"sand_cage")
	assert_eq(Run.machines.work_ticks(plain, _victim()), DB.balance.s_to_ticks(6.0))


func test_quartz_penance_sand_3s() -> void:
	var m := _machine(&"glass_walk", &"quartz")
	var s0 := Run.sand_ticks
	var o := _resolve(m, _victim())
	assert_eq(Run.sand_ticks - s0, DB.balance.s_to_ticks(_b("crystals.quartz_penance_sand_s")))
	assert_almost_eq(float(o["crystal_sand_s"]), 3.0, 0.001)


# Q-142 -> P-051 A (D83): Kwarc w Pokucie domyslnie w limicie C3; false (nadpisanie) = stara zasada, poza limitem.
func test_quartz_penance_capped_override() -> void:
	assert_true(bool(DB.balance.get_value("crystals.quartz_penance_capped", false)), "P-051 A: domyslnie w limicie")
	DB.balance.override("crystals.quartz_penance_capped", false)
	var m := _machine(&"glass_walk", &"quartz")
	var cap := Run.effects.stat(&"kill_bonus_cap_s_per_min")
	Hourglass.add_kill_sand(cap, &"test")
	var s0 := Run.sand_ticks
	_resolve(m, _victim())
	assert_eq(Run.sand_ticks - s0, DB.balance.s_to_ticks(_b("crystals.quartz_penance_sand_s")), "false: poza limitem")
	DB.balance.override("crystals.quartz_penance_capped", true)
	s0 = Run.sand_ticks
	var o := _resolve(m, _victim())
	assert_eq(Run.sand_ticks, s0, "true: limit wyczerpany -> 0")
	assert_almost_eq(float(o["crystal_sand_s"]), 0.0, 0.001, "payload = faktycznie dodane")


func test_quartz_trial_plus10() -> void:
	var m := _machine(&"key_chest")
	var base := Run.resolve.trial_chance(m, null)
	Run.add_crystal(&"quartz", 1, &"test")
	Run.machines.insert_crystal(m.id, &"quartz")
	assert_almost_eq(Run.resolve.trial_chance(m, null), base + _b("crystals.quartz_trial_pts") / 100.0, 0.0001)
	assert_almost_eq(Run.resolve.preview(m, _victim())["p_survive"], 0.6, 0.0001, "UI = kod (F9)")


func test_garnet_mults() -> void:
	var v := _machine(&"sand_cage", &"garnet")
	var o := _resolve(v, _victim())
	assert_eq(int(o["blood"]), ResolveSystem.round_currency(10 * (1.0 + _b("crystals.garnet_loot_pct"))))
	assert_eq(int(o["blood"]), 15, "Średni 10 Krwi + 50%")
	var p := _machine(&"glass_walk", &"garnet")
	var o2 := _resolve(p, _victim())
	assert_eq(int(o2["souls"]), 15, "Średni 10 Dusz + 50%")
	assert_eq(Run.resolve.preview(v, _victim())["blood"], 15, "podgląd liczy Granat")


func test_garnet_trial_other_currency_25() -> void:
	var m := _machine(&"key_chest", &"garnet")
	var v := _victim(&"innocent")
	Run.victims.revalue(v)
	var souls0 := Run.souls
	var blood0 := Run.blood
	# Śmierć: Krew + 25% wyceny Dusz (Niewinny 60 → 15).
	var died := Run.resolve._kill(m, DB.machine(&"key_chest"), v, 1.15, false, true)
	assert_eq(int(died["crystal_souls"]), ResolveSystem.round_currency(60 * _b("crystals.garnet_trial_other")))
	assert_eq(Run.souls - souls0, int(died["crystal_souls"]))
	var spared := Run.resolve._spare(m, DB.machine(&"key_chest"), v, 1.15, false, true)
	assert_eq(int(spared["crystal_blood"]), 15)
	assert_eq(Run.blood - blood0, int(died["blood"]) + 15)
	# Ofiara jednej waluty: Zatwardziały ginie → 25% z 0 Dusz = 0.
	var hard := _victim(&"hardened")
	var d2 := Run.resolve._kill(m, DB.machine(&"key_chest"), hard, 1.15, false, true)
	assert_eq(int(d2["crystal_souls"]), 0)


func test_onyx_penance_repeat_cycle() -> void:
	DB.balance.override("crystals.onyx_penance_repeat", 1.0)
	var m := _machine(&"glass_walk", &"onyx")
	rec = Recorder.new(["machine_cycle_started", "victim_spared"])
	var v := _victim()
	Run.machines.place_victim(m, v)
	GameAPI.advance(DB.balance.s_to_ticks(7.0 + 1.0) + 2)
	assert_eq(rec.call(&"count", "victim_spared"), 1)
	assert_eq(rec.call(&"count", "machine_cycle_started"), 2, "drugi cykl bez nowej ofiary")
	assert_eq(str(rec.call(&"of", "machine_cycle_started")[1]["placed_by"]), "crystal")
	assert_true(m.repeating)
	GameAPI.advance(DB.balance.s_to_ticks(7.0 + 1.0) + 2)
	assert_eq(rec.call(&"count", "victim_spared"), 2, "drugi łup tej samej ofiary")
	assert_eq(rec.call(&"count", "machine_cycle_started"), 2, "tylko raz")
	assert_eq(m.state, MachineSystem.IDLE)


func test_onyx_verdict_x3_and_backfire_forced() -> void:
	DB.balance.override("crystals.onyx_verdict_x3", 1.0)
	DB.balance.override("crystals.onyx_verdict_backfire", 1.0)
	var m := _machine(&"sand_cage", &"onyx")
	var s0 := Run.sand_ticks
	var o := _resolve(m, _victim())
	assert_true(bool(o["onyx_x3"]))
	assert_eq(int(o["blood"]), 30, "10 × 3")
	assert_almost_eq(float(o["backfire_s"]), _b("crystals.onyx_backfire_s"), 0.001)
	assert_eq(s0 - Run.sand_ticks + DB.balance.s_to_ticks(float(o["kill_bonus_s"])),
		DB.balance.s_to_ticks(_b("crystals.onyx_backfire_s")), "−10 s (+1 s za zabójstwo)")


func test_onyx_backfire_does_not_kill() -> void:
	# D83 (Q25 B): odbicie Onyksu podlega progowi curse_floor_s (0:05) jak przeklenstwo – nie zabija.
	DB.balance.override("crystals.onyx_verdict_backfire", 1.0)
	var m := _machine(&"sand_cage", &"onyx")
	var floor_t := DB.balance.s_to_ticks(Run.effects.stat(&"curse_floor_s"))
	Run.sand_ticks = floor_t + DB.balance.s_to_ticks(2.0)
	var o := _resolve(m, _victim())
	assert_true(Run.is_alive, "odbicie nie kończy życia")
	assert_gte(Run.sand_ticks, floor_t, "piasek nie spada poniżej progu")
	assert_lt(float(o["backfire_s"]), _b("crystals.onyx_backfire_s"), "zabrane tylko do progu")
	Run.sand_ticks = 1
	_resolve(m, _victim())
	assert_true(Run.is_alive, "przy 1 ticku piasku odbicie też nie zabija")
	assert_gt(Run.sand_ticks, 0)


func test_onyx_trial_two_rolls_chance() -> void:
	var m := _machine(&"key_chest", &"onyx")
	assert_almost_eq(Run.resolve.trial_chance(m, null), 1.0 - 0.5 * 0.5, 0.0001, "p 0.5 → 0.75")
	Run.effects.add_mod(&"trial_survive_add", &"add", 30, &"test:cap")
	assert_almost_eq(Run.resolve.trial_chance(m, null), Run.effects.stat(&"trial_survive_cap"), 0.0001, "cap F9")


func test_opal_verdict_soul() -> void:
	var m := _machine(&"sand_cage", &"opal")
	var souls0 := Run.souls
	var o := _resolve(m, _victim())
	assert_eq(int(o["crystal_souls"]), int(_b("crystals.opal_verdict_souls")))
	assert_eq(Run.souls - souls0, 1)
	assert_eq(int(m.last_loot["souls"]), 1, "Dusza z Opalu w łupie cyklu (LootPop)")


func test_opal_trial_survivor_x2() -> void:
	var m := _machine(&"key_chest", &"opal")
	# 30 pkt × 2 = 60% (cap 0.9 nie dotyka) – 4000 ocaleń na strumieniu loot.
	Rng.set_seed(5)
	var hits := 0
	var n := 4000
	for i in n:
		var o := Run.resolve._spare(m, DB.machine(&"key_chest"), _victim(), 1.15, false, true)
		if bool(o["survivor"]):
			hits += 1
	assert_almost_eq(hits / float(n), 0.3 * _b("crystals.opal_trial_survivor_mult") * 1.0, 0.03)


func test_opal_penance_survivor_points() -> void:
	var m := _machine(&"glass_walk", &"opal")
	Rng.set_seed(6)
	var hits := 0
	var n := 4000
	for i in n:
		var o := Run.resolve._spare(m, DB.machine(&"glass_walk"), _victim(), 1.0, false, false)
		if bool(o["survivor"]):
			hits += 1
	assert_almost_eq(hits / float(n), _b("crystals.opal_penance_survivor") / 100.0, 0.02, "Pokuta tier I 0 + 15 pkt")


func test_insert_requires_slot() -> void:
	DB.balance.override("floor.debug_crystal_tier1", false)
	var m := _machine(&"sand_cage")
	Run.add_crystal(&"quartz", 1, &"test")
	assert_eq(Run.machines.can_insert(m.id, &"quartz")["why"], MachineSystem.WHY_NO_SLOT)
	var listed := GameAPI.available_actions().filter(func(a: Dictionary) -> bool: return a["id"] == &"insert_crystal")
	assert_eq(listed.size(), 0, "bez slotu brak akcji")
	var r := GameAPI.decide({"id": "insert_crystal", "params": {"machine": m.id, "crystal": "quartz"}})
	assert_false(bool(r["ok"]))
	assert_eq(r["reason"], "not_available")


func test_insert_debug_tier1_flag() -> void:
	var m := _machine(&"sand_cage")
	assert_eq(Run.machines.crystal_slots(m), 1, "debug build + floor.debug_crystal_tier1")
	Run.add_crystal(&"garnet", 1, &"test")
	rec = Recorder.new(["crystal_inserted"])
	var r := GameAPI.decide({"id": "insert_crystal", "params": {"machine": m.id, "crystal": "garnet"}})
	assert_true(bool(r["ok"]))
	assert_eq(m.crystal, &"garnet")
	assert_eq(Run.crystal_count(&"garnet"), 0)
	assert_eq(rec.call(&"count", "crystal_inserted"), 1)
	Run.add_crystal(&"quartz", 1, &"test")
	assert_eq(Run.machines.can_insert(m.id, &"quartz")["why"], MachineSystem.WHY_OCCUPIED)
	assert_eq(Run.snapshot()["machines"][1]["crystal"], "garnet", "kryształ widoczny w snapshot (bryła)")


func test_dismantle_destroys_crystal() -> void:
	var m := _machine(&"sand_cage", &"quartz")
	rec = Recorder.new(["crystal_destroyed", "machine_dismantled"])
	Run.machines.dismantle(m.id)
	assert_eq(rec.call(&"count", "crystal_destroyed"), 1)
	assert_eq(str(rec.call(&"of", "crystal_destroyed")[0]["crystal"]), "quartz")
	assert_eq(str(rec.call(&"of", "machine_dismantled")[0]["crystal_lost"]), "quartz")
	assert_eq(Run.crystal_count(&"quartz"), 0, "nie wraca do zapasu")


func test_machines_only_crystal_not_in_general_stock() -> void:
	Meta.perks_owned = [&"quartz_seed"]
	GameAPI.start_life({"seed": 22})
	assert_eq(int(Run.crystals.get(&"quartz", 0)), 0, "ogólny zapas pusty (schematy M5)")
	assert_eq(int(Run.crystals_machines_only.get(&"quartz", 0)), 1)
	assert_eq(Run.crystal_count(&"quartz"), 1, "CRYSTALS pokazuje 1")
	var m := _machine(&"sand_cage")
	var r := Run.machines.insert_crystal(m.id, &"quartz")
	assert_true(bool(r["machines_only"]), "Maszyna bierze najpierw kryształ z perka")
	assert_eq(Run.crystal_count(&"quartz"), 0)


func test_debug_add_crystals_action() -> void:
	var r := GameAPI.decide({"id": "debug_add_crystals", "params": {}})
	assert_true(bool(r["ok"]))
	for c in [&"quartz", &"garnet", &"onyx", &"opal"]:
		assert_eq(Run.crystal_count(c), 1, c)
