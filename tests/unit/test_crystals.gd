extends GutTest
# Krysztaly: gniazda (kazda Maszyna >= 1), skladanie, zapis (dzialanie w pulapkach – test_trap_system.gd),
# insert, rozbiorka,
# zapas machines_only (Quartz Seed). Liczby z danych (balance.json → crystals), nie z testu.

const Calm := preload("res://tests/fixtures/calm.gd")
const Recorder := preload("res://tests/fixtures/event_recorder.gd")

var rec: RefCounted = null


func before_each() -> void:
	Calm.apply()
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
	if def_id == &"horn_crusher":
		m = Run.machines.instances[0]
	else:
		Run.slots_total += 1
		m = Run.machines.build(def_id, true)
	if crystal != &"":
		Run.add_crystal(crystal, 1, &"test")
		assert_true(Run.machines.can_insert(m.id, crystal)["ok"], "insert %s" % crystal)
		Run.machines.insert_crystal(m.id, crystal)
	return m


func test_insert_requires_slot() -> void:
	DB.override_def("machines/salt_pump", "crystal_slots", 0)
	var m := _machine(&"salt_pump")
	Run.add_crystal(&"quartz", 1, &"test")
	assert_eq(Run.machines.can_insert(m.id, &"quartz")["why"], MachineSystem.WHY_NO_SLOT)
	var listed := GameAPI.available_actions().filter(func(a: Dictionary) -> bool:
		return a["id"] == &"insert_crystal" and int(a["params"]["machine"]) == m.id)
	assert_eq(listed.size(), 0, "bez slotu brak akcji")
	var r := GameAPI.decide({"id": "insert_crystal", "params": {"machine": m.id, "crystal": "quartz"}})
	assert_false(bool(r["ok"]))
	assert_eq(r["reason"], "not_available")


func test_insert_tier1() -> void:
	var m := _machine(&"salt_pump")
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
	var m := _machine(&"salt_pump", &"quartz")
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
	for def_id: StringName in [&"relic_mill", &"sacred_light", &"soul_separator"]:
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


## Regula skladania (CrystalDef.stack): premie i szanse sie sumuja, odstep dzialania sie mnozy.
func test_tier3_stacking() -> void:
	var same := _machine(&"relic_mill", &"garnet")
	Run.add_crystal(&"garnet", 1, &"test")
	_insert(same, "garnet")
	assert_almost_eq(same.crystal_value(&"trap_power_pct"), 2.0 * _b("crystals.trap_garnet_power"), 0.0001, "suma")
	var mixed := _machine(&"relic_mill", &"quartz")
	Run.add_crystal(&"amethyst", 1, &"test")
	_insert(mixed, "amethyst")
	assert_almost_eq(mixed.crystal_value(&"trap_rate_mult", 1.0),
		_b("crystals.trap_quartz_rate") * _b("crystals.trap_amethyst_rate"), 0.0001, "iloczyn")


func test_tier3_two_crystals_survive_save() -> void:
	var m := _machine(&"soul_separator", &"quartz")
	Run.add_crystal(&"garnet", 1, &"test")
	_insert(m, "garnet")
	var id := m.id
	assert_eq(Save.apply_run_dict(JSON.parse_string(JSON.stringify(Save.run_to_dict()))), "")
	assert_eq(Run.machines.get_inst(id).crystals(), [&"quartz", &"garnet"] as Array[StringName])


func test_no_remove_or_swap_action() -> void:
	var m := _machine(&"salt_pump", &"quartz")
	Run.add_crystal(&"garnet", 1, &"test")
	for a in GameAPI.available_actions():
		if a["id"] == &"insert_crystal":
			assert_ne(int(a["params"]["machine"]), m.id, "zajeta Maszyna bez akcji krysztalu")
		elif String(a["id"]).contains("crystal"):
			assert_eq(a["id"], &"debug_add_crystals", "jedyna inna akcja z krysztalem")


func test_occupied_socket_rejects_insert() -> void:
	var m := _machine(&"salt_pump", &"quartz")
	Run.add_crystal(&"garnet", 1, &"test")
	var r := _insert(m, "garnet")
	assert_false(bool(r["ok"]))
	assert_eq(str(r["result"]["why_disabled"]), String(MachineSystem.WHY_OCCUPIED))
	assert_ne(tr("WHY_OCCUPIED"), "WHY_OCCUPIED", "powod ma tekst")
	assert_eq(m.crystals(), [&"quartz"] as Array[StringName], "stary zostaje")
	assert_eq(Run.crystal_count(&"garnet"), 1, "nowy zostaje w zapasie")


func test_every_crystal_fits_every_family() -> void:
	for def_id: StringName in [&"salt_pump", &"seal_generator", &"exorcism_bell"]:
		var m := _machine(def_id)
		for c: Resource in DB.all(&"crystals"):
			Run.add_crystal(c.get(&"id"), 1, &"test")
			assert_true(Run.machines.can_insert(m.id, c.get(&"id"))["ok"], "%s w %s" % [c.get(&"id"), def_id])


func test_slots_stat_adds_socket_and_dismantle_lists_all() -> void:
	var m := _machine(&"salt_pump", &"quartz")
	Run.effects.add_mod(&"crystal_slots_add", &"add", 1, &"test:slots")
	Run.add_crystal(&"garnet", 2, &"test")
	assert_true(bool(_insert(m, "garnet")["ok"]), "drugie gniazdo ze statu")
	assert_false(bool(_insert(m, "garnet")["ok"]), "oba zajete")
	assert_almost_eq(m.crystal_value(&"trap_rate_mult", 1.0), _b("crystals.trap_quartz_rate"), 0.0001)
	assert_almost_eq(m.crystal_value(&"trap_power_pct"), _b("crystals.trap_garnet_power"), 0.0001, "i drugi")
	rec = Recorder.new(["crystal_destroyed", "machine_dismantled"])
	assert_true(bool(GameAPI.decide({"id": "dismantle", "params": {"machine": m.id}})["ok"]))
	assert_eq(rec.call(&"count", "crystal_destroyed"), 2)
	assert_eq(rec.call(&"of", "machine_dismantled")[0]["crystals_lost"], ["quartz", "garnet"] as Array[String])
	assert_eq(Run.crystal_count(&"quartz"), 0)
	assert_eq(Run.crystal_count(&"garnet"), 1, "tylko nieuzyty zostaje")


func test_save_roundtrip_and_old_save() -> void:
	var m := _machine(&"salt_pump", &"quartz")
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
	var m := _machine(&"salt_pump")
	var r := Run.machines.insert_crystal(m.id, &"quartz")
	assert_true(bool(r["machines_only"]), "Maszyna bierze najpierw kryształ z perka")
	assert_eq(Run.crystal_count(&"quartz"), 0)


func test_debug_add_crystals_action() -> void:
	var r := GameAPI.decide({"id": "debug_add_crystals", "params": {}})
	assert_true(bool(r["ok"]))
	assert_eq(DB.all(&"crystals").size(), 5, "Kwarc, Granat, Ametyst, Onyks, Opal")
	for d: Resource in DB.all(&"crystals"):
		assert_eq(Run.crystal_count(d.get(&"id")), 1, str(d.get(&"id")))
