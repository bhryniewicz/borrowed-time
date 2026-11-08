extends GutTest
# M11 §12: przeplyw startu (H1) – swieze konto bez ekranu, wybor po pierwszym odblokowaniu, zablokowana nie
# startuje (poza --allow-locked), PLAY AS zaznacza postac, Zegarmistrz ze Skrzynia Kluczy i Katem (D22b).

const EventRecorder := preload("res://tests/fixtures/event_recorder.gd")


func before_each() -> void:
	EventBus.disable_log()
	GameAPI.end_life(&"test")
	GameAPI.max_ticks = 0
	GameAPI.allow_locked = false
	Meta.reset()


func after_each() -> void:
	GameAPI.end_life(&"test")
	GameAPI.allow_locked = false
	Meta.reset()


func _listed(id: StringName, params: Dictionary = {}) -> Dictionary:
	for a in GameAPI.available_actions():
		if a["id"] == id and a["params"] == params:
			return a
	return {}


## Dwa zycia -> Rzeznik odblokowany, plansza czeka.
func _unlock_butcher() -> void:
	for i in 2:
		GameAPI.start_life({"seed": 20 + i})
		GameAPI.end_life(&"test")


func test_first_start_no_select() -> void:
	assert_eq(GameAPI.start_flow_json()["next"], "cellar")
	var rec := EventRecorder.new(["screen_opened", "character_selected"])
	var r := GameAPI.decide({"id": "next_life", "params": {"seed": 4}})
	rec.stop()
	assert_true(r["ok"])
	assert_true(Run.is_alive, "swieze konto: od razu zycie")
	assert_eq(Run.character, &"condemned")
	assert_eq(Run.run_seed, 4)
	assert_eq(rec.events.filter(func(e: Dictionary) -> bool: return e["e"] == &"screen_opened").size(), 0,
		"bez ekranu wyboru")


func test_select_after_first_unlock() -> void:
	_unlock_butcher()
	assert_eq(GameAPI.between_screen, GameAPI.SCREEN_CHARACTER_UNLOCK)
	GameAPI.decide({"id": "continue_unlock"})
	assert_eq(GameAPI.between_screen, GameAPI.SCREEN_LIFE_SUMMARY)
	assert_eq(GameAPI.start_flow_json()["next"], "character_select")
	var r := GameAPI.decide({"id": "next_life"})
	assert_eq(r["result"]["screen"], "character_select")
	assert_eq(r["result"]["tutorial_key"], "TUT_FIRST_CHARACTER_SELECT")
	assert_eq(GameAPI.between_screen, GameAPI.SCREEN_CHARACTER_SELECT)
	assert_false(Run.is_alive)
	var b := GameAPI.decide({"id": "begin_life", "params": {"character": "butcher", "seed": 5}})
	assert_true(b["ok"])
	assert_eq(Run.character, &"butcher")
	assert_eq(Run.machines.instances[0].def_id, &"sand_cage")
	assert_eq(Meta.last_character, &"butcher", "ostatnia postac zapamietana")
	GameAPI.end_life(&"test")
	var cj := CharacterSystem.character_json(CharacterSystem.def_of(&"butcher"))
	assert_false(bool(cj["new"]), "NEW znika po pierwszym zyciu")


func test_new_badge_until_played() -> void:
	_unlock_butcher()
	var cj := CharacterSystem.character_json(CharacterSystem.def_of(&"butcher"))
	assert_true(bool(cj["new"]))
	assert_eq(int(cj["order"]), 2, "CHARACTER 2 / 5")


func test_locked_cannot_begin() -> void:
	var a := _listed(&"begin_life", {"character": "butcher"})
	assert_false(a.is_empty())
	assert_false(bool(a["enabled"]))
	assert_eq(a["why_disabled"], CharacterSystem.WHY_LOCKED)
	var r := GameAPI.decide({"id": "begin_life", "params": {"character": "butcher"}})
	assert_false(r["ok"])
	assert_eq(r["reason"], "not_available")
	assert_false(Run.is_alive)
	var u := GameAPI.decide({"id": "begin_life", "params": {"character": "nobody"}})
	assert_false(u["ok"], "nieznana postac")
	GameAPI.allow_locked = true
	var ok := GameAPI.decide({"id": "begin_life", "params": {"character": "butcher", "seed": 2}})
	assert_true(ok["ok"], "--allow-locked")
	assert_eq(Run.character, &"butcher")
	assert_eq(Meta.last_character, &"condemned", "zablokowana nie zostaje ostatnia")


func test_play_as_preselects() -> void:
	_unlock_butcher()
	var rec := EventRecorder.new(["character_selected"])
	var r := GameAPI.decide({"id": "play_as", "params": {"character": "butcher"}})
	rec.stop()
	assert_true(r["ok"])
	assert_eq(Meta.last_character, &"butcher")
	assert_eq(rec.events[0]["p"], {"character": "butcher", "source": "play_as", "locked": false})
	assert_eq(GameAPI.between_screen, GameAPI.SCREEN_LIFE_SUMMARY, "potem podsumowanie")
	var flow := GameAPI.start_flow_json()
	assert_eq(flow["next"], "character_select", "po podsumowaniu ekran wyboru…")
	assert_eq(flow["selected"], "butcher", "…z zaznaczonym Rzeznikiem")
	GameAPI.decide({"id": "begin_life", "params": {"seed": 9}})
	assert_eq(Run.character, &"butcher", "begin_life {} = ostatnia postac")


func test_clockmaker_starts_with_key_chest_and_executioner() -> void:
	Meta.characters_unlocked.append(&"clockmaker")
	var r := GameAPI.decide({"id": "begin_life", "params": {"character": "clockmaker", "seed": 8}})
	assert_true(r["ok"])
	assert_eq(Run.machines.instances[0].def_id, &"key_chest")
	assert_eq(Run.helpers.list.size(), 1)
	assert_eq(Run.helpers.list[0].def_id, &"executioner")
	assert_eq(Run.helpers.list[0].machine, Run.machines.instances[0].id)
	GameAPI.advance(DB.balance.s_to_ticks(30.0))
	assert_gt(Run.helpers.list[0].placed, 0, "Kat sam kladzie ofiary przy Skrzyni")


func test_clockmaker_with_flock_two_helpers() -> void:
	Meta.characters_unlocked.append(&"clockmaker")
	Meta.perks_owned = [&"pact_of_the_flock"] as Array[StringName]
	GameAPI.start_life({"seed": 8, "character": &"clockmaker"})
	assert_eq(Run.helpers.list.size(), 2, "Kat postaci + pomocnik Paktu (12 §3)")
	assert_eq(Run.helpers.list[0].origin, HelperSystem.ORIGIN_CHARACTER, "postac pierwsza")


func test_begin_life_actions_shape() -> void:
	var ids := []
	for a in GameAPI.available_actions():
		if a["id"] == &"begin_life" and (a["params"] as Dictionary).has("character"):
			ids.append(a["params"]["character"])
	assert_eq(ids, ["condemned", "butcher", "penitent", "gambler", "clockmaker"])
	assert_true(bool(_listed(&"begin_life", {"character": "condemned"})["enabled"]))
	assert_true(bool(_listed(&"begin_life")["enabled"]))
	assert_true(bool(_listed(&"next_life")["enabled"]))
