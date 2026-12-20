extends GutTest
# SchematicSystem (M5 §12): Stol kreslarski – stany wezlow, cele D5b (30/60 + lup), zakup (waluty, piasek, Zlom,
# krysztaly z zapasu ogolnego), perki Kreslarza, oferta demona (S3, D4), sylwetki, legendarne. Liczby z danych.

const Recorder := preload("res://tests/fixtures/event_recorder.gd")

var rec: RefCounted = null


func before_each() -> void:
	EventBus.disable_log()
	GameAPI.max_ticks = 0
	Meta.reset()
	GameAPI.start_life({"seed": 51})


func after_each() -> void:
	if rec != null:
		rec.call(&"stop")
		rec = null
	GameAPI.end_life(&"test")
	DB.reset_overrides()
	Meta.reset()


func _b(path: String) -> float:
	return float(DB.balance.get_value(path, 0.0))


func _sch() -> SchematicSystem:
	return Run.schematics


func _kills(family: String, n: int) -> void:
	for i in n:
		EventBus.emit(&"victim_died", {"family": family, "victim": -1, "machine": -1})


func _action(id: StringName, params: Dictionary) -> Dictionary:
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


func test_start_life_only_start_machine() -> void:
	assert_eq(_sch().bought, [&"key_chest"] as Array[StringName], "na start tylko Maszyna startowa (S1)")
	assert_eq(_sch().state(&"sand_cage"), SchematicSystem.STATE_AVAILABLE)
	assert_eq(_sch().state(&"glass_walk"), SchematicSystem.STATE_AVAILABLE)
	assert_eq(_sch().state(&"iron_maiden"), SchematicSystem.STATE_LOCKED, "brak tier I Wyroku")
	assert_eq(_sch().state(&"clock_collar"), SchematicSystem.STATE_GOAL, "Skrzynia kupiona – cel widoczny")
	assert_eq(_sch().state(&"coil_of_fate"), SchematicSystem.STATE_LOCKED)
	assert_eq(_sch().state(&"legendary_trial"), SchematicSystem.STATE_LEGENDARY)
	assert_false(Run.machines.is_unlocked(DB.machine(&"sand_cage")), "budowa dopiero po schemacie")


func test_tier1_available_immediately_and_unlock_only() -> void:
	var p := _sch().price(&"sand_cage")
	assert_eq(int(p["blood"]), int(_b("schematics.cost.tier1.currency")))
	assert_eq(int(p["souls"]), 0)
	assert_eq(int(p["scrap"]), 0, "tier I bez Zlomu (D14)")
	assert_eq(_action(&"buy_schematic", {"schematic": "sand_cage"})["why_disabled"], &"no_blood")
	Run.blood = int(p["blood"])
	var s0 := Run.sand_ticks
	var n0 := Run.machines.instances.size()
	rec = Recorder.new(["schematic_bought", "machine_built"])
	assert_true(GameAPI.decide({"id": "buy_schematic", "params": {"schematic": "sand_cage"}})["ok"])
	assert_eq(Run.blood, 0)
	assert_eq(s0 - Run.sand_ticks, DB.balance.s_to_ticks(_b("schematics.cost.tier1.sand_s")))
	assert_eq(Run.machines.instances.size(), n0, "schemat tylko odblokowuje (D15)")
	assert_eq(rec.call(&"count", "machine_built"), 0)
	assert_eq(rec.call(&"of", "schematic_bought")[0]["source"], "buy")
	var b := _action(&"build_machine", {"machine": "sand_cage"})
	assert_eq(int(b["preview"]["built"]), 0, "BUILT 0")
	assert_true(b["enabled"])


func test_trial_pays_half_half() -> void:
	var p := _sch().price(&"clock_collar")
	var half := ResolveSystem.round_currency(_b("schematics.cost.tier2.currency") * SchematicSystem.TRIAL_SPLIT)
	assert_eq(int(p["blood"]), half)
	assert_eq(int(p["souls"]), half)


