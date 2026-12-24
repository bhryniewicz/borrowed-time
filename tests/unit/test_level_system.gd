extends GutTest
# Poziomy trudnosci Kregow (decyzje autora 21.12 i 26.12.2026, LevelSystem): wszystko otwarte od startu, bez planszy
# Kregu, cel = pierwszy niezamkniety, powtorki, wygrana ostatnia fala, tempo piasku, Kajdany od numeru fali, rekordy,
# migracja zapisu 6 → 7, ksztalt snapshot.levels, wylaczone Lata i martwa tresc.

const Recorder := preload("res://tests/fixtures/event_recorder.gd")
const Flow := preload("res://tests/fixtures/flow.gd")

var rec: RefCounted = null


func before_each() -> void:
	EventBus.disable_log()
	GameAPI.end_life(&"test")
	Flow.reset_between()
	GameAPI.max_ticks = 0
	GameAPI.sim_mode = true
	GameAPI.forced_circle = 0
	GameAPI.forced_level = 0
	Meta.reset()
	# Bez plansz postaci.
	Meta.characters_unlocked = [&"condemned", &"butcher", &"penitent", &"gambler", &"clockmaker"] as Array[StringName]


func after_each() -> void:
	if rec != null:
		rec.call(&"stop")
		rec = null
	GameAPI.end_life(&"test")
	GameAPI.forced_circle = 0
	GameAPI.forced_level = 0
	DB.reset_overrides()
	Meta.reset()


func _begin(circle: int, level: int) -> Dictionary:
	return GameAPI.decide({"id": "begin_life", "params": {"circle": circle, "level": level, "seed": 7}})


## Zycie na poziomie zakonczone wygrana (fale przeskoczone).
func _close(circle: int, level: int) -> Dictionary:
	assert_true(_begin(circle, level)["ok"], "%d:%d" % [circle, level])
	Run.chute.waves = LevelSystem.waves(circle, level)
	Run.chute.wave_left_ticks = 1
	GameAPI.advance(2)
	assert_false(Run.is_alive, "ostatnia fala minela – koniec zycia")
	return GameAPI.last_summary


func _why(circle: int, level: int) -> String:
	return str((_begin(circle, level)["result"] as Dictionary).get("why_disabled", ""))


func test_data_valid() -> void:
	assert_eq(DB.validate().filter(func(m: String) -> bool:
		return m.contains("levels.json") or m.contains("LevelSystem")), [])
	assert_eq(DB.circle_count(), 9)
	assert_eq(LevelSystem.level_count(), 3)


func test_everything_open_from_start() -> void:
	assert_eq(_why(DB.circle_count() + 1, 1), "unknown_level")
	assert_eq(_why(1, LevelSystem.level_count() + 1), "unknown_level")
	assert_false(Run.is_alive)
	for id: StringName in [&"begin_life", &"choose_level"]:
		var listed := GameAPI.available_actions().filter(func(a: Dictionary) -> bool:
			return a["id"] == id and (a["params"] as Dictionary).has("level"))
		assert_eq(listed.size(), DB.circle_count() * LevelSystem.level_count(), String(id))
		assert_true(listed.all(func(a: Dictionary) -> bool: return bool(a["enabled"])), String(id))
	assert_true(_begin(9, 3)["ok"], "ostatni poziom na swiezym koncie")
	assert_eq([Run.circle, Run.level], [9, 3])


func test_target_follows_game_order() -> void:
	assert_eq(LevelSystem.target(), {"circle": 1, "level": 1})
	_close(2, 1)
	assert_eq(LevelSystem.target(), {"circle": 1, "level": 1}, "wczesniejszy niezamkniety pierwszy")
	rec = Recorder.new(["level_closed", "circle_done"])
	_close(1, 1)
	assert_eq(LevelSystem.target(), {"circle": 1, "level": 2})
	_close(1, 2)
	var s := _close(1, 3)
	assert_true(bool(s["circle_done"]))
	assert_eq(LevelSystem.target(), {"circle": 2, "level": 2}, "2:1 juz zamkniety")
	assert_eq(rec.call(&"count", "level_closed"), 3)
	assert_eq(rec.call(&"of", "circle_done"), [{"circle": 1}])
	Meta.circle_unlocked = DB.circle_count()
	for lv in range(1, LevelSystem.level_count() + 1):
		Meta.levels_closed.append(LevelSystem.key(DB.circle_count(), lv))
	assert_eq(LevelSystem.target(), {"circle": 9, "level": 3}, "wszystko zamkniete – ostatni")


