extends GutTest
# Krysztaly (M4 §12): efekty per rodzina (Kwarc, Granat, Ametyst, Onyks, Opal), gniazda (kazda Maszyna >= 1),
# insert, rozbiorka,
# zapas machines_only (Quartz Seed). Liczby z danych (balance.json → crystals), nie z testu.

const Recorder := preload("res://tests/fixtures/event_recorder.gd")

var rec: RefCounted = null


func before_each() -> void:
	EventBus.disable_log()
	GameAPI.max_ticks = 0
	Meta.reset()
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
	return Run.victims.make_victim(weight, &"plain")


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
	var died := Run.resolve._kill(m, DB.machine(&"key_chest"), v, 1.15, true)
	assert_eq(int(died["crystal_souls"]), ResolveSystem.round_currency(60 * _b("crystals.garnet_trial_other")))
	assert_eq(Run.souls - souls0, int(died["crystal_souls"]))
	var spared := Run.resolve._spare(m, DB.machine(&"key_chest"), v, 1.15, true)
	assert_eq(int(spared["crystal_blood"]), 15)
	assert_eq(Run.blood - blood0, int(died["blood"]) + 15)
	# Ofiara jednej waluty: Zatwardziały ginie → 25% z 0 Dusz = 0.
	var hard := _victim(&"hardened")
	var d2 := Run.resolve._kill(m, DB.machine(&"key_chest"), hard, 1.15, true)
	assert_eq(int(d2["crystal_souls"]), 0)


func test_amethyst_more_loot_slower_everywhere() -> void:
	var loot := 1.0 + _b("crystals.amethyst_loot_pct")
	for def_id: StringName in [&"sand_cage", &"glass_walk", &"key_chest"]:
		var m := _machine(def_id)
		var before := Run.resolve.preview(m, _victim())
		var ticks := Run.machines.work_ticks(m, _victim())
		Run.add_crystal(&"amethyst", 1, &"test")
		assert_true(bool(_insert(m, "amethyst")["ok"]), "insert %s" % def_id)
		var after := Run.resolve.preview(m, _victim())
		for cur: String in ["blood", "souls"].filter(func(c: String) -> bool: return before.has(c)):
			var tm := Run.effects.stat(&"trial_loot_mult") if def_id == &"key_chest" else 1.0
			assert_eq(int(after[cur]), ResolveSystem.round_currency(10 * tm * loot), "%s %s" % [def_id, cur])
			assert_gt(int(after[cur]), int(before[cur]), "%s %s wiecej" % [def_id, cur])
		assert_gt(int(after.get("blood", 0)) + int(after.get("souls", 0)), 0, "%s: jest lup" % def_id)
		assert_eq(Run.machines.work_ticks(m, _victim()), roundi(ticks * _b("crystals.amethyst_cycle")), def_id)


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


func test_insert_requires_slot() -> void:
	DB.override_def("machines/sand_cage", "crystal_slots", 0)
	var m := _machine(&"sand_cage")
	Run.add_crystal(&"quartz", 1, &"test")
	assert_eq(Run.machines.can_insert(m.id, &"quartz")["why"], MachineSystem.WHY_NO_SLOT)
	var listed := GameAPI.available_actions().filter(func(a: Dictionary) -> bool:
		return a["id"] == &"insert_crystal" and int(a["params"]["machine"]) == m.id)
	assert_eq(listed.size(), 0, "bez slotu brak akcji")
	var r := GameAPI.decide({"id": "insert_crystal", "params": {"machine": m.id, "crystal": "quartz"}})
	assert_false(bool(r["ok"]))
	assert_eq(r["reason"], "not_available")


func test_insert_tier1() -> void:
	var m := _machine(&"sand_cage")
	assert_eq(Run.machines.crystal_slots(m), 1, "tier I tez ma gniazdo")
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


# --- zasady autora 23.12.2026 -----------------------------------------------------------------------------------

func _insert(m: MachineSystem.MachineInst, crystal: String) -> Dictionary:
	return GameAPI.decide({"id": "insert_crystal", "params": {"machine": m.id, "crystal": crystal}})


func test_every_machine_has_socket() -> void:
	assert_gt(DB.all(&"machines").size(), 0)
	for d: MachineDef in DB.all(&"machines"):
		assert_gte(d.crystal_slots, 1, String(d.id))
		assert_eq(Run.machines.crystal_slots_of(d), d.crystal_slots, "bez perkow = dane: %s" % d.id)