func test_tier2_goal_counts_family_victims() -> void:
	_sch().grant(&"sand_cage", &"debug")
	var need := int(_b("schematics.goal_tier2_victims"))
	assert_eq(need, 30, "D5b")
	rec = Recorder.new(["schematic_goal_met"])
	_kills("verdict", need - 1)
	_kills("penance", 5)
	assert_eq(_sch().state(&"iron_maiden"), SchematicSystem.STATE_GOAL)
	assert_eq(int(_sch().node_json(SchematicSystem.def_of(&"iron_maiden"))["goal"]["victims"]), need - 1)
	_kills("verdict", 1)
	assert_eq(_sch().state(&"iron_maiden"), SchematicSystem.STATE_AVAILABLE)
	assert_eq(_sch().state(&"acid_vat"), SchematicSystem.STATE_AVAILABLE, "jeden licznik rodziny")
	var met: Array = rec.call(&"of", "schematic_goal_met").map(func(x: Dictionary) -> String: return x["schematic"])
	assert_eq(met, ["acid_vat", "iron_maiden"])
	assert_eq(rec.call(&"of", "schematic_goal_met")[0]["source"], "progress")


func test_tier3_requires_any_tier2_and_loot() -> void:
	_sch().grant(&"sand_cage", &"debug")
	assert_eq(_sch().state(&"great_wheel"), SchematicSystem.STATE_LOCKED)
	_sch().grant(&"acid_vat", &"debug")
	_kills("verdict", int(_b("schematics.goal_tier3_victims")))
	assert_eq(_sch().state(&"great_wheel"), SchematicSystem.STATE_GOAL, "60 ofiar bez lupu – za malo")
	var m := Run.machines.build(&"sand_cage", true)
	EventBus.emit(&"trophy_dropped", {"machine": m.id, "victim": -1, "kind": "common", "pending": 1})
	assert_eq(_sch().state(&"great_wheel"), SchematicSystem.STATE_AVAILABLE)


func test_buy_costs_all_resources_and_chosen_crystal() -> void:
	_sch().grant(&"sand_cage", &"debug")
	_sch().goal_override[&"acid_vat"] = "test"
	var p := _sch().price(&"acid_vat")
	assert_eq(int(p["crystals"]), 1, "tier II z Seria – 1 krysztal")
	Run.blood = int(p["blood"])
	Run.souls = int(p["souls"])
	Run.scrap = int(p["scrap"])
	Run.add_crystal(&"quartz", 1, &"test", true)
	assert_eq(_sch().can_buy(&"acid_vat")["why"], &"no_crystal", "zapas machines_only nie placi za schemat (S4)")
	Run.add_crystal(&"garnet", 1, &"test")
	Run.add_crystal(&"quartz", 1, &"test")
	var bad := GameAPI.decide({"id": "buy_schematic", "params": {"schematic": "acid_vat", "crystals": ["onyx"]}})
	assert_false(bad["ok"])
	assert_eq(bad["reason"], "bad_crystals")
	assert_eq(Run.scrap, int(p["scrap"]), "zly wybor niczego nie pobiera")
	var s0 := Run.sand_ticks
	var r := GameAPI.decide({"id": "buy_schematic", "params": {"schematic": "acid_vat", "crystals": ["garnet"]}})
	assert_true(r["ok"])
	assert_eq([Run.blood, Run.souls, Run.scrap], [0, 0, 0])
	assert_eq(s0 - Run.sand_ticks, DB.balance.s_to_ticks(float(p["sand_s"])))
	assert_eq(Run.crystal_count(&"garnet"), 0, "wybrany krysztal")
	assert_eq(Run.crystal_count(&"quartz"), 2, "Kwarc zostal (oba zapasy)")
	assert_eq(r["result"]["crystals"], ["garnet"])