func test_repeat_closed_level() -> void:
	_close(1, 1)
	rec = Recorder.new(["level_closed"])
	var s := _close(1, 1)
	assert_true(bool(s["won"]))
	assert_false(bool(s["first_close"]))
	assert_eq(rec.call(&"of", "level_closed")[0]["first"], false)
	assert_eq(Meta.levels_closed, ["1:1"] as Array[String])
	assert_eq(LevelSystem.target(), {"circle": 1, "level": 2}, "powtorka nie zmienia celu")


func test_no_circle_plate_after_life() -> void:
	Meta.levels_closed = ["1:1", "1:2"] as Array[String]
	var s := _close(1, 3)
	assert_true(bool(s["circle_done"]))
	assert_eq(int(s["circle_unlocked"]), 0)
	assert_eq(GameAPI.snapshot()["screen"], "life_summary")
	assert_eq(GameAPI.snapshot()["start_flow"]["circles_pending"], [])
	assert_false(GameAPI.decide({"id": "continue_unlock"})["ok"], "nie ma czego domykac")
	assert_true(_begin(2, 1)["ok"])


func test_character_plate_then_summary() -> void:
	Meta.levels_closed = ["1:1", "1:2"] as Array[String]
	Meta.characters_unlocked = [&"condemned"] as Array[StringName]
	Meta.scars = ShareTrackSystem.threshold("person", &"butcher")
	_close(1, 3)
	assert_eq(GameAPI.between_screen, GameAPI.SCREEN_CHARACTER_UNLOCK)
	Flow.skip_unlocks()
	assert_eq(GameAPI.between_screen, GameAPI.SCREEN_LIFE_SUMMARY, "po postaciach od razu raport")


## Zapis z czasow plansz Kregow: kolejka w slowniku jest pomijana, zaliczone poziomy zostaja.
func test_old_save_with_circle_queue() -> void:
	Meta.load_from_dict({"schema": 10, "circle_unlocked": 2, "levels_closed": ["1:1", "1:2", "1:3"],
		"last_circle": 1, "last_level": 3, "pending_circles": [2], "circles_pending": [2]})
	assert_false(StartFlow.unlock_pending())
	assert_false(Meta.to_dict().has("pending_circles"))
	assert_true(LevelSystem.is_done(1))
	assert_true(GameAPI.decide({"id": "next_life"})["ok"])
	assert_eq(GameAPI.between_screen, GameAPI.SCREEN_CHARACTER_SELECT)
	assert_true(GameAPI.decide({"id": "choose_character", "params": {"character": "condemned"}})["ok"])
	assert_eq([Run.circle, Run.level], [2, 1])


func test_win_needs_last_wave_interval() -> void:
	DB.balance.override("levels.waves.1.1", 3)
	DB.balance.override("levels.shackle_wave_pcts", [])
	_begin(1, 1)
	var start_wave := Run.chute.waves
	assert_eq(int(Run.chute.to_json()["waves_total"]), 3)
	while Run.is_alive and Run.chute.waves < 3:
		GameAPI.advance(1)
	assert_true(Run.is_alive, "ostatnia fala wlasnie spadla – jeszcze gramy")
	assert_lt(start_wave, 3)
	GameAPI.advance(Run.chute.interval_ticks() + 1)
	assert_false(Run.is_alive)
	assert_eq(GameAPI.last_summary["reason"], "level_closed")
	assert_eq(int(GameAPI.last_summary["waves"]), 3, "czwarta fala nie spadla")


func test_loss_does_not_close() -> void:
	_begin(1, 1)
	Run.sand_ticks = 1
	GameAPI.advance(DB.balance.s_to_ticks(120.0))
	assert_false(Run.is_alive)
	assert_eq(GameAPI.last_summary["reason"], "sand_out")
	assert_false(bool(GameAPI.last_summary["won"]))
	assert_eq(Meta.levels_closed.size(), 0)