## Autor 24.12.2026: tier I i II – 1 gniazdo, tier III – 2 (z danych).
func test_sockets_per_tier() -> void:
	var expected := {1: 1, 2: 1, 3: 2}
	var seen := {}
	for d: MachineDef in DB.all(&"machines"):
		assert_eq(d.crystal_slots, int(expected[d.tier]), "%s (tier %d)" % [d.id, d.tier])
		seen[d.tier] = true
	assert_eq(seen.size(), expected.size(), "kazdy tier sprawdzony")


func _insert_action(m: MachineSystem.MachineInst, crystal: String) -> Dictionary:
	for a in GameAPI.available_actions():
		if a["id"] == &"insert_crystal" and a["params"] == {"machine": m.id, "crystal": crystal}:
			return a
	return {}


func test_tier3_takes_two_crystals_rejects_third() -> void:
	for def_id: StringName in [&"great_wheel", &"coil_of_fate", &"breath_chamber"]:
		var m := _machine(def_id)
		Run.add_crystal(&"garnet", 3, &"test")
		rec = Recorder.new(["crystal_inserted"])
		for slot in 2:
			assert_eq(int(_insert_action(m, "garnet")["preview"]["slot"]), slot, "%s: kolejne gniazdo" % def_id)
			assert_true(bool(_insert(m, "garnet")["ok"]), "%s: gniazdo %d" % [def_id, slot])
			assert_eq(int(rec.call(&"of", "crystal_inserted")[slot]["slot"]), slot)
		assert_eq(_insert_action(m, "garnet"), {}, "pelna Maszyna bez akcji")
		var r := _insert(m, "garnet")
		assert_false(bool(r["ok"]), "%s: trzeci odrzucony" % def_id)
		assert_eq(str(r["result"]["why_disabled"]), String(MachineSystem.WHY_OCCUPIED))
		assert_eq(Run.crystal_count(&"garnet"), 1, "trzeci zostaje w zapasie")
		var snap: Dictionary = Run.snapshot()["machines"].filter(func(d: Dictionary) -> bool: return d["id"] == m.id)[0]
		assert_eq(int(snap["crystal_slots"]), 2)
		assert_eq(snap["crystals"], ["garnet", "garnet"])
		rec.call(&"stop")
		rec = null
		Run.machines.dismantle(m.id)
		assert_eq(Run.crystal_count(&"garnet"), 1, "%s: osadzone nie wracaja" % def_id)
		Run.take_crystal_general(&"garnet")


## Regula skladania (CrystalDef.stack): premie i szanse sie sumuja, czas pracy sie mnozy, rzuty – najwyzsza wartosc.
func test_tier3_stacking() -> void:
	var same := _machine(&"great_wheel", &"garnet")
	Run.add_crystal(&"garnet", 1, &"test")
	_insert(same, "garnet")
	assert_almost_eq(same.crystal_value(&"loot_bonus_pct"), 2.0 * _b("crystals.garnet_loot_pct"), 0.0001, "suma")
	var mixed := _machine(&"great_wheel", &"quartz")
	Run.add_crystal(&"amethyst", 1, &"test")
	_insert(mixed, "amethyst")
	assert_almost_eq(mixed.crystal_value(&"cycle_mult", 1.0),
		_b("crystals.quartz_verdict_cycle") * _b("crystals.amethyst_cycle"), 0.0001, "iloczyn")
	assert_almost_eq(mixed.crystal_value(&"loot_bonus_pct"), _b("crystals.amethyst_loot_pct"), 0.0001, "tylko Ametyst")
	var coil := _machine(&"coil_of_fate", &"onyx")
	Run.add_crystal(&"onyx", 1, &"test")
	_insert(coil, "onyx")
	assert_almost_eq(coil.crystal_value(&"survive_rolls", 1.0), _b("crystals.onyx_trial_rolls"), 0.0001, "najwyzsza")


func test_tier3_two_crystals_survive_save() -> void:
	var m := _machine(&"breath_chamber", &"quartz")
	Run.add_crystal(&"garnet", 1, &"test")
	_insert(m, "garnet")
	var id := m.id
	assert_eq(Save.apply_run_dict(JSON.parse_string(JSON.stringify(Save.run_to_dict()))), "")
	assert_eq(Run.machines.get_inst(id).crystals(), [&"quartz", &"garnet"] as Array[StringName])