func test_tier1_schematic_no_sand() -> void:
	assert_eq(_b("schematics.cost.tier1.sand_s"), 0.0, "P-032: tier I bez piasku")
	assert_eq(float(_sch().price(&"sand_cage")["sand_s"]), 0.0)
	assert_eq(float(_action(&"buy_schematic", {"schematic": "sand_cage"})["cost"]["sand_s"]), 0.0, "UI czyta koszt akcji")


func test_workshop_discounts_schematic_sand() -> void:
	var base := _b("schematics.cost.tier2.sand_s")
	var tier3 := _b("schematics.cost.tier3.sand_s")
	assert_almost_eq(float(_sch().price(&"iron_maiden")["sand_s"]), base, 0.0001)
	Run.add_keys(1, &"test")
	assert_true(GameAPI.decide({"id": "use_key", "params": {"target": "workshop"}})["ok"])
	var mult := _b("backroom.workshop_schematic_sand_mult")
	assert_almost_eq(mult, 0.85, 0.0001, "P-036: −15% jak budowa (D14b)")
	var p := _sch().price(&"iron_maiden")
	assert_almost_eq(float(p["sand_s"]), base * mult, 0.0001, "tier II 1:15 → 1:03,75")
	assert_almost_eq(float(_sch().price(&"coil_of_fate")["sand_s"]), tier3 * mult, 0.0001, "tier III")
	assert_almost_eq(float(_action(&"buy_schematic", {"schematic": "iron_maiden"})["cost"]["sand_s"]), base * mult,
		0.0001, "koszt akcji (UI) juz po znizce")
	assert_eq(float(_sch().price(&"sand_cage")["sand_s"]), 0.0, "tier I zostaje 0")
	assert_eq(int(p["blood"]), ResolveSystem.round_currency(_b("schematics.cost.tier2.currency")), "waluty bez zmian")
	assert_eq(int(p["scrap"]), int(_b("schematics.cost.tier2.scrap")), "Zlom bez zmian")
	assert_eq(Run.effects.active_chips().size(), 1, "jeden zeton Warsztatu")
	# Palec z Kaplicy nie dziala na schematy (decyzja autora 2026-11-03).
	Run.effects.add_mod(&"build_sand_mult", &"mult", 1.25, &"sacrifice:finger")
	assert_almost_eq(float(_sch().price(&"iron_maiden")["sand_s"]), base * mult, 0.0001, "Palec – tylko budowa")
	# zakup: pobrany piasek = cena po znizce, sand_saved_s w zdarzeniu
	_sch().grant(&"sand_cage", &"debug")
	_sch().goal_override[&"iron_maiden"] = "test"
	Run.blood = int(p["blood"])
	Run.souls = int(p["souls"])
	Run.scrap = int(p["scrap"])
	var s0 := Run.sand_ticks
	var r := GameAPI.decide({"id": "buy_schematic", "params": {"schematic": "iron_maiden"}})
	assert_true(r["ok"])
	assert_eq(s0 - Run.sand_ticks, DB.balance.s_to_ticks(base * mult))
	assert_almost_eq(float(r["result"]["sand_saved_s"]), base - base * mult, 0.0001)


func test_auto_crystal_order() -> void:
	Run.add_crystal(&"opal", 1, &"test")
	Run.add_crystal(&"quartz", 1, &"test")
	assert_eq(_sch().choose_crystals(1), [&"quartz"] as Array[StringName], "najtansze najpierw (crystal_auto_order)")
	assert_eq(_sch().choose_crystals(3), [] as Array[StringName], "za malo")


func test_cheaper_ink() -> void:
	var before := _sch().price(&"iron_maiden")
	Run.effects.add_mod(&"schematic_cost_currency_mult", &"mult", 0.85, &"perk:cheaper_ink")
	var after := _sch().price(&"iron_maiden")
	assert_eq(int(after["blood"]), ResolveSystem.round_currency(_b("schematics.cost.tier2.currency") * 0.85))
	assert_eq(float(after["sand_s"]), float(before["sand_s"]), "piasek bez zmian")
	assert_eq(int(after["scrap"]), int(before["scrap"]), "Zlom bez zmian")