func test_sand_tempo_per_level() -> void:
	for lv in [1, 2, 3]:
		GameAPI.start_life({"seed": 3, "circle": 1, "level": lv})
		assert_almost_eq(Hourglass.rate(), LevelSystem.sand_mult(lv), 0.0001)
		GameAPI.end_life(&"test")
	assert_gt(LevelSystem.sand_mult(3), LevelSystem.sand_mult(2))
	assert_eq(LevelSystem.sand_mult(1), 1.0)
	DB.balance.override("levels.sand_mult.2", 2.0)
	assert_eq(LevelSystem.sand_mult(2), 2.0)


func test_shackles_on_waves() -> void:
	DB.balance.override("levels.waves.1.1", 70)
	_begin(1, 1)
	assert_eq(LevelSystem.shackle_waves(1, 1), [11, 21, 31, 40, 50, 60] as Array[int], "rowno co 1/7 fal (ceil)")
	rec = Recorder.new(["unrest_stage", "shackle_offer"])
	Run.chute.waves = 10
	Run.years_sys.on_wave()
	assert_eq(rec.call(&"count", "unrest_stage"), 0)
	assert_eq(int(Run.years_sys.to_json()["next_stage_wave"]), 11)
	Run.chute.waves = 11
	Run.years_sys.on_wave()
	assert_eq(rec.call(&"count", "unrest_stage"), 1)
	assert_eq(int(rec.call(&"of", "unrest_stage")[0]["wave"]), 11)
	assert_eq(Run.years_sys.unrest_stage, 1)
	assert_ne(Run.years_sys.overlay(), &"", "oferta Kajdan")


## Pauza Kajdan trwa tylko do wyboru: warzenie Alembiku staje, a po pick_shackle dochodzi do konca.
func test_shackle_pause_resumes_alembic() -> void:
	DB.balance.override("hourglass.start_sand", 900)
	DB.balance.override("levels.shackle_wave_pcts", [0.143])  # jeden etap
	_begin(1, 1)
	Run.survivors.brew(Run.survivors.spawn(10))
	Run.chute.waves = LevelSystem.shackle_waves(1, 1)[0]
	Run.years_sys.on_wave()
	assert_true(Hourglass.is_paused())
	var left := Run.survivors.cauldrons[0].left_ticks
	GameAPI.advance(100)
	assert_eq(Run.survivors.cauldrons[0].left_ticks, left, "w pauzie stoi")
	GameAPI.decide({"id": "pick_shackle", "params": {"shackle": Run.years_sys.offer["cards"][0]}})
	assert_false(Hourglass.is_paused(), "wybor zdejmuje pauze")
	GameAPI.advance(left)
	assert_true(Run.survivors.cauldrons[0].ready, "uwarzone po wyborze Kajdan")


## Oferta pomija tylko tresc bez dzialania (stat martwy); przerobione karty z powrotem w grze.
func test_dead_content_not_offered() -> void:
	_begin(1, 1)
	for id: StringName in [&"cold_choir", &"rusted_gears", &"short_fuse"]:
		assert_true(Run.years_sys.wearable().has(YearsSystem.shackle(id)), String(id))
	assert_true(EffectSystem.is_dead_stat(&"survivor_chance_add"))
	assert_false(EffectSystem.is_dead_stat(&"start_sand"))


func test_best_wave_then_time() -> void:
	_begin(1, 1)
	Run.chute.waves = 12
	GameAPI.end_life(&"test")
	assert_eq(int(Meta.level_best["1:1"]["wave"]), 12)
	_begin(1, 1)
	Run.chute.waves = 9
	GameAPI.end_life(&"test")
	assert_eq(int(Meta.level_best["1:1"]["wave"]), 12, "gorszy wynik nie nadpisuje")


func _close_at(ticks: int) -> Dictionary:
	_begin(1, 1)
	Run.life_time_ticks = ticks
	GameAPI.end_life(LevelSystem.REASON_CLOSED)
	return GameAPI.last_summary


func _best_time() -> float:
	return float(GameAPI.snapshot()["levels"]["circles"][0]["levels"][0]["best_time_s"])


