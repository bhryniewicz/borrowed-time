extends GutTest
# M11 §12: odblokowania postaci (H3) – tylko na rozliczeniu zycia, postep laczny w Meta, any/all, kolejka plansz,
# stary zapis = Skazaniec.

const EventRecorder := preload("res://tests/fixtures/event_recorder.gd")


func before_each() -> void:
	EventBus.disable_log()
	GameAPI.end_life(&"test")
	GameAPI.max_ticks = 0
	Meta.reset()


func after_each() -> void:
	GameAPI.end_life(&"test")
	DB.reset_overrides()
	Meta.reset()


## Jedno zycie bez gry: start + (opcjonalnie) ustawienie licznikow zycia + rozliczenie.
func _life(setup: Callable = Callable()) -> Dictionary:
	GameAPI.start_life({"seed": 3})
	if setup.is_valid():
		setup.call()
	return GameAPI.end_life(&"test")


func test_fresh_account_only_condemned() -> void:
	assert_eq(Meta.characters_unlocked, [&"condemned"] as Array[StringName])
	assert_false(CharacterSystem.select_needed())
	for c: Dictionary in CharacterSystem.to_json():
		assert_eq(bool(c["unlocked"]), c["id"] == "condemned", c["id"])


func test_butcher_after_2_lives() -> void:
	var rec := EventRecorder.new(["character_unlocked"])
	var s1 := _life()
	assert_eq(s1["unlocks"], [])
	assert_false(Meta.characters_unlocked.has(&"butcher"))
	var s2 := _life()
	rec.stop()
	assert_eq(s2["unlocks"], ["butcher"])
	assert_true(Meta.characters_unlocked.has(&"butcher"))
	assert_eq(rec.events.size(), 1)
	var p: Dictionary = rec.events[0]["p"]
	assert_eq(p["character"], "butcher")
	assert_eq(p["goals"], [{"kind": "lives_played", "current": 2.0, "target": 2.0, "met": true}], "GOALS MET ✓ 2 LIVES")
	assert_true(CharacterSystem.select_needed())


func test_penitent_5_recruited_cumulative() -> void:
	_life(func() -> void: Run.helpers.recruits = 3)
	assert_false(Meta.characters_unlocked.has(&"penitent"))
	assert_eq(int(Meta.character_goals["recruited_total"]), 3)
	_life(func() -> void: Run.helpers.recruits = 2)
	assert_true(Meta.characters_unlocked.has(&"penitent"), "5 rekrutacji lacznie przez 2 zycia")


func test_hire_does_not_count() -> void:
	_life(func() -> void: Run.helpers.hires = 9)
	assert_eq(int(Meta.character_goals.get("recruited_total", 0)), 0, "najem nie liczy sie jako nawrocony")


func test_gambler_any_lives_or_8min() -> void:
	Meta.lives_played = 3
	var s := _life()
	assert_true((s["unlocks"] as Array).has("gambler"), "po 4 zyciach")
	Meta.reset()
	var t := _life(func() -> void: Run.life_time_ticks = DB.balance.s_to_ticks(480.0))
	assert_true((t["unlocks"] as Array).has("gambler"), "8:00 w jednym zyciu (ANY ONE OF)")
	Meta.reset()
	var u := _life(func() -> void: Run.life_time_ticks = DB.balance.s_to_ticks(479.0))
	assert_false((u["unlocks"] as Array).has("gambler"))
	var prog := CharacterSystem.progress(&"gambler")
	assert_eq(prog.size(), 2)
	assert_eq(prog[1]["kind"], "best_life_s")
	assert_almost_eq(float(prog[1]["current"]), 479.0, 0.001)
	assert_almost_eq(float(prog[1]["target"]), 480.0, 0.001)


func test_clockmaker_25_years() -> void:
	_life(func() -> void: Run.years_peak = 24.0)
	assert_false(Meta.characters_unlocked.has(&"clockmaker"))
	_life(func() -> void: Run.years_peak = 25.0)
	assert_true(Meta.characters_unlocked.has(&"clockmaker"), "25 Lat w jednym zyciu (years_peak)")


## P-074 A (D83): Pokutnik 5 rekrutacji LUB 6 zyc (any).
func test_penitent_any_6_lives() -> void:
	Meta.lives_played = int(DB.balance.get_value("characters.unlock.penitent_lives", 0)) - 2
	var s := _life()
	assert_false((s["unlocks"] as Array).has("penitent"), "5 zyc, 0 rekrutacji")
	var t := _life()
	assert_true((t["unlocks"] as Array).has("penitent"), "po 6 zyciach bez rekrutacji")
	var prog := CharacterSystem.progress(&"penitent")
	assert_eq(prog.map(func(r: Dictionary) -> String: return str(r["kind"])), ["recruited_total", "lives_played"])
	assert_almost_eq(float(prog[1]["target"]), 6.0, 0.001)
	assert_eq(CharacterSystem.def_of(&"penitent").mode(), "any")


## P-074 A (D83): Zegarmistrz 25 Lat LUB 12 zyc (any); --override progu dociera.
func test_clockmaker_any_12_lives() -> void:
	Meta.lives_played = 10
	var s := _life()
	assert_false((s["unlocks"] as Array).has("clockmaker"), "11 zyc")
	var t := _life()
	assert_true((t["unlocks"] as Array).has("clockmaker"), "po 12 zyciach bez 25 Lat")
	var cj := CharacterSystem.character_json(CharacterSystem.def_of(&"clockmaker"))
	assert_eq(cj["mode"], "any")
	assert_eq((cj["goals"] as Array).size(), 2, "ANY ONE OF: 2 wiersze")
	assert_eq(cj["goals"][1]["kind"], "lives_played")
	assert_almost_eq(float(cj["goals"][1]["target"]), 12.0, 0.001)
	Meta.reset()
	DB.balance.override("characters.unlock.clockmaker_lives", 3)
	_life()
	_life()
	var u := _life()
	assert_true((u["unlocks"] as Array).has("clockmaker"), "--override characters.unlock.clockmaker_lives")