func test_remembered_drawing_chosen_family() -> void:
	GameAPI.end_life(&"test")
	Meta.perks_owned = [&"remembered_drawing"]
	Meta.perk_choices = {"remembered_drawing": "verdict"}
	rec = Recorder.new(["schematic_goal_met"])
	GameAPI.start_life({"seed": 52})
	assert_true(_sch().goal_met(&"iron_maiden"))
	assert_true(_sch().goal_met(&"acid_vat"))
	assert_false(_sch().goal_met(&"clock_collar"))
	assert_eq(_sch().state(&"iron_maiden"), SchematicSystem.STATE_LOCKED, "cel – nie schemat (S5)")
	assert_eq(rec.call(&"of", "schematic_goal_met")[0]["source"], "perk:remembered_drawing")


func test_remembered_drawing_default_start_family() -> void:
	GameAPI.end_life(&"test")
	Meta.perks_owned = [&"remembered_drawing"]
	GameAPI.start_life({"seed": 53})
	assert_eq(_sch().state(&"clock_collar"), SchematicSystem.STATE_AVAILABLE, "rodzina Maszyny startowej (ROBOCZE)")


func test_choose_perk_option_between_lives() -> void:
	GameAPI.end_life(&"test")
	assert_false(_action(&"choose_perk_option", {"perk": "remembered_drawing", "option": "penance"})["enabled"])
	Meta.perks_owned = [&"remembered_drawing"]
	var r := GameAPI.decide({"id": "choose_perk_option", "params": {"perk": "remembered_drawing", "option": "penance"}})
	assert_true(r["ok"])
	assert_eq(Meta.perk_choices["remembered_drawing"], "penance")
	assert_eq(_action(&"choose_perk_option", {"perk": "remembered_drawing", "option": "penance"})["why_disabled"],
		&"chosen")
	assert_eq(Meta.to_dict()["perk_choices"], {"remembered_drawing": "penance"})


func test_torn_corner_progress() -> void:
	GameAPI.end_life(&"test")
	Meta.perks_owned = [&"torn_corner"]
	Meta.last_life_top_family = &"penance"
	GameAPI.start_life({"seed": 54})
	assert_eq(int(_sch().progress[&"penance"]["victims"]), int(Run.effects.stat(&"schematic_goal_tier2_progress_add")))
	assert_gt(int(_sch().progress[&"penance"]["victims"]), 0)
	assert_eq(int(_sch().progress[&"verdict"]["victims"]), 0)


func test_settle_sets_top_family_and_summary() -> void:
	_kills("penance", 3)
	_kills("verdict", 2)
	_sch().grant(&"sand_cage", &"debug")
	var s := GameAPI.end_life(&"test")
	assert_eq(Meta.last_life_top_family, &"penance")
	assert_eq(s["schematics_bought"], ["sand_cage"], "bez Maszyny startowej")
	assert_eq(float(s["tier2_first_at_s"]), -1.0)
	assert_eq(int(s["goal_progress"]["penance"]["victims"]), 3)


func test_offer_at_5min_then_every_10() -> void:
	Hourglass.add_sand(DB.balance.s_to_ticks(3000.0), &"test")
	rec = Recorder.new(["schematic_offer_shown", "schematic_offer_expired", "demon_speech"])
	GameAPI.advance(DB.balance.s_to_ticks(_b("schematics.offer_first_s")) - 2)
	assert_eq(rec.call(&"count", "schematic_offer_shown"), 0)
	GameAPI.advance(2)
	assert_eq(rec.call(&"count", "schematic_offer_shown"), 1, "5:00")
	assert_true(_sch().has_offer())
	assert_almost_eq(_sch().offer_left_s(), _b("schematics.offer_ttl_s"), 0.06)
	var offers: Array = rec.call(&"of", "demon_speech").filter(func(x: Dictionary) -> bool: return x["kind"] == "offer")
	assert_eq(offers.size(), 1, "przycisk oferty na dolnym pasku")
	GameAPI.advance(DB.balance.s_to_ticks(_b("schematics.offer_ttl_s")) + 1)
	assert_false(_sch().has_offer())
	assert_eq(rec.call(&"count", "schematic_offer_expired"), 1)
	GameAPI.advance(DB.balance.s_to_ticks(_b("schematics.offer_every_s")))
	assert_eq(rec.call(&"count", "schematic_offer_shown"), 2, "15:00")