func test_best_time_only_on_close_shorter_wins() -> void:
	_begin(1, 1)
	Run.life_time_ticks = 100
	GameAPI.end_life(&"test")
	assert_false(bool(GameAPI.last_summary["new_best_time"]), "przegrana nie daje czasu")
	assert_eq(_best_time(), 0.0)
	assert_true(bool(_close_at(8000)["new_best_time"]))
	assert_false(bool(_close_at(9000)["new_best_time"]), "dluzej – bez rekordu")
	assert_almost_eq(_best_time(), DB.balance.ticks_to_s(8000), 0.001)
	var s := _close_at(6000)
	assert_true(bool(s["new_best_time"]))
	assert_almost_eq(float(s["time_s"]), DB.balance.ticks_to_s(6000), 0.001)
	assert_almost_eq(_best_time(), float(s["time_s"]), 0.001)
	Meta.load_from_dict(JSON.parse_string(JSON.stringify(Meta.to_dict())))
	assert_almost_eq(_best_time(), float(s["time_s"]), 0.001, "zapis i odczyt")


func test_snapshot_shape() -> void:
	Meta.levels_closed = ["1:1"] as Array[String]
	var lv: Dictionary = GameAPI.snapshot()["levels"]
	for k in ["circle", "level", "circles", "resume"]:
		assert_true(lv.has(k), k)
	assert_eq((lv["circles"] as Array).size(), 9)
	var c1: Dictionary = lv["circles"][0]
	assert_eq(c1["art_id"], "circle_art_1")
	assert_true(bool(c1["unlocked"]))
	assert_false(bool(c1["done"]))
	assert_eq((c1["levels"] as Array).map(func(x: Dictionary) -> String: return x["state"]),
		["closed", "open", "open"])
	assert_eq(c1["levels"][2]["unlock_why"], {})
	assert_eq(c1["levels"][0]["name_key"], "UI_LEVEL_1_1_NAME")
	assert_eq(lv["circles"][8]["levels"][2]["name_key"], "UI_LEVEL_9_3_NAME")
	assert_eq(lv["circles"][8]["levels"][2]["desc_key"], "UI_LEVEL_9_3_DESC")
	assert_eq(c1["levels"][0]["best"], null)
	var c2: Dictionary = lv["circles"][1]
	assert_true(bool(c2["unlocked"]))
	assert_eq(c2["levels"][0]["state"], "open")
	assert_eq(c2["levels"][0]["unlock_why"], {})
	assert_eq(int(GameAPI.snapshot()["menu"]["circles_unlocked"]), DB.circle_count())


## Obrazek teczki malowany raz na Krag (takze I), trwale; nieznany Krag odrzucony.
func test_circle_seen_persists() -> void:
	assert_false(bool(GameAPI.snapshot()["levels"]["circles"][0]["seen"]))
	assert_false(GameAPI.decide({"id": "circle_seen", "params": {"circle": 10}})["ok"], "nieznany Krag")
	rec = Recorder.new(["circle_seen"])
	assert_true(GameAPI.decide({"id": "circle_seen", "params": {"circle": 1}})["ok"])
	assert_eq(rec.call(&"of", "circle_seen"), [{"circle": 1}])
	assert_true(bool(GameAPI.snapshot()["levels"]["circles"][0]["seen"]))
	assert_false(GameAPI.decide({"id": "circle_seen", "params": {"circle": 1}})["ok"], "drugi raz – brak na liscie")
	var d: Dictionary = JSON.parse_string(JSON.stringify(Meta.to_dict()))
	Meta.reset()
	Meta.load_from_dict(d)
	assert_eq(Meta.circles_seen, [1] as Array[int])
	assert_false(bool(GameAPI.snapshot()["levels"]["circles"][1]["seen"]), "Krag II – do namalowania")


func _seen(circle: int, level: int) -> bool:
	return bool(GameAPI.snapshot()["levels"]["circles"][circle - 1]["levels"][level - 1]["seen"])


func _mark(circle: int, level: int) -> Dictionary:
	return GameAPI.decide({"id": "level_seen", "params": {"circle": circle, "level": level}})


