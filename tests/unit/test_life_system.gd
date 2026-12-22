extends GutTest
## M3 §12: LifeSystem – wzor Blizn, Borrowed Minute, premie, Blizny znalezione, machines_known, stan miedzy zyciami.

const LegacyBalance := preload("res://tests/fixtures/legacy_balance.gd")

const PerkTree := preload("res://tests/fixtures/perk_tree.gd")
const Recorder := preload("res://tests/fixtures/event_recorder.gd")

var tree: PerkTree
var rec: Recorder


func before_each() -> void:
	DB.balance.override("levels.waves.1.1", 0)  # poziom bez konca: bez Kajdan od fal i bez wygranej
	LegacyBalance.apply()  # Z24/Z25/D227 neutralnie – test starej mechaniki
	EventBus.disable_log()
	GameAPI.end_life(&"test")
	GameAPI.max_ticks = 0
	Meta.reset()
	tree = PerkTree.new()
	tree.install()
	rec = Recorder.new(["borrowed_minute_used", "sand_added", "scar_found", "scars_changed", "life_settled",
		"demon_speech", "tutorial_shown"])


func after_each() -> void:
	rec.stop()
	GameAPI.end_life(&"test")
	tree.restore()
	DB.reload()
	Meta.reset()


## Zycie bez zadnej decyzji do 0 piasku.
func _idle_life(life_seed: int = 1, start_sand: float = -1.0) -> Dictionary:
	var opts := {"seed": life_seed}
	if start_sand > 0.0:
		opts["overrides"] = {"hourglass.start_sand": start_sand}
	GameAPI.start_life(opts)
	while Run.is_alive:
		GameAPI.advance(DB.balance.s_to_ticks(10.0))
	return GameAPI.last_summary


func test_settle_scars_formula() -> void:
	# 9 min bez pauz (start_sand max 600 w rejestrze): floor(9 × scars_per_minute) Blizn za czas (P-025: 2.0 do M9);
	# premii brak (bezczynne zycie: 0 Ocalonych, 0 ofiar, 0 Maszyn).
	# M9: lata z czasu wylaczone – ten test liczy tylko minuty (Lata: test_settle_scars_years).
	DB.balance.override("years.time_rates", [[0, 0.0]])
	var k := float(DB.balance.get_value("life.scars_per_minute"))
	var n := floori(9 * k)
	var s := _idle_life(1, 540.0)
	assert_eq(s["reason"], "sand_out")
	assert_almost_eq(float(s["time_s"]), 540.0, 0.001)
	assert_eq(s["scars_time"], n)
	assert_eq(s["scars_years"], 0)
	assert_eq(s["scars_bonus"], 0)
	assert_eq(s["scars_found"], 0)
	assert_eq(s["scars_total"], n)
	assert_eq(s["scars_gained"], n)
	assert_eq(s["scars_before"], 0)
	assert_eq(s["scars_after"], n)
	assert_eq(Meta.scars, n)
	assert_eq(Meta.lives_played, 1)
	assert_eq(s["scar_rows"][0], {"id": "minutes", "label_key": "SCARS_MINUTES_FMT", "args": {"m": 9, "k": k},
		"scars": n})
	assert_eq(rec.of("scars_changed")[0], {"delta": n, "scars": n, "source": "life"})
	DB.balance.override("life.scars_per_minute", 0.5)
	var s2 := _idle_life(2, 540.0)
	assert_eq(s2["scars_time"], 4, "mnoznik z danych (sweep Analityka): floor(9 × 0.5)")
	assert_eq(Meta.scars, n + 4)


## M9 (D69, D105): Blizny = floor(minuty × 1,0) + floor(lata × 0,5); lata z czasu 1/min -> 9 min = 9 lat -> 4.
func test_settle_scars_years() -> void:
	DB.balance.override("years.enabled", true)  # 21.12.2026: Lata wylaczone w danych – test starej mechaniki
	assert_almost_eq(float(DB.balance.get_value("life.scars_per_minute")), 1.0, 0.0001, "D69: wraca 1,0")
	var py := float(DB.balance.get_value("life.scars_per_year"))
	var s := _idle_life(1, 540.0)
	assert_eq(float(s["years"]), 9.0, "1 rok / min")
	assert_eq(s["scars_years"], floori(9 * py))
	assert_eq(s["scars_time"], 9)
	assert_eq(s["scars_total"], 9 + floori(9 * py))
	assert_true((s["scar_rows"] as Array).any(func(r: Dictionary) -> bool: return r["id"] == "years"))
	assert_eq(Meta.best_years, 9.0)


