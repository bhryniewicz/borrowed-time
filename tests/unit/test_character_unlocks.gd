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
func _life(setup: Callable = Callable(), character: String = "condemned") -> Dictionary:
	GameAPI.start_life({"seed": 3, "character": character})
	if setup.is_valid():
		setup.call()
	return GameAPI.end_life(&"test")


func test_fresh_account_only_condemned() -> void:
	assert_eq(Meta.characters_unlocked, [&"condemned"] as Array[StringName])
	assert_false(CharacterSystem.select_needed())
	for c: Dictionary in CharacterSystem.to_json():
		assert_eq(bool(c["unlocked"]), c["id"] == "condemned", c["id"])


## Decyzja autora 21.12.2026: jedno zycie poprzednia postacia odblokowuje nastepna (cala kolejka).
func test_chain_one_life_with_previous() -> void:
	var rec := EventRecorder.new(["character_unlocked"])
	var order: Array[String] = ["condemned", "butcher", "penitent", "gambler", "clockmaker"]
	for i in order.size() - 1:
		var s := _life(Callable(), order[i])
		assert_eq(s["unlocks"], [order[i + 1]], "zycie: %s" % order[i])
	rec.stop()
	assert_eq(rec.events.size(), 4)
	assert_eq(rec.events[0]["p"]["goals"],
		[{"kind": "lives_as", "current": 1.0, "target": 1.0, "met": true, "character": "condemned"}])
	assert_true(CharacterSystem.select_needed())


func test_lives_with_other_character_do_not_count() -> void:
	_life()
	_life()
	assert_eq(Meta.characters_unlocked, [&"condemned", &"butcher"] as Array[StringName])
	DB.balance.override("characters.unlock.prev_character_lives", 2)
	assert_eq(_life(Callable(), "butcher")["unlocks"], [], "--override progu dociera")
	assert_eq(_life(Callable(), "butcher")["unlocks"], ["penitent"])


## Podpowiedz zablokowanej postaci (tooltip) i brak wyboru.
func test_locked_hint_and_not_selectable() -> void:
	var by_id := {}
	for c: Dictionary in CharacterSystem.to_json():
		by_id[c["id"]] = c
	assert_eq(by_id["condemned"]["unlock_hint"], {})
	assert_eq(by_id["penitent"]["unlock_hint"],
		{"key": "CHAR_UNLOCK_LIVES_AS", "args": {"n": 1}, "name_args": {"name": "CHAR_BUTCHER_NAME"}})
	_life()
	GameAPI.decide({"id": "continue_unlock"})
	var r := GameAPI.decide({"id": "begin_life", "params": {"character": "gambler"}})
	assert_false(bool(r["ok"]), "zablokowanej nie da sie wybrac")
	assert_false(Run.is_alive)


func test_recruited_total_cumulative() -> void:
	_life(func() -> void: Run.helpers.recruits = 3)
	_life(func() -> void: Run.helpers.recruits = 2)
	assert_eq(int(Meta.character_goals["recruited_total"]), 5, "licznik laczny zostaje")


func test_hire_does_not_count() -> void:
	_life(func() -> void: Run.helpers.hires = 9)
	assert_eq(int(Meta.character_goals.get("recruited_total", 0)), 0, "najem nie liczy sie jako nawrocony")


func test_unlock_only_on_settle() -> void:
	GameAPI.start_life({"seed": 3})
	GameAPI.advance(20)
	assert_false(Meta.characters_unlocked.has(&"butcher"), "w trakcie zycia nie odblokowuje")
	GameAPI.end_life(&"test")
	assert_true(Meta.characters_unlocked.has(&"butcher"))


func test_multiple_unlocks_queue() -> void:
	Meta.character_goals["lives_by_character"] = {"gambler": 1}
	var opened := EventRecorder.new(["screen_opened", "screen_closed"])
	var s := _life()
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
	assert_eq(int(Meta.to_dict()["schema"]), Meta.SCHEMA_VERSION)
	assert_eq(Meta.lives_played, 7)
	var s := _life()
	assert_eq(s["unlocks"], ["butcher"], "nastepne rozliczenie")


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