## Druk poziomu malowany raz na poziom, trwale; tylko na level_select i tylko istniejacy.
func test_level_seen_persists() -> void:
	Meta.levels_closed = ["1:1"] as Array[String]
	assert_eq(_mark(1, 1)["reason"], "not_available", "poza level_select")
	GameAPI.decide({"id": "next_life"})
	assert_eq(_mark(1, 1)["reason"], "not_available", "wybor postaci to nie teczki")
	GameAPI.decide({"id": "back_to_levels"})
	assert_eq(GameAPI.between_screen, GameAPI.SCREEN_LEVEL_SELECT)
	var listed := GameAPI.available_actions().filter(func(a: Dictionary) -> bool: return a["id"] == &"level_seen")
	assert_eq(listed.size(), DB.circle_count() * LevelSystem.level_count(), "wszystkie nieobejrzane")
	for bad: Array in [[10, 1], [1, 9]]:
		assert_eq(_mark(bad[0], bad[1])["reason"], "not_available", "%s nieznany" % [bad])
	rec = Recorder.new(["level_seen"])
	assert_false(_seen(1, 2))
	assert_true(_mark(1, 2)["ok"], "open")
	assert_true(_mark(1, 1)["ok"], "closed")
	assert_eq(rec.call(&"of", "level_seen"), [{"circle": 1, "level": 2}, {"circle": 1, "level": 1}])
	assert_true(_seen(1, 2))
	assert_false(_seen(1, 3))
	assert_eq(_mark(1, 2)["reason"], "not_available", "drugi raz – brak na liscie")
	var d: Dictionary = JSON.parse_string(JSON.stringify(Meta.to_dict()))
	Meta.reset()
	assert_false(_seen(1, 2))
	Meta.load_from_dict(d)
	assert_eq(Meta.levels_seen, ["1:2", "1:1"] as Array[String])
	assert_true(_seen(1, 2))


## 8 -> 9: zamkniete poziomy obejrzane, otwarty do namalowania; zapis 9 bez zmian.
func test_migration_8_to_9() -> void:
	Meta.load_from_dict({"schema": 8, "levels_closed": ["1:1", "1:2"]})
	assert_eq([_seen(1, 1), _seen(1, 2), _seen(1, 3)], [true, true, false])
	Meta.load_from_dict({"schema": 9, "levels_closed": ["1:1"], "levels_seen": []})
	assert_false(_seen(1, 1), "nowy schemat – bez migracji")


func test_migration_6_to_7() -> void:
	Meta.load_from_dict({"schema": 6, "circle_unlocked": 3, "scars": 11})
	assert_eq(Meta.levels_closed, ["1:1", "1:2", "1:3", "2:1", "2:2", "2:3"] as Array[String])
	assert_eq(Meta.circle_unlocked, 3)
	assert_eq([Meta.last_circle, Meta.last_level], [3, 1])
	assert_eq(LevelSystem.state(3, 1), "open")
	assert_eq(LevelSystem.target(), {"circle": 3, "level": 1})
	assert_eq(Meta.scars, 11)


func test_meta_roundtrip() -> void:
	_close(1, 1)
	var d: Dictionary = JSON.parse_string(JSON.stringify(Meta.to_dict()))
	Meta.reset()
	assert_eq(Meta.levels_closed.size(), 0)
	Meta.load_from_dict(d)
	assert_eq(Meta.levels_closed, ["1:1"] as Array[String])
	assert_eq(int(Meta.level_best["1:1"]["wave"]), LevelSystem.waves(1, 1))
	assert_eq([Meta.last_circle, Meta.last_level], [1, 1], "ostatnio grany")
	assert_eq(LevelSystem.target(), {"circle": 1, "level": 2})


## Cala sciezka: krotki poziom wygrywa sie sama gra (Kajdany po drodze domyka bot, piasek dosypany).
func test_short_level_closes_by_itself() -> void:
	DB.balance.override("levels.waves.1.1", 3)
	_begin(1, 1)
	Hourglass.add_sand(DB.balance.s_to_ticks(3000.0), &"debug")
	var bot := BotBase.new(7)
	GameAPI.max_ticks = DB.balance.s_to_ticks(900.0)
	while Run.is_alive:
		GameAPI.advance(DB.balance.s_to_ticks(1.0))
		if Run.is_alive:
			bot.years_step()
	assert_eq(GameAPI.last_summary["reason"], "level_closed")
	assert_true(bool(GameAPI.last_summary["won"]))
	assert_eq(LevelSystem.state(1, 2), "open")