func test_settle_floors_partial_minutes() -> void:
	DB.balance.override("life.scars_per_minute", 1.0)
	var s := _idle_life(1, 179.0)
	assert_eq(s["scars_time"], 2, "2:59 przy 1/min → 2 Blizny (floor, nie round)")


func test_borrowed_minute_once() -> void:
	Meta.perks_owned = [&"borrowed_minute"]
	GameAPI.start_life({"seed": 1, "overrides": {"hourglass.start_sand": 60}})
	GameAPI.advance(DB.balance.s_to_ticks(60.0))
	assert_true(Run.is_alive, "Borrowed Minute ratuje przy 0:00")
	assert_almost_eq(Hourglass.sand_s(), 60.0, 0.06)
	assert_eq(rec.count("borrowed_minute_used"), 1)
	var used: Dictionary = rec.of("borrowed_minute_used")[0]
	assert_eq(used["source"], "perk:borrowed_minute")
	assert_almost_eq(float(used["amount_s"]), 60.0, 0.001)
	assert_eq(used["left"], 0)
	assert_eq(rec.of("sand_added")[-1]["source"], "perk:borrowed_minute")
	var said: Array = rec.of("demon_speech").filter(func(x: Dictionary) -> bool: return x["kind"] != "tutorial")
	assert_eq(said.size(), 0, "21.12.2026: demon nie komentuje Borrowed Minute")
	GameAPI.advance(DB.balance.s_to_ticks(61.0))
	assert_false(Run.is_alive, "drugie zero – smierc")
	assert_eq(rec.count("borrowed_minute_used"), 1)
	assert_almost_eq(float(GameAPI.last_summary["time_s"]), 120.0, 0.06)


func test_borrowed_minute_resets_each_life() -> void:
	Meta.perks_owned = [&"borrowed_minute"]
	_idle_life(1, 60.0)
	_idle_life(2, 60.0)
	assert_eq(rec.count("borrowed_minute_used"), 2, "raz na kazde zycie")


func test_no_rescue_without_perk() -> void:
	var s := _idle_life(1, 60.0)
	assert_eq(rec.count("borrowed_minute_used"), 0)
	assert_almost_eq(float(s["time_s"]), 60.0, 0.06)


func test_first_bonuses() -> void:
	GameAPI.start_life({"seed": 3})
	Run.life.victims_processed = 4
	Run.survivors.survivors_total = 1
	Run.machines.built_count = 3
	GameAPI.end_life(&"test")
	var s := GameAPI.last_summary
	var ids: Array = s["first_bonuses"].map(func(b: Dictionary) -> String: return b["id"])
	assert_eq(ids, ["first_survivor", "no_wrong_currency", "three_machines"])
	assert_eq(s["scars_bonus"], 6)
	assert_eq(s["scar_rows"].size(), 4, "minuty + 3 premie")
	GameAPI.start_life({"seed": 4})
	Run.life.victims_processed = 4
	Run.life.wrong_currency = 1
	GameAPI.end_life(&"test")
	assert_eq(GameAPI.last_summary["first_bonuses"], [], "zla waluta i 0 Ocalonych – bez premii")


func test_wrong_currency_counted_from_events() -> void:
	GameAPI.start_life({"seed": 3})
	EventBus.emit(&"victim_died", {"machine": 0, "reason": "wrong_currency"})
	EventBus.emit(&"victim_spared", {"machine": 0, "reason": ""})
	EventBus.emit(&"trial_resolved", {"survived": true})
	EventBus.emit(&"trial_resolved", {"survived": false})
	assert_eq(Run.life.victims_processed, 2)
	assert_eq(Run.life.wrong_currency, 1)
	assert_eq(Run.life.trials_won, 1)
	assert_eq(Run.life.trials_total, 2)
	GameAPI.end_life(&"test")
	assert_eq(GameAPI.last_summary["trials_won"], 1)
	assert_eq(Meta.totals["trials_won"], 1)