func test_offer_three_different_families_only_buyable() -> void:
	_sch().grant(&"sand_cage", &"debug")
	_sch().grant(&"glass_walk", &"debug")
	var o := _sch().make_offer()
	var fams := {}
	for c: Variant in o["cards"]:
		fams[c["family"]] = true
		assert_gte(int(c["tier"]), 2)
		assert_true(_sch().prereq_ok(SchematicSystem.def_of(StringName(c["id"]))))
	assert_eq(fams.size(), 3)


func test_offer_fewer_cards_when_family_empty() -> void:
	var o := _sch().make_offer()
	assert_eq((o["cards"] as Array).size(), 1, "tylko Proba ma kupiony tier I")
	assert_eq(o["cards"][0]["family"], "trial")


func test_offer_deterministic_same_seed() -> void:
	_sch().grant(&"sand_cage", &"debug")
	_sch().grant(&"glass_walk", &"debug")
	var a: Array = _sch().make_offer()["ids"]
	GameAPI.end_life(&"test")
	GameAPI.start_life({"seed": 51})
	_sch().grant(&"sand_cage", &"debug")
	_sch().grant(&"glass_walk", &"debug")
	assert_eq(_sch().make_offer()["ids"], a)


func test_pick_tier2_free_tier3_pays() -> void:
	_sch().make_offer()
	var card: Dictionary = _sch().offer_cards()[0]
	assert_eq(card["id"], "clock_collar")
	assert_true(card["free"], "tier II z oferty darmowy (D4)")
	assert_true(GameAPI.decide({"id": "open_offer"})["ok"])
	assert_false(Hourglass.is_paused(), "D237: oferta nie pauzuje")
	var b0 := Run.blood
	var r := GameAPI.decide({"id": "pick_offer", "params": {"schematic": "clock_collar"}})
	assert_true(r["ok"])
	assert_true(_sch().is_bought(&"clock_collar"))
	assert_eq(Run.blood, b0)
	assert_false(_sch().has_offer())
	assert_false(Hourglass.is_paused(), "ekran oferty zamkniety")
	assert_true(Run.demon.current.is_empty() or Run.demon.current["kind"] != DemonSystem.KIND_OFFER)
	# tier III – cel pominiety, platny
	_sch().offer = {"ids": ["coil_of_fate"], "until_tick": Run.life_time_ticks + 100}
	assert_false(_sch().offer_cards()[0]["free"])
	GameAPI.decide({"id": "pick_offer", "params": {"schematic": "coil_of_fate"}})
	assert_eq(_sch().state(&"coil_of_fate"), SchematicSystem.STATE_AVAILABLE)
	assert_false(_sch().is_bought(&"coil_of_fate"))
	assert_gt(int(_sch().price(&"coil_of_fate")["blood"]), 0)


func test_decline_offer() -> void:
	_sch().make_offer()
	rec = Recorder.new(["schematic_offer_declined"])
	assert_true(GameAPI.decide({"id": "decline_offer"})["ok"])
	assert_false(_sch().has_offer())
	assert_eq(rec.call(&"count", "schematic_offer_declined"), 1)
	assert_false(GameAPI.decide({"id": "decline_offer"})["ok"], "brak oferty")
	assert_eq(_action(&"reroll_offer", {})["why_disabled"], SchematicSystem.WHY_NO_OFFER, "reroll bez oferty")


