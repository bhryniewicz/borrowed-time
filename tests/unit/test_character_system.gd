extends GutTest
# M11 §12: CharacterSystem – plus/minus przez EffectSystem (zrodlo character:<id>), Maszyna startowa, kolejnosc
# postac → perki → Pakty, walidator 1 plus + 1 minus (H2, D22, D22b).

const LegacyBalance := preload("res://tests/fixtures/legacy_balance.gd")

const EventRecorder := preload("res://tests/fixtures/event_recorder.gd")


func before_each() -> void:
	LegacyBalance.apply()  # Z24/Z25/D227 neutralnie – test starej mechaniki
	EventBus.disable_log()
	GameAPI.end_life(&"test")
	GameAPI.max_ticks = 0
	GameAPI.allow_locked = false
	Meta.reset()


func after_each() -> void:
	GameAPI.end_life(&"test")
	GameAPI.allow_locked = false
	DB.reset_overrides()
	Meta.reset()


func _b(path: String) -> float:
	return float(DB.balance.get_value(path, 0.0))


func _start(character: StringName) -> void:
	GameAPI.start_life({"seed": 11, "character": character})


func _sources() -> Array[String]:
	var out: Array[String] = []
	for m: Dictionary in Run.effects.mods_json():
		out.append(str(m["source"]))
	return out


func test_five_characters_in_order() -> void:
	var ids := CharacterSystem.all_defs().map(func(d: CharacterDef) -> String: return String(d.id))
	assert_eq(ids, ["condemned", "butcher", "penitent", "gambler", "clockmaker"])


func test_apply_butcher_costs() -> void:
	_start(&"butcher")
	assert_almost_eq(Run.effects.stat(&"build_cost_mult_verdict"), _b("characters.butcher_verdict_cost"), 0.0001)
	assert_almost_eq(Run.effects.stat(&"build_cost_mult_penance"), _b("characters.butcher_penance_cost"), 0.0001)
	var cage := DB.machine(&"sand_cage") as MachineDef
	# AC: Klatka z Piaskiem za 0:13 zamiast 0:15 (15 × 0,85 = 12,75 s; UI zaokragla do pelnej sekundy).
	assert_almost_eq(float(Run.machines.build_cost(cage)["sand_s"]), cage.cost_sand_s * 0.85, 0.0001)
	assert_eq(roundi(float(Run.machines.build_cost(cage)["sand_s"])), 13)
	var glass := DB.machine(&"glass_walk") as MachineDef
	assert_almost_eq(float(Run.machines.build_cost(glass)["sand_s"]), glass.cost_sand_s * 1.15, 0.0001)
	var chest := DB.machine(&"key_chest") as MachineDef
	assert_almost_eq(float(Run.machines.build_cost(chest)["sand_s"]), chest.cost_sand_s, 0.0001, "Proby bez zmian")
	assert_true(_sources().has("character:butcher"))


func test_apply_penitent_costs() -> void:
	_start(&"penitent")
	assert_almost_eq(Run.effects.stat(&"build_cost_mult_penance"), 0.85, 0.0001)
	assert_almost_eq(Run.effects.stat(&"build_cost_mult_verdict"), 1.15, 0.0001)


func test_gambler_survivor_and_sand() -> void:
	_start(&"gambler")
	assert_almost_eq(Run.effects.stat(&"survivor_chance_add"), 5.0, 0.0001)
	assert_almost_eq(Run.effects.stat(&"sand_rate_mult"), 1.05, 0.0001, "AC: tempo 1,05 S/S")
	# D151: plus/minus nie zwalnia piasku (tempo >= 1).
	assert_gte(Run.effects.stat(&"sand_rate_mult"), 1.0)


