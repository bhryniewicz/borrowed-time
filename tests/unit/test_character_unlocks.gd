extends GutTest
# M11 §12: odblokowania postaci (H3) – tylko na rozliczeniu zycia, postep laczny w Meta, any/all, kolejka plansz,
# stary zapis = Skazaniec.

const Calm := preload("res://tests/fixtures/calm.gd")
const EventRecorder := preload("res://tests/fixtures/event_recorder.gd")


func before_each() -> void:
	Calm.apply()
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


## Decyzja autora 24.12.2026: postacie odblokowuje Kurs udzialow (progi z data/share_track.json).
func test_unlock_at_share_threshold() -> void:
	var rec := EventRecorder.new(["character_unlocked"])
	for id: String in ["butcher", "penitent", "gambler", "clockmaker"]:
		var at := ShareTrackSystem.threshold("person", StringName(id))
		Meta.scars = at - 1
		assert_eq(CharacterSystem.check_unlocks(), [] as Array[StringName], "tuz przed progiem: %s" % id)
		Meta.scars = at
		assert_eq(_life()["unlocks"], [id])
	rec.stop()
	assert_eq(rec.events.size(), 4)
	var g: Dictionary = rec.events[0]["p"]["goals"][0]
	var first := float(ShareTrackSystem.threshold("person", &"butcher"))
	assert_eq([g["kind"], g["target"], g["met"]], ["shares", first, true])
	assert_true(CharacterSystem.select_needed())


func test_lives_do_not_unlock() -> void:
	DB.balance.override("life.first_bonuses", [])
	for i in 3:
		assert_eq(_life()["unlocks"], [], "same zlecenia bez Udzialow nic nie daja")


## Podpowiedz zablokowanej postaci (tooltip) i brak wyboru.
func test_locked_hint_and_not_selectable() -> void:
	var by_id := {}
	for c: Dictionary in CharacterSystem.to_json():
		by_id[c["id"]] = c
	assert_eq(by_id["condemned"]["unlock_hint"], {})
	assert_eq(by_id["penitent"]["unlock_hint"], {"key": "CHAR_UNLOCK_SHARES",
		"args": {"n": ShareTrackSystem.threshold("person", &"penitent")}, "name_args": {}})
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
	Meta.scars = ShareTrackSystem.threshold("person", &"butcher")
	GameAPI.advance(20)
	assert_false(Meta.characters_unlocked.has(&"butcher"), "w trakcie zycia nie odblokowuje")
	GameAPI.end_life(&"test")
	assert_true(Meta.characters_unlocked.has(&"butcher"))


func test_multiple_unlocks_queue() -> void:
	Meta.scars = ShareTrackSystem.threshold("person", &"penitent")
	var opened := EventRecorder.new(["screen_opened", "screen_closed"])
	var s := _life()
	assert_eq(s["unlocks"], ["butcher", "penitent"], "kolejnosc ekranu wyboru")
	assert_eq(GameAPI.between_screen, GameAPI.SCREEN_CHARACTER_UNLOCK)
	var ids := GameAPI.available_actions().filter(func(a: Dictionary) -> bool: return a["kind"] == GameAPI.KIND_META) \
		.map(func(a: Dictionary) -> String: return String(a["id"]))
	assert_eq(ids, ["continue_unlock", "play_as"], "plansza: tylko CONTINUE / PLAY AS")
	assert_false(GameAPI.decide({"id": "begin_life"})["ok"], "begin_life czeka na plansze")
	var a := GameAPI.decide({"id": "continue_unlock"})
	assert_true(a["ok"])
	assert_eq(a["result"]["next"], "penitent", "druga plansza")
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
	d.start_machine = &"horn_crusher"
	d.order = 99
	d.boon = [{"type": "stat_mod", "stat": "start_sand", "op": "add", "value": 5}] as Array[Dictionary]
	d.bane = [{"type": "stat_mod", "stat": "sand_rate_mult", "op": "mult", "value": 1.05}] as Array[Dictionary]
	d.unlock = {"mode": "all", "goals": [{"kind": "lives_played", "target": 1}, {"kind": "lives_played", "target": 2}]}
	(DB.defs[&"characters"] as Dictionary)[d.id] = d
	_life()
	assert_false(Meta.characters_unlocked.has(d.id), "all: sam warunek zyc nie wystarcza")
	_life()
	assert_true(Meta.characters_unlocked.has(d.id), "all: oba spelnione")
	DB.reload()