func test_known_silhouette_persists_meta() -> void:
	_sch().grant(&"iron_maiden", &"debug")
	GameAPI.end_life(&"test")
	GameAPI.start_life({"seed": 55})
	var n := _sch().node_json(SchematicSystem.def_of(&"iron_maiden"))
	assert_true(n["known"])
	assert_eq(n["state"], "locked", "drzewko puste poza startowa")
	assert_false(_sch().node_json(SchematicSystem.def_of(&"acid_vat"))["known"])


func test_legendary_locked() -> void:
	var a := _action(&"buy_schematic", {"schematic": "legendary_verdict"})
	assert_false(a["enabled"])
	assert_eq(a["why_disabled"], &"legendary")
	assert_false(GameAPI.decide({"id": "buy_schematic", "params": {"schematic": "legendary_verdict"}})["ok"])


func test_disabled_buy_not_available() -> void:
	var r := GameAPI.decide({"id": "buy_schematic", "params": {"schematic": "iron_maiden"}})
	assert_eq(r["reason"], "not_available")
	assert_eq(r["result"]["why_disabled"], "locked")


func test_open_drafting_does_not_pause() -> void:
	assert_true(GameAPI.decide({"id": "open_drafting"})["ok"])
	assert_false(Hourglass.is_paused(), "D237: Stol nie pauzuje")
	assert_true(GameAPI.decide({"id": "close_screen"})["ok"])
	assert_false(Hourglass.is_paused())


func test_open_drafting_schematic_param() -> void:
	var got: Array = []
	var cb := func(p: Dictionary) -> void: got.append(p)
	EventBus.screen_opened.connect(cb)
	var r := GameAPI.decide({"id": "open_drafting", "params": {"schematic": "iron_maiden"}})
	assert_true(r["ok"])
	assert_eq(r["result"]["schematic"], "iron_maiden")
	assert_true(GameAPI.decide({"id": "close_screen"})["ok"])
	assert_true(GameAPI.decide({"id": "open_drafting", "params": {"schematic": "no_such_node"}})["ok"])
	assert_true(GameAPI.decide({"id": "close_screen"})["ok"])
	assert_true(GameAPI.decide({"id": "open_drafting"})["ok"])
	EventBus.screen_opened.disconnect(cb)
	assert_eq(got.size(), 3)
	assert_eq(got[0], {"id": "drafting", "machine": "", "schematic": "iron_maiden"})
	assert_eq(got[1]["schematic"], "", "nieznany wezel -> pusty")
	assert_eq(got[2]["schematic"], "", "bez parametru")


func test_snapshot_schematics() -> void:
	var s: Dictionary = GameAPI.snapshot()["run"]["schematics"]
	assert_eq((s["nodes"] as Array).size(), 15)
	assert_eq(s["bought"], ["key_chest"])
	assert_eq(s["offer"], {})
	assert_almost_eq(float(s["next_offer_s"]), _b("schematics.offer_first_s"), 0.06)
	assert_eq(JSON.parse_string(JSON.stringify(s)), JSON.parse_string(JSON.stringify(s)), "typy JSON")


# v3: oferta pelnoekranowa z paskiem czasu – left_s i ttl_s w snapshot.
func test_offer_snapshot_has_ttl() -> void:
	Run.tutorial.skip_all()
	Run.demon.clear()
	_sch().make_offer()
	assert_true(_sch().has_offer())
	var o: Dictionary = Run.snapshot()["schematics"]["offer"]
	var ttl := float(DB.balance.get_value("schematics.offer_ttl_s", 0.0))
	assert_eq(float(o["ttl_s"]), ttl)
	assert_almost_eq(float(o["left_s"]), ttl, 0.06)
	GameAPI.advance(DB.balance.s_to_ticks(5.0))
	o = Run.snapshot()["schematics"]["offer"]
	assert_almost_eq(float(o["left_s"]), ttl - 5.0, 0.06, "pasek maleje, ttl stale")
	assert_eq(float(o["ttl_s"]), ttl)