func test_clockmaker_helper_and_upkeep() -> void:
	var rec := EventRecorder.new(["helper_upkeep"])
	_start(&"clockmaker")
	assert_eq(Run.machines.instances[0].def_id, &"key_chest", "D22b: Skrzynia Kluczy")
	assert_eq(Run.helpers.list.size(), 1, "Kat od startu")
	var h: HelperSystem.HelperInst = Run.helpers.list[0]
	assert_eq(h.def_id, &"executioner")
	assert_eq(h.origin, HelperSystem.ORIGIN_CHARACTER)
	assert_eq(h.machine, Run.machines.instances[0].id, "Kat stoi przy Maszynie startowej")
	# P-073 A (D83): minus = utrzymanie Kata × characters.clockmaker_upkeep_mult (3,0), nie czas recznych akcji.
	assert_almost_eq(Run.effects.stat(&"helper_upkeep_mult_executioner"), _b("characters.clockmaker_upkeep_mult"),
		0.0001)
	assert_almost_eq(Run.effects.stat(&"helper_upkeep_mult_executioner"), 3.0, 0.0001)
	assert_almost_eq(Run.effects.stat(&"manual_action_time_mult"), 1.0, 0.0001, "dawny minus nieuzywany")
	var each := int(_b("helpers.executioner_upkeep_blood"))
	assert_eq(each * 3, 15, "AC: 15 Krwi")
	assert_almost_eq(_b("helpers.upkeep_every_s"), 30.0, 0.0001, "AC: co 0:30")
	# Kat zdjety z Maszyny (nieprzypisany tez placi) – Krew zmienia tylko utrzymanie.
	Run.helpers.unassign(h, &"player")
	Run.blood = 100
	GameAPI.advance(DB.balance.s_to_ticks(_b("helpers.upkeep_every_s")))
	rec.stop()
	assert_eq(Run.blood, 100 - 3 * each, "15 Krwi co 30 s")
	assert_eq(rec.events.size(), 1)
	assert_true(bool(rec.events[0]["p"]["paid"]))
	assert_almost_eq(float(rec.events[0]["p"]["amount"]), 3.0 * each, 0.0001)
	var cj := CharacterSystem.character_json(CharacterSystem.def_of(&"clockmaker"))
	assert_eq(cj["bane"][0]["value"], 3.0, "snapshot: liczba rozwiazana ze sciezki")
	assert_eq(str(cj["bane_args"]["blood"]), "15")


func test_clockmaker_upkeep_override() -> void:
	DB.balance.override("characters.clockmaker_upkeep_mult", 2.0)
	_start(&"clockmaker")
	assert_almost_eq(Run.effects.stat(&"helper_upkeep_mult_executioner"), 2.0, 0.0001, "--override dociera")


func test_manual_mult_only_for_player() -> void:
	# Stat manual_action_time_mult zostaje jako dzwignia (od P-073 zadna postac go nie zmienia).
	_start(&"clockmaker")
	Run.effects.add_mod(&"manual_action_time_mult", &"mult", 1.2, &"test:manual")
	var m: MachineSystem.MachineInst = Run.machines.instances[0]
	var base := Run.machines.work_ticks(m)
	assert_eq(Run.machines.work_ticks(m, null, true), DB.balance.s_to_ticks(DB.balance.ticks_to_s(base) * 1.2))
	Run.helpers.unassign(Run.helpers.list[0], &"player")
	Run.machines.place_victim(m, Run.victims.make_victim(&"medium", &"plain"),
		MachineSystem.PLACED_BY_HELPER)
	assert_eq(m.work_total_ticks, base, "pomocnik kladzie – czas pracy bez mnoznika")


func test_condemned_none() -> void:
	_start(&"condemned")
	for s in _sources():
		assert_false(s.begins_with("character:"), "Skazaniec bez plusa i minusa")
	assert_almost_eq(Run.effects.stat(&"sand_rate_mult"), 1.0, 0.0001)
	assert_eq(Run.helpers.list.size(), 0)


func test_start_machine_per_character() -> void:
	var want := {"condemned": &"key_chest", "butcher": &"sand_cage", "penitent": &"glass_walk",
		"gambler": &"key_chest", "clockmaker": &"key_chest"}
	for id: String in want:
		GameAPI.end_life(&"test")
		_start(StringName(id))
		assert_eq(Run.machines.instances.size(), 1, id)
		assert_eq(Run.machines.instances[0].def_id, want[id], id)
		assert_true(Run.machines.instances[0].is_free, "Maszyna startowa darmowa (%s)" % id)