func test_unlock_only_on_settle() -> void:
	GameAPI.start_life({"seed": 3})
	Run.years_peak = 30.0
	Run.life_time_ticks = DB.balance.s_to_ticks(600.0)
	GameAPI.advance(20)
	assert_false(Meta.characters_unlocked.has(&"clockmaker"), "cel spelniony w trakcie zycia nie odblokowuje")
	assert_false(Meta.characters_unlocked.has(&"gambler"))
	GameAPI.end_life(&"test")
	assert_true(Meta.characters_unlocked.has(&"clockmaker"))
	assert_true(Meta.characters_unlocked.has(&"gambler"))


func test_multiple_unlocks_queue() -> void:
	Meta.lives_played = 1
	var opened := EventRecorder.new(["screen_opened", "screen_closed"])
	var s := _life(func() -> void: Run.years_peak = 25.0)
	assert_eq(s["unlocks"], ["butcher", "clockmaker"], "kolejnosc ekranu wyboru")
	assert_eq(GameAPI.between_screen, GameAPI.SCREEN_CHARACTER_UNLOCK)
	var ids := GameAPI.available_actions().filter(func(a: Dictionary) -> bool: return a["kind"] == GameAPI.KIND_META) \
		.map(func(a: Dictionary) -> String: return String(a["id"]))
	assert_eq(ids, ["continue_unlock", "play_as"], "plansza: tylko CONTINUE / PLAY AS")
	assert_false(GameAPI.decide({"id": "begin_life"})["ok"], "begin_life czeka na plansze")
	var a := GameAPI.decide({"id": "continue_unlock"})
	assert_true(a["ok"])
	assert_eq(a["result"]["next"], "clockmaker", "druga plansza")
	assert_eq(GameAPI.between_screen, GameAPI.SCREEN_CHARACTER_UNLOCK)
	GameAPI.decide({"id": "continue_unlock"})
	assert_eq(GameAPI.between_screen, GameAPI.SCREEN_LIFE_SUMMARY, "potem podsumowanie")
	opened.stop()
	var unlock_opens := opened.events.filter(func(e: Dictionary) -> bool:
		return e["e"] == &"screen_opened" and e["p"]["id"] == "character_unlock")
	assert_eq(unlock_opens.size(), 1, "druga plansza ogloszona screen_opened (pierwsza – life_settled)")


func test_mode_all() -> void:
	var d := CharacterDef.new()
	d.id = &"twin_test"
	d.name_key = "CHAR_BUTCHER_NAME"
	d.start_machine = &"key_chest"
	d.order = 99
	d.boon = [{"type": "stat_mod", "stat": "start_sand", "op": "add", "value": 5}] as Array[Dictionary]
	d.bane = [{"type": "stat_mod", "stat": "sand_rate_mult", "op": "mult", "value": 1.05}] as Array[Dictionary]
	d.unlock = {"mode": "all", "goals": [{"kind": "lives_played", "target": 1}, {"kind": "best_years", "target": 10}]}
	(DB.defs[&"characters"] as Dictionary)[d.id] = d
	_life()
	assert_false(Meta.characters_unlocked.has(d.id), "all: sam warunek zyc nie wystarcza")
	_life(func() -> void: Run.years_peak = 10.0)
	assert_true(Meta.characters_unlocked.has(d.id), "all: oba spelnione")
	DB.reload()


func test_old_save_defaults_condemned() -> void:
	Meta.load_from_dict({"schema": 5, "scars": 40, "lives_played": 7, "perks_owned": ["sand_reserve"]})
	assert_eq(Meta.characters_unlocked, [&"condemned"] as Array[StringName], "stary zapis = Skazaniec")
	assert_eq(Meta.last_character, &"condemned")
	assert_eq(Meta.pact_circle, 0)
	assert_eq(int(Meta.to_dict()["schema"]), 6)
	assert_eq(Meta.lives_played, 7)
	# Odblokowania liczy dopiero nastepne rozliczenie (7 zyc -> Rzeznik i Hazardzista).
	var s := _life()
	assert_eq(s["unlocks"], ["butcher", "penitent", "gambler"], "P-074: 8 zyc >= 6 – Pokutnik tez")


func test_restart_keeps_unlocks_and_last_character() -> void:
	Meta.characters_unlocked = [&"condemned", &"butcher"] as Array[StringName]
	Meta.last_character = &"butcher"
	var d := Meta.to_dict()
	Meta.reset()
	Meta.load_from_dict(JSON.parse_string(JSON.stringify(d)))
	assert_eq(Meta.characters_unlocked, [&"condemned", &"butcher"] as Array[StringName])
	assert_eq(Meta.last_character, &"butcher")
	assert_eq(Meta.to_dict(), d, "round-trip schematu 6")


func test_last_character_must_be_unlocked() -> void:
	Meta.load_from_dict({"schema": 6, "characters_unlocked": ["condemned"], "last_character": "gambler"})
	assert_eq(Meta.last_character, &"condemned")
	Meta.load_from_dict({"schema": 6, "characters_unlocked": ["butcher"]})
	assert_eq(Meta.characters_unlocked, [&"condemned", &"butcher"] as Array[StringName], "Skazaniec zawsze")