func test_no_remove_or_swap_action() -> void:
	var m := _machine(&"sand_cage", &"quartz")
	Run.add_crystal(&"garnet", 1, &"test")
	for a in GameAPI.available_actions():
		if a["id"] == &"insert_crystal":
			assert_ne(int(a["params"]["machine"]), m.id, "zajeta Maszyna bez akcji krysztalu")
		elif String(a["id"]).contains("crystal"):
			assert_eq(a["id"], &"debug_add_crystals", "jedyna inna akcja z krysztalem")


func test_occupied_socket_rejects_insert() -> void:
	var m := _machine(&"sand_cage", &"quartz")
	Run.add_crystal(&"garnet", 1, &"test")
	var r := _insert(m, "garnet")
	assert_false(bool(r["ok"]))
	assert_eq(str(r["result"]["why_disabled"]), String(MachineSystem.WHY_OCCUPIED))
	assert_ne(tr("WHY_OCCUPIED"), "WHY_OCCUPIED", "powod ma tekst")
	assert_eq(m.crystals(), [&"quartz"] as Array[StringName], "stary zostaje")
	assert_eq(Run.crystal_count(&"garnet"), 1, "nowy zostaje w zapasie")


func test_every_crystal_fits_every_family() -> void:
	for def_id: StringName in [&"sand_cage", &"glass_walk", &"iron_maiden"]:
		var m := _machine(def_id)
		for c: Resource in DB.all(&"crystals"):
			Run.add_crystal(c.get(&"id"), 1, &"test")
			assert_true(Run.machines.can_insert(m.id, c.get(&"id"))["ok"], "%s w %s" % [c.get(&"id"), def_id])


func test_slots_stat_adds_socket_and_dismantle_lists_all() -> void:
	var m := _machine(&"sand_cage", &"quartz")
	Run.effects.add_mod(&"crystal_slots_add", &"add", 1, &"test:slots")
	Run.add_crystal(&"garnet", 2, &"test")
	assert_true(bool(_insert(m, "garnet")["ok"]), "drugie gniazdo ze statu")
	assert_false(bool(_insert(m, "garnet")["ok"]), "oba zajete")
	assert_eq(Run.machines.work_ticks(m, _victim()), DB.balance.s_to_ticks(6.0 * _b("crystals.quartz_verdict_cycle")))
	assert_eq(int(_resolve(m, _victim())["blood"]), 15, "dziala tez drugi krysztal")
	rec = Recorder.new(["crystal_destroyed", "machine_dismantled"])
	assert_true(bool(GameAPI.decide({"id": "dismantle", "params": {"machine": m.id}})["ok"]))
	assert_eq(rec.call(&"count", "crystal_destroyed"), 2)
	assert_eq(rec.call(&"of", "machine_dismantled")[0]["crystals_lost"], ["quartz", "garnet"] as Array[String])
	assert_eq(Run.crystal_count(&"quartz"), 0)
	assert_eq(Run.crystal_count(&"garnet"), 1, "tylko nieuzyty zostaje")


func test_save_roundtrip_and_old_save() -> void:
	var m := _machine(&"sand_cage", &"quartz")
	Run.effects.add_mod(&"crystal_slots_add", &"add", 1, &"test:slots")
	Run.add_crystal(&"garnet", 1, &"test")
	_insert(m, "garnet")
	var id := m.id
	var d: Dictionary = JSON.parse_string(JSON.stringify(Save.run_to_dict()))
	assert_eq(Save.apply_run_dict(d), "")
	assert_eq(Run.machines.get_inst(id).crystals(), [&"quartz", &"garnet"] as Array[StringName])
	# Stary zapis: bez pola crystals_extra.
	var old: Dictionary = JSON.to_native(d["state"])
	var dropped := 0
	for inst: Dictionary in old["systems"]["machines"]["instances"]:
		if (inst["f"] as Dictionary).erase("crystals_extra"):
			dropped += 1
	assert_gt(dropped, 0, "pole usuniete z zapisu")
	d["state"] = JSON.from_native(old)
	assert_eq(Save.apply_run_dict(d), "")
	assert_eq(Run.machines.get_inst(id).crystals(), [&"quartz"] as Array[StringName])


func test_machines_only_crystal_not_in_general_stock() -> void:
	GameAPI.start_life({"seed": 22, "perks": ["quartz_seed"]})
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
	assert_eq(DB.all(&"crystals").size(), 5, "Kwarc, Granat, Ametyst, Onyks, Opal")
	for d: Resource in DB.all(&"crystals"):
		assert_eq(Run.crystal_count(d.get(&"id")), 1, str(d.get(&"id")))
