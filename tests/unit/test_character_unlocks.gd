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


## Bieg z `deals` podpisanymi umowami obcych firm (`voided` uniewaznil kontroler) i pokonanym bossem `boss`.
func _win(deals: Array, voided: Array = [], boss := "main", reason := LevelSystem.REASON_CLOSED) -> Dictionary:
	GameAPI.start_life({"seed": 3, "character": "butcher"})
	for id: String in deals:
		Run.side_deals.signed.append({"id": id, "firm": Run.side_deals.offer_def(id)["firm"], "risk_pct": 1.0,
			"annullable": true, "depth": 1})
	Run.side_deals.voided.assign(voided)
	if boss != "":
		Run.phase.beaten_bosses.append({"id": boss, "firms": Run.side_deals.signed_firms()})
	return GameAPI.end_life(reason)


func _marks_json(id: StringName) -> Array:
	return CharacterSystem.character_json(CharacterSystem.def_of(id))["marks"]


## Oznaka firmy: konkretny boss (firms[].boss_id) pokonany podczas umowy z nia, a nie samo zlecenie z umowa.
func test_firm_mark_needs_its_boss() -> void:
	assert_eq(_win(["procedure"], [], "")["new_marks"], [], "wygrana z umowa, ale bez bossa")
	assert_eq(_win(["procedure"], [], "distiller")["new_marks"], [], "inny boss")
	assert_eq(_win([])["new_marks"], ["clean"], "boss bez umowy")
	GameAPI.start_life({"seed": 3, "character": "butcher"})
	Run.phase.beaten_bosses.append({"id": "main", "firms": []})
	Run.side_deals.voided.assign(["procedure"])
	assert_eq(GameAPI.end_life(&"sand_out")["new_marks"], [], "umowa podpisana dopiero po bossie")
	assert_eq(_win(["procedure"], [], "main", &"sand_out")["new_marks"], ["nimbus"], "smierc po bossie nie odbiera")


## Podmiana bossa firmy to samo pole w danych.
func test_firm_boss_comes_from_data() -> void:
	var firm: Dictionary = DB.side_deals["firms"][1]
	var before: String = firm["boss_id"]
	firm["boss_id"] = "distiller"
	assert_eq(_win(["advance"])["new_marks"], [])
	assert_eq(_win(["advance"], [], "distiller")["new_marks"], ["sulphur"])
	firm["boss_id"] = before


## UI dostaje tylko zdobyte; na poczatku gry nic. Oznaki ze starego zapisu zostaja.
func test_only_earned_marks_are_listed() -> void:
	for d in CharacterSystem.all_defs():
		assert_eq(_marks_json(d.id), [], String(d.id))
	Meta.load_from_dict({"schema": 13, "character_goals": {"marks_by_character": {"butcher": ["sulphur", "clean"]}}})
	assert_eq(_marks_json(&"butcher"), [{"id": "clean", "got": true}, {"id": "sulphur", "got": true}])
	assert_eq(_marks_json(&"penitent"), [])


## Trzy znaki klasy: bez umow, boss NIMB, boss Siarki – zbieraja sie i zostaja w zapisie.
func test_three_marks() -> void:
	_life(Callable(), "butcher")
	assert_eq(CharacterSystem.marks_of(&"butcher"), [], "przegrana bez umow nic nie daje")
	var s := _win([], ["procedure"])
	assert_eq([s["side_deals_signed"], s["new_marks"]], [1, ["nimbus"]], "uniewazniona tez byla podpisana")
	assert_eq(_win([])["new_marks"], ["clean"])
	assert_eq(_win([])["new_marks"], [], "juz jest")
	assert_eq(CharacterSystem.marks_of(&"condemned"), [], "tylko grana postac")
	assert_eq(_win(["advance", "procedure"])["new_marks"], ["sulphur"])
	var d: Dictionary = JSON.parse_string(JSON.stringify(Meta.to_dict()))
	Meta.reset()
	Meta.load_from_dict(d)
	assert_eq(CharacterSystem.marks_of(&"butcher"), ["nimbus", "clean", "sulphur"])
	var marks: Array = CharacterSystem.character_json(CharacterSystem.def_of(&"butcher"))["marks"]
	assert_eq(marks.map(func(m: Dictionary) -> Array: return [m["id"], m["got"]]),
		[["clean", true], ["nimbus", true], ["sulphur", true]])


func test_both_firms_give_both_marks() -> void:
	assert_eq(_win(["procedure", "advance"])["new_marks"], ["nimbus", "sulphur"])


## Poziom ukonczenia klasy to bossowie, nie umowy.
func test_done_level_counts_bosses() -> void:
	_win([])
	assert_eq(CharDoneBadge.level_of(&"butcher"), 0)
	var at := PhaseSystem.Depth.boss_floors()
	Meta.boss_stamps = {"butcher": {str(at[0]): 3}}
	assert_eq(CharDoneBadge.level_of(&"butcher"), 1)
	Meta.boss_stamps["butcher"][str(at[1])] = 1
	assert_eq(CharDoneBadge.level_of(&"butcher"), 2)
	assert_eq(CharDoneBadge.level_of(&"condemned"), 0)