func test_validator_one_boon_one_bane() -> void:
	for d in CharacterSystem.all_defs():
		assert_eq(d._validate(), PackedStringArray(), String(d.id))
	var bad := CharacterDef.new()
	bad.id = &"twin"
	bad.name_key = "X"
	bad.start_machine = &"key_chest"
	bad.unlock = {"mode": "all", "goals": [{"kind": "lives_played", "target": 1}]}
	bad.boon = [{"type": "stat_mod", "stat": "sand_rate_mult", "op": "mult", "value": 0.9},
		{"type": "stat_mod", "stat": "start_sand", "op": "add", "value": 10}] as Array[Dictionary]
	var msgs := bad._validate()
	assert_eq(msgs.size(), 2, "2 plusy i 0 minusow – dwa bledy: %s" % [msgs])
	bad.unlock = {"mode": "maybe", "goals": [{"kind": "kills"}]}
	assert_gt(bad._validate().size(), 3)


func test_order_character_before_perks() -> void:
	Meta.perks_owned = [&"sand_reserve"] as Array[StringName]
	var rec := EventRecorder.new(["effect_added"])
	_start(&"gambler")
	rec.stop()
	var srcs: Array = rec.events.map(func(e: Dictionary) -> String: return str(e["p"]["source"]))
	var ic := srcs.find("character:gambler")
	var ip := srcs.find("perk:sand_reserve")
	assert_true(ic >= 0 and ip >= 0, str(srcs))
	assert_lt(ic, ip, "postac przed perkami")


func test_life_started_payload() -> void:
	var rec := EventRecorder.new(["life_started"])
	_start(&"butcher")
	rec.stop()
	var p: Dictionary = rec.events[0]["p"]
	assert_eq(p["character"], "butcher")
	assert_eq(p["start_machine"], "sand_cage")
	assert_eq(p["character_effects"], ["stat_mod", "stat_mod"])


func test_override_reaches_character_effect() -> void:
	DB.balance.override("characters.butcher_verdict_cost", 0.8)
	_start(&"butcher")
	assert_almost_eq(Run.effects.stat(&"build_cost_mult_verdict"), 0.8, 0.0001, "--override characters.*")


func test_character_json_texts() -> void:
	for c: Dictionary in CharacterSystem.to_json():
		assert_ne(c["name_key"], "")
		if not bool(c["starter"]):
			assert_ne(str(c["boon_key"]), "")
			assert_ne(str(c["bane_key"]), "")
	var b := CharacterSystem.character_json(CharacterSystem.def_of(&"butcher"))
	assert_eq(b["boon_args"], {"pct": "15"})
	assert_eq(b["bane_args"], {"pct": "15"})
	assert_eq(b["start_machine"], "sand_cage")


# Q-211 (M11 §7 p. 3, S1): Maszyna startowa postaci ma schemat od startu (zrodlo start; od 21.12.2026 razem ze
# wszystkimi tier I); rodzina domyslna perkow z wyborem (perk_family_choice) = rodzina tej Maszyny.
func test_start_schematic_follows_character() -> void:
	for d: CharacterDef in CharacterSystem.all_defs():
		GameAPI.end_life(&"test")
		GameAPI.allow_locked = true
		_start(d.id)
		var start := CharacterSystem.start_machine(d.id)
		assert_eq(start, d.start_machine, "%s: start_machine z CharacterDef" % d.id)
		assert_true(Run.schematics.bought.has(start), "%s: schemat Maszyny startowej" % d.id)
		assert_eq(str(Run.schematics.bought_source.get(start, "")), "start", "%s: zrodlo start" % d.id)
		assert_eq(Run.schematics.state(start), SchematicSystem.STATE_BOUGHT)
		var fam := (DB.machine(start) as MachineDef).family
		assert_eq(SchematicSystem.perk_family_choice(&"no_such_perk"), StringName(fam), "%s: rodzina domyslna" % d.id)


## 21.12.2026 (decyzja autora): kazda postac ma od startu schematy wszystkich Maszyn tier I.
func test_butcher_and_penitent_start_schematics() -> void:
	GameAPI.allow_locked = true
	for c: StringName in [&"butcher", &"penitent"]:
		GameAPI.end_life(&"test")
		_start(c)
		for id: StringName in [&"sand_cage", &"glass_walk", &"key_chest"]:
			assert_true(Run.schematics.is_bought(id), "%s: %s" % [c, id])
		assert_false(Run.schematics.is_bought(&"iron_maiden"))


func test_node_json_start_flag() -> void:
	GameAPI.allow_locked = true
	_start(&"butcher")
	for n: Dictionary in Run.snapshot()["schematics"]["nodes"]:
		assert_eq(bool(n["start"]), str(n["id"]) == "sand_cage", str(n["id"]))