func test_scar_found_sources() -> void:
	DB.balance.override("life.scar_sources", [
		{"id": "first_trial_won", "amount": 1, "event": "trial_resolved", "where": {"survived": true}, "nth": 1},
		{"id": "tenth_kill", "amount": 1, "event": "victim_died", "nth": 3},
	])
	GameAPI.start_life({"seed": 3})
	EventBus.emit(&"trial_resolved", {"survived": false, "machine": 1})
	EventBus.emit(&"trial_resolved", {"survived": true, "machine": 1})
	EventBus.emit(&"trial_resolved", {"survived": true, "machine": 1})
	for i in 4:
		EventBus.emit(&"victim_died", {"machine": 2})
	var found := rec.of("scar_found")
	assert_eq(found.size(), 2)
	assert_eq(found[0], {"amount": 1, "source": "first_trial_won", "total": 1, "machine": 1})
	assert_eq(found[1]["source"], "tenth_kill")
	assert_eq(Run.snapshot()["scars_found"], 2, "snapshot (boty) – w HUD bez licznika (B4)")
	GameAPI.end_life(&"test")
	var s := GameAPI.last_summary
	assert_eq(s["scars_found"], 2)
	assert_eq(s["scar_rows"][-1], {"id": "found", "label_key": "SCARS_FOUND", "args": {}, "scars": 2})
	assert_eq(s["scars_total"], int(s["scars_time"]) + int(s["scars_bonus"]) + 2)


func test_scar_sources_alembic_m6() -> void:
	var ids: Array = (DB.balance.get_value("life.scar_sources", []) as Array).map(func(e: Dictionary) -> String:
		return str(e.get("id", "")))
	assert_eq(ids, ["alembic_onyx", "alembic_opal", "trophy_special"], "D6: Alembik (M6); specjalne Trofeum (M7)")


func test_machines_known_union() -> void:
	GameAPI.start_life({"seed": 1})
	assert_true(Meta.machines_known.has(&"key_chest"), "Maszyna startowa tez trafia do wiedzy")
	Run.scrap = 50
	Run.schematics.grant(&"sand_cage", &"debug")
	GameAPI.decide({"id": "build_machine", "params": {"machine": "sand_cage"}})
	GameAPI.end_life(&"test")
	assert_true(Meta.machines_known.has(&"sand_cage"))
	assert_eq(Meta.machines_known.count(&"sand_cage"), 1)


func test_state_between_lives_actions() -> void:
	Meta.characters_unlocked = [&"condemned", &"butcher"] as Array[StringName]  # bez planszy odblokowania po 1. zyciu
	_idle_life(1, 60.0)
	assert_eq(GameAPI.state, &"between_lives")
	var ids: Array = []
	for a in GameAPI.available_actions():
		if a["enabled"]:
			ids.append(String(a["id"]))
	assert_true(ids.has("begin_life"))
	assert_true(ids.has("open_scar_tree"))
	assert_false(ids.has("place_victim"))
	assert_false(ids.has("noop"), "w zyciu – tylko akcje zycia")
	var snap := GameAPI.snapshot()
	assert_eq(snap["screen"], "life_summary")
	assert_eq(snap["summary"]["life"], 1)


func test_death_line_flavor_after_first_summary() -> void:
	var s1 := _idle_life(1, 60.0)
	assert_eq(s1["demon_key"], "TUT_FIRST_SUMMARY")
	assert_eq(s1["demon_flag"], "FIRST_SUMMARY")
	var s2 := _idle_life(2, 60.0)
	assert_true(String(s2["demon_key"]).begins_with("DEMON_DEATH_"))
	var n := int(String(s2["demon_key"]).trim_prefix("DEMON_DEATH_"))
	assert_between(n, 1, int(DB.balance.get_value("life.death_lines", 0)))


func test_flavor_stream_does_not_touch_game_state() -> void:
	# Ten sam seed – snapshot zycia identyczny niezaleznie od tego, ile razy losowal strumien flavor.
	GameAPI.start_life({"seed": 11})
	GameAPI.advance(200)
	var a := Run.snapshot()
	GameAPI.end_life(&"test")
	Meta.tutorial_flags = {}
	GameAPI.start_life({"seed": 11})
	for i in 50:
		Rng.randi_range(&"flavor", 1, 5)
	GameAPI.advance(200)
	var b := Run.snapshot()
	for k in ["life", "speech", "tutorial"]:  # numer zycia i dymki przeniesione z poprzedniego testu – poza porownaniem
		a.erase(k)
		b.erase(k)
	assert_eq(JSON.stringify(a), JSON.stringify(b))


func test_best_life_and_totals() -> void:
	_idle_life(1, 90.0)
	assert_almost_eq(Meta.best_life_s, 90.0, 0.06)
	assert_true(GameAPI.last_summary["new_best"])
	_idle_life(2, 60.0)
	assert_false(GameAPI.last_summary["new_best"])
	assert_almost_eq(Meta.best_life_s, 90.0, 0.06)
	assert_eq(Meta.totals["lives"], 2)


func test_settle_summary_is_json() -> void:
	var s := _idle_life(1, 60.0)
	var back: Variant = JSON.parse_string(JSON.stringify(s))
	assert_true(back is Dictionary)
	assert_eq((back as Dictionary).size(), s.size())
