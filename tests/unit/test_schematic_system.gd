extends GutTest
# SchematicSystem po decyzjach autora 21.12.2026: na start zycia schematy wszystkich Maszyn tier I; tier II–III
# tylko z bonusu automatu (test_reel_bonus.gd); zakupu, Stolu kreslarskiego, celow i oferty demona nie ma.

const Recorder := preload("res://tests/fixtures/event_recorder.gd")
## Akcje usuniete 21.12.2026 (Stol kreslarski, oferta schematu, zakup).
const REMOVED := [&"open_drafting", &"pick_offer", &"decline_offer", &"reroll_offer", &"buy_schematic"]

var rec: RefCounted = null


func before_each() -> void:
	DB.balance.override("levels.waves.1.1", 0)  # poziom bez konca: bez Kajdan od fal i bez wygranej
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


func _sch() -> SchematicSystem:
	return Run.schematics


func _tier1() -> Array[StringName]:
	var out: Array[StringName] = []
	for d in SchematicSystem.all_defs():
		if d.tier == 1 and not d.legendary:
			out.append(d.id)
	return out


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


## A: wszystkie Maszyny tier I od startu zycia (zrodlo start, nie „nowe”); tier II+ zamkniete albo kandydaci bonusu.
func test_start_life_all_tier1() -> void:
	var t1 := _tier1()
	assert_gt(t1.size(), 1, "w danych jest wiecej niz jedna Maszyna tier I")
	for id in t1:
		assert_true(_sch().is_bought(id), "%s od startu" % id)
		assert_eq(_sch().bought_source[id], SchematicSystem.SOURCE_START)
		assert_true(Run.machines.is_unlocked(DB.machine(id)), "%s do zbudowania" % id)
	assert_eq(_sch().bought.size(), t1.size(), "tylko tier I")
	assert_eq(_sch().new_ids.size(), 0, "start nie podswietla zakladki")
	assert_eq(_sch().state(&"iron_maiden"), SchematicSystem.STATE_AVAILABLE, "kandydat bonusu")
	assert_eq(_sch().state(&"coil_of_fate"), SchematicSystem.STATE_LOCKED, "tier III bez tier II")
	assert_eq(_sch().state(&"legendary_trial"), SchematicSystem.STATE_LEGENDARY)


func test_start_life_events_and_summary() -> void:
	GameAPI.end_life(&"test")
	rec = Recorder.new(["schematic_bought"])
	GameAPI.start_life({"seed": 52})
	var evs: Array = rec.call(&"of", "schematic_bought")
	assert_eq(evs.size(), _tier1().size())
	for e: Dictionary in evs:
		assert_eq(e["source"], "start")
		assert_eq(int(e["tier"]), 1)
	var s := GameAPI.end_life(&"test")
	assert_eq(s["schematics_bought"], [], "start nie liczy sie do zdobytych")
	assert_false(s.has("goal_progress"), "cele usuniete")
	GameAPI.start_life({"seed": 52})


func test_start_life_each_character() -> void:
	for res: Resource in DB.all(&"characters"):
		GameAPI.end_life(&"test")
		GameAPI.start_life({"seed": 56, "character": String(res.get(&"id"))})
		var start := SchematicSystem.start_machine_id()
		assert_true(_sch().is_bought(start), "%s: Maszyna startowa ma schemat" % res.get(&"id"))
		for id in _tier1():
			assert_true(_sch().is_bought(id))


func test_grant_only_unlocks() -> void:
	var n0 := Run.machines.instances.size()
	rec = Recorder.new(["schematic_bought", "machine_built"])
	var p := _sch().grant(&"iron_maiden", &"reels")
	assert_eq(Run.machines.instances.size(), n0, "schemat tylko odblokowuje (D15)")
	assert_eq(rec.call(&"count", "machine_built"), 0)
	var ev: Dictionary = rec.call(&"of", "schematic_bought")[0]
	assert_eq(ev, p)
	assert_eq(ev["source"], "reels")
	assert_true(ev["free"])
	assert_eq([ev["cost"], ev["crystals"], float(ev["sand_saved_s"]), ev["goal_override"]], [{}, [], 0.0, ""])
	assert_eq(_sch().grant(&"iron_maiden", &"reels"), {}, "drugi raz nic")
	assert_eq(_sch().grant(&"sand_cage", &"reels"), {}, "tier I juz jest")
	assert_eq(_sch().state(&"great_wheel"), SchematicSystem.STATE_AVAILABLE, "tier III po tier II")


## D: akcji Stolu, oferty i zakupu nie ma; decide je odrzuca bez zmiany stanu.
func test_removed_actions_rejected() -> void:
	for a in GameAPI.available_actions():
		assert_false(REMOVED.has(a["id"]), "brak akcji %s" % a["id"])
	Run.blood = 10000
	Run.souls = 10000
	var before := JSON.stringify(Run.snapshot())
	rec = Recorder.new(["schematic_bought", "screen_opened"])
	for id: StringName in REMOVED:
		for params: Dictionary in [{}, {"schematic": "iron_maiden"}]:
			var r := GameAPI.decide({"id": String(id), "params": params})
			assert_false(r["ok"], String(id))
			assert_eq(r["reason"], "not_available")
	assert_eq(rec.call(&"count", "schematic_bought"), 0)
	assert_eq(rec.call(&"count", "screen_opened"), 0)
	assert_eq(Run.screen(), &"")
	assert_eq(JSON.stringify(Run.snapshot()), before, "stan bez zmian")