func test_old_save_defaults_condemned() -> void:
	Meta.load_from_dict({"schema": 5, "scars": 5, "lives_played": 7, "perks_owned": ["sand_reserve"]})
	assert_eq(Meta.characters_unlocked, [&"condemned"] as Array[StringName], "stary zapis = Skazaniec")
	assert_eq(Meta.last_character, &"condemned")
	assert_eq(int(Meta.to_dict()["schema"]), Meta.SCHEMA_VERSION)
	assert_eq(Meta.lives_played, 7)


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


## Wygrany bieg z `deals` umowami obcych firm (`voided` z nich uniewaznil kontroler).
func _win(deals: Array, voided: Array = []) -> Dictionary:
	GameAPI.start_life({"seed": 3, "character": "butcher"})
	for id: String in deals:
		Run.side_deals.signed.append({"id": id, "firm": "nimbus", "risk_pct": 1.0, "annullable": true, "depth": 1})
	Run.side_deals.voided.assign(voided)
	return GameAPI.end_life(LevelSystem.REASON_CLOSED)


## Wygrany bieg z umowa zapisuje ukonczenie gry postacia (poziom 1); przegrany nic nie zmienia, wyzszy poziom zostaje.
func test_win_marks_character_done() -> void:
	Meta.characters_unlocked.append(&"butcher")
	_life(Callable(), "butcher")
	assert_eq(CharDoneBadge.level_of(&"butcher"), 0, "bez wygranej")
	var s := _win(["procedure"])
	assert_true(bool(s["won"]))
	assert_eq(CharDoneBadge.level_of(&"butcher"), CharacterSystem.DONE_WON)
	assert_eq(CharDoneBadge.level_of(&"condemned"), 0, "tylko grana postac")
	assert_eq(int(s["character_goals"][CharacterSystem.KEY_DONE_BY]["butcher"]), 1, "podsumowanie")
	_life(Callable(), "butcher")
	assert_eq(CharDoneBadge.level_of(&"butcher"), 1, "przegrana nie kasuje")
	Meta.character_goals[CharacterSystem.KEY_DONE_BY]["butcher"] = 2
	_win(["procedure"])
	assert_eq(CharDoneBadge.level_of(&"butcher"), 2, "nie cofa poziomu")


## Poziom 2 = wygrana bez podpisania umowy obcej firmy; uniewazniona przez kontrolera tez sie liczy.
func test_clean_win_gives_level_two() -> void:
	assert_eq(int(_win([], ["procedure"])["side_deals_signed"]), 1)
	assert_eq(CharDoneBadge.level_of(&"butcher"), CharacterSystem.DONE_WON, "uniewazniona tez byla podpisana")
	assert_eq(int(_win([])["side_deals_signed"]), 0)
	assert_eq(CharDoneBadge.level_of(&"butcher"), CharacterSystem.DONE_CLEAN)
	assert_eq(CharDoneBadge.level_of(&"condemned"), 0, "tylko grana postac")
	var d: Dictionary = JSON.parse_string(JSON.stringify(Meta.to_dict()))
	Meta.reset()
	Meta.load_from_dict(d)
	assert_eq(CharDoneBadge.level_of(&"butcher"), CharacterSystem.DONE_CLEAN, "zostaje w zapisie")


func test_clean_loss_gives_nothing() -> void:
	_life(Callable(), "butcher")
	assert_eq(CharDoneBadge.level_of(&"butcher"), 0)


func test_clean_limit_comes_from_balance() -> void:
	DB.balance.override("characters.done_clean_max_side_deals", 1)
	assert_eq([CharacterSystem.done_level(1), CharacterSystem.done_level(2)], [2, 1])
	DB.balance.override("characters.done_clean_max_side_deals", -1)
	assert_eq(CharacterSystem.done_level(0), CharacterSystem.DONE_WON, "poziom 2 wylaczony")


func test_done_key_matches_badge() -> void:
	assert_eq(CharacterSystem.KEY_DONE_BY, CharDoneBadge.DONE_BY)