## D: brak oferty schematu – czas zycia plynie, nic sie nie pojawia; open_offer tylko dla Drobnego Druku.
func test_no_schematic_offer_over_time() -> void:
	Hourglass.add_sand(DB.balance.s_to_ticks(3000.0), &"test")
	Run.effects.set_flag(&"envelopes_disabled", true, &"test")
	rec = Recorder.new(["demon_offer_shown", "schematic_bought"])
	GameAPI.advance(DB.balance.s_to_ticks(1000.0))
	assert_eq(rec.call(&"count", "demon_offer_shown"), 0)
	assert_eq(rec.call(&"count", "schematic_bought"), 0)
	assert_eq(Run.snapshot()["demon"]["offer"], {})
	var ao := _action(&"open_offer", {})
	assert_false(ao["enabled"])
	assert_eq(ao["why_disabled"], GameAPI.WHY_NO_OFFER)
	assert_eq(ao["preview"]["type"], "")


func test_snapshot_schematics() -> void:
	var s: Dictionary = GameAPI.snapshot()["run"]["schematics"]
	assert_eq((s["nodes"] as Array).size(), SchematicSystem.all_defs().size())
	assert_eq((s["bought"] as Array).size(), _tier1().size())
	for k in ["offer", "next_offer_s", "progress", "rerolls", "reroll_price", "offers_shown"]:
		assert_false(s.has(k), "bez pola %s" % k)
	var n: Dictionary = _sch().node_json(SchematicSystem.def_of(&"sand_cage"))
	for k in ["goal", "price", "offered", "can_buy"]:
		assert_false(n.has(k), "node_json bez %s" % k)
	assert_false(bool(n["start"]), "start = tylko Maszyna startowa postaci")
	assert_eq(n["source"], "start", "tier I od startu")
	assert_true(bool(_sch().node_json(SchematicSystem.def_of(SchematicSystem.start_machine_id()))["start"]))
	assert_eq(_sch().node_json(SchematicSystem.def_of(&"iron_maiden"))["source"], "")
	assert_eq(JSON.parse_string(JSON.stringify(s)), JSON.parse_string(JSON.stringify(s)), "typy JSON")


func test_cellar_panel_alert_from_new() -> void:
	var p: Dictionary = CellarPanel.schematics_json()
	assert_false(p["alert"], "start bez alertu")
	assert_eq(int(p["new_count"]), 0)
	_sch().grant(&"iron_maiden", &"reels")
	_sch().grant(&"acid_vat", &"reels")
	p = CellarPanel.schematics_json()
	assert_true(p["alert"])
	assert_eq(int(p["new_count"]), 2)
	assert_eq(p["latest"]["id"], "acid_vat")
	GameAPI.decide({"id": "schematics_mark_seen"})
	assert_false(CellarPanel.schematics_json()["alert"])
	assert_false(CellarPanel.demon_json()["next"].get("kind", "") == "schematic_offer")


func test_known_silhouette_persists_meta() -> void:
	_sch().grant(&"iron_maiden", &"debug")
	GameAPI.end_life(&"test")
	GameAPI.start_life({"seed": 55})
	var n := _sch().node_json(SchematicSystem.def_of(&"iron_maiden"))
	assert_true(n["known"])
	assert_eq(n["state"], "available", "drzewko od nowa – tylko tier I")
	assert_false(_sch().node_json(SchematicSystem.def_of(&"acid_vat"))["known"])


func test_settle_summary() -> void:
	_sch().grant(&"iron_maiden", &"debug")
	var s := GameAPI.end_life(&"test")
	assert_eq(s["schematics_bought"], ["iron_maiden"], "bez schematow startowych")
	assert_gte(float(s["tier2_first_at_s"]), 0.0)
	assert_eq(float(s["tier3_first_at_s"]), -1.0)
	GameAPI.start_life({"seed": 51})


## Stare zapisy zycia: pola oferty, celow i Stolu pomijane.
func test_old_run_save_with_offer_fields_loads() -> void:
	_sch().grant(&"iron_maiden", &"reels")
	var d := Save.run_to_dict()
	var st: Dictionary = JSON.to_native(d["state"])
	var fields: Dictionary = st["systems"]["schematics"]
	fields["offer"] = {"ids": ["acid_vat"], "until_tick": 99}
	fields["next_offer_tick"] = 6000
	fields["progress"] = {"verdict": {"victims": 3, "loot": 0}}
	fields["goal_override"] = {"acid_vat": "offer"}
	fields["rerolls"] = 2
	d["state"] = JSON.from_native(st)
	assert_eq(Save.apply_run_dict(d), "")
	assert_true(_sch().is_bought(&"iron_maiden"))
	assert_false(_sch().is_bought(&"acid_vat"))
	assert_false(GameAPI.snapshot()["run"]["schematics"].has("offer"))


func test_legendary_never_candidate() -> void:
	for d in SchematicSystem.all_defs():
		_sch().grant(d.id, SchematicSystem.SOURCE_DEBUG)
	assert_false(_sch().is_bought(&"legendary_verdict"), "legendarny (poza MVP) nie do zdobycia")
	assert_eq(_sch().state(&"legendary_verdict"), SchematicSystem.STATE_LEGENDARY)
	assert_false(ReelSystem.schematic_candidates().has(&"legendary_verdict"))
