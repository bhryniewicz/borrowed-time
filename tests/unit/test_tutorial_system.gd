# Samouczek (TutorialSystem): cala droga od pytania do tutorial_done samymi akcjami GameAPI, bez pominiecia
# i odrzucenia polaczenia, flagi Meta, pytanie tylko raz, pauza, zapis zlecenia. Decyzje tylko przez
# GameAPI.decide (czas: GameAPI.advance).
extends GutTest

const FLOW := preload("res://tests/fixtures/flow.gd")
const PLANS := [
	[{"kind": "wave", "count": 2}, {"kind": "wave", "count": 1}, {"kind": "horde", "count": 1}],
	[{"kind": "wave", "count": 1}, {"kind": "horde", "count": 1}],
]
const SEED := 11
## Tyle tickow miedzy decyzjami, gdy zegar plynie.
const IDLE_TICKS := 5
## Czynnosc gracza dla kroku albo wtracenia bez DALEJ.
const DO := {
	"lever": [&"pull_lever"], "build": [&"build_machine"], "start_wave": [&"start_wave"], "go_next": [&"advance_room"],
	"break": [&"start_wave"],
	"battle_pull": [&"battle_pull"], "start_horde": [&"start_horde"], "reward": [&"pick_reward"],
	"offer": [&"descend_floor"], "a_bonus": [&"pull_lever"], "a_survivor": [&"reels_survivor_pick"],
	"a_decree": [&"pick_shackle"], "a_event": [&"side_deal_decline"],
	"a_choice": [&"choice_pick"],
}

var _events: Array[Dictionary] = []


func before_each() -> void:
	EventBus.disable_log()
	GameAPI.end_life(&"test")
	FLOW.reset_between()
	GameAPI.max_ticks = 0
	GameAPI.tutorial_ui = true
	Meta.reset()
	DB.floors = {"plans": PLANS.duplicate(true)}
	var over := {"phase.floors.base": PLANS.size(), "phase.boss.mini_hp": 2,
		"phase.boss.random_hp": 2, "phase.boss.main_hp": 3,
		"phase.traps.abilities": false, "phase.route.shop_every_floors": 0,
		"phase.route.event.enabled": false}
	for k: String in over:
		DB.balance.override(k, over[k])
	GameAPI.enter_main_menu()
	_events.clear()
	for n: StringName in [&"tutorial_step", &"tutorial_step_done", &"tutorial_done", &"tutorial_call"]:
		EventBus.connect(n, _note.bind(n))


func after_each() -> void:
	for n: StringName in [&"tutorial_step", &"tutorial_step_done", &"tutorial_done", &"tutorial_call"]:
		EventBus.disconnect(n, _note.bind(n))
	GameAPI.end_life(&"test")
	Run.tutorial.reset()
	GameAPI.tutorial_ui = false
	GameAPI.main_menu_open = false
	GameAPI.menu_open = false
	Hourglass.reset()
	FLOW.reset_between()
	DB.reset_overrides()
	Meta.reset()


func _note(p: Dictionary, name: StringName) -> void:
	_events.append({"e": name, "p": p})


func _payloads(name: StringName) -> Array:
	return _events.filter(func(x: Dictionary) -> bool: return x["e"] == name).map(
		func(x: Dictionary) -> Dictionary: return x["p"])


func _listed(id: StringName) -> Dictionary:
	for a in GameAPI.available_actions():
		if a["id"] == id and bool(a["enabled"]):
			return a
	return {}


func _act(id: StringName) -> bool:
	var a := _listed(id)
	return not a.is_empty() and bool(GameAPI.decide({"id": id, "params": a["params"]})["ok"])


func _tut() -> Dictionary:
	return GameAPI.snapshot()["run"]["tutorial"]


## Od menu do pierwszego kroku w zleceniu; losy zlecenia od tej chwili stale.
func _to_job() -> void:
	assert_true(_act(&"next_life"))
	assert_true(_act(&"tutorial_start"))
	assert_true(_act(&"tutorial_answer_call"))
	assert_true(_act(&"tutorial_next"))
	Rng.set_seed(SEED)


## Jedna decyzja gracza: DALEJ albo czynnosc kroku; bez okna – start fali.
func _play_one(t: Dictionary) -> void:
	if bool(t["next_enabled"]):
		_act(&"tutorial_next")
		return
	var id := str(t["aside"]) if t["aside"] != "" else (str(t["step"]) if t["text_key"] != "" else "")
	var want: Array = DO.get(id, [&"start_wave", &"start_horde", &"pick_reward", &"pick_shackle",
		&"side_deal_decline", &"leave_shop", &"advance_room", &"choice_pick"])
	for a in GameAPI.available_actions():
		if want.has(a["id"]) and bool(a["enabled"]):
			GameAPI.decide({"id": a["id"], "params": a["params"]})
			return


## Gra az do pokazania kroku `stop` ("" = do konca samouczka). false = nie doszla.
func _play_until(stop: String, max_steps: int = 4000) -> bool:
	for i in max_steps:
		var t := Run.tutorial.to_json()
		if not t["active"]:
			return stop == ""
		if t["step"] == stop and t["text_key"] != "" and t["aside"] == "":
			return true
		if Run.is_alive and Hourglass.is_paused_by(Hourglass.PAUSE_TUTORIAL) != bool(t["pauses"]):
			fail_test("pauza niezgodna z krokiem %s" % t["step"])
			return false
		_play_one(t)
		if Run.is_alive:
			GameAPI.advance(1 if bool(t["pauses"]) else IDLE_TICKS)
	return false


func test_data_valid() -> void:
	assert_eq(Run.TutorialSystem.validate(DB._string_keys()), [] as Array[String])
	assert_eq(DB.tutorial["steps"].size(), 20)


func test_whole_tutorial_by_actions_only() -> void:
	assert_true(_act(&"next_life"))
	assert_eq(GameAPI.between_screen, &"tutorial_ask")
	assert_false(Meta.tutorial_asked, "samo pytanie nie zmienia flagi")
	assert_true(_act(&"tutorial_start"))
	assert_true(Meta.tutorial_asked)
	assert_eq(_tut()["call_state"], "ringing")
	assert_true(Run.is_alive, "dzwoni juz w zleceniu")
	assert_eq(Run.character, &"condemned")
	assert_eq(Run.phase.depth, 1)
	var sand := Run.sand_ticks
	GameAPI.advance(IDLE_TICKS)
	assert_eq(Run.sand_ticks, sand, "piasek stoi, dopoki gracz nie odbierze")
	assert_true(_act(&"tutorial_answer_call"))
	var t := _tut()
	assert_eq([t["call_state"], t["step"], t["text_key"], t["index"], t["total"]], ["call", "hello", "TUT_HELLO", 1, 20])
	GameAPI.advance(IDLE_TICKS)
	assert_eq(Run.sand_ticks, sand, "i przez cala rozmowe")
	assert_true(_act(&"tutorial_next"))
	Rng.set_seed(SEED)
	t = _tut()
	assert_eq([t["call_state"], t["step"], t["highlight"]], ["live", "clock", ["clock"]])
	assert_true(Hourglass.is_paused_by(Hourglass.PAUSE_TUTORIAL))
	assert_true(_play_until("life_end"), "do raportu")
	assert_false(Run.is_alive)
	assert_false(Hourglass.is_paused())
	assert_true(Meta.tutorial_seen)
	assert_eq(_tut()["text_key"], "TUT_END_WON")
	assert_true(_act(&"tutorial_next"))
	assert_false(_tut()["active"])
	assert_eq(_payloads(&"tutorial_done"), [{"reason": "completed", "step": "life_end", "index": 20}])
	var done := _payloads(&"tutorial_step_done").map(func(p: Dictionary) -> String: return str(p["step"]))
	var order := done.filter(func(id: String) -> bool: return not id.begins_with("a_"))
	assert_eq(order, DB.tutorial["steps"].map(func(s: Dictionary) -> String: return str(s["id"])), "kazdy krok raz")
	assert_eq(Run.tutorial._links.size(), 0, "zdarzenia odlaczone")


## Jedno przejscie: w kazdym kroku zapis i wczytanie wracaja do tego samego miejsca, a wyjscia ze szkolenia nie ma.
func test_every_step_saves_and_has_no_way_out() -> void:
	_to_job()
	for s: Dictionary in (DB.tutorial["steps"] as Array).slice(1):
		var id := str(s["id"])
		assert_true(_play_until(id), "dojscie do %s" % id)
		assert_eq(_exits(), [], id)
		if not Run.is_alive:
			continue
		var paused := Hourglass.is_paused_by(Hourglass.PAUSE_TUTORIAL)
		assert_true(bool(GameAPI.resume_from_save(Save.run_to_dict())["ok"]), id)
		assert_eq(Run.tutorial.to_json()["step"], id, "wczytany krok")
		assert_eq(Hourglass.is_paused_by(Hourglass.PAUSE_TUTORIAL), paused, "%s: pauza po wczytaniu" % id)


## Akcje samouczka inne niz odebranie, DALEJ i powtorka w menu.
func _exits() -> Array:
	return GameAPI.available_actions().filter(func(a: Dictionary) -> bool:
		return a["kind"] == Run.TutorialSystem.KIND and not a["id"] in [&"tutorial_answer_call", &"tutorial_next",
			&"tutorial_replay"]).map(func(a: Dictionary) -> String: return str(a["id"]))


func before_each_again() -> void:
	after_each()
	before_each()


func test_refusing_the_question() -> void:
	_act(&"next_life")
	assert_true(_act(&"tutorial_refuse"))
	assert_true(Meta.tutorial_asked)
	assert_eq(_payloads(&"tutorial_done"), [{"reason": "refused", "step": "", "index": 0}])
	assert_eq(GameAPI.between_screen, GameAPI.SCREEN_CHARACTER_SELECT)
	assert_true(_act(&"back_from_characters"))
	assert_true(GameAPI.main_menu_open)
	assert_true(_listed(&"tutorial_start").is_empty(), "szkolenie nie jest pozycja menu")


## Dzwonek: jedyna akcja samouczka to odebranie, a po nim od razu pierwsza kwestia w duzym oknie.
func test_call_can_only_be_answered() -> void:
	_act(&"next_life")
	_act(&"tutorial_start")
	var ids := GameAPI.available_actions().filter(func(a: Dictionary) -> bool:
		return a["kind"] == Run.TutorialSystem.KIND).map(func(a: Dictionary) -> String: return str(a["id"]))
	assert_eq(ids, ["tutorial_answer_call"])
	for id: String in ["tutorial_refuse", "tutorial_skip"]:
		assert_false(bool(GameAPI.decide({"id": id})["ok"]), id)
	assert_eq(_tut()["call_state"], "ringing")
	assert_true(_act(&"tutorial_answer_call"))
	assert_eq(_exits(), [])
	var t := _tut()
	assert_eq([t["call_state"], t["text_key"], t["next_enabled"], t["next_key"]],
		["call", "TUT_HELLO", true, "UI_TUT_NEXT"])
	assert_true(_act(&"open_menu"))
	assert_eq(_exits(), [], "menu pauzy")
	assert_false(_listed(&"abandon_run").is_empty(), "porzucenie zlecenia zostaje")


## Telefon dzwoni w zleceniu: zapis i wczytanie, menu pauzy, zerwanie i koniec czasu.
func test_ringing_inside_the_job() -> void:
	_act(&"next_life")
	_act(&"tutorial_start")
	var d: Dictionary = JSON.parse_string(JSON.stringify(Save.run_to_dict()))
	assert_eq(GameAPI.run_save_block(), &"")
	GameAPI.suspend()
	assert_true(bool(GameAPI.resume_from_save(d)["ok"]))
	assert_eq(_tut()["call_state"], "ringing")
	assert_true(Hourglass.is_paused_by(Hourglass.PAUSE_TUTORIAL))
	assert_true(_act(&"open_menu"))
	assert_true(_listed(&"tutorial_answer_call").is_empty(), "w menu pauzy nie ma czego odebrac")
	assert_true(_act(&"resume"))
	GameAPI.end_life(&"sand_out")
	assert_eq([_tut()["step"], _tut()["call_state"], _tut()["text_key"]], ["life_end", "live", "TUT_END_TIME"])
	before_each_again()
	_act(&"next_life")
	_act(&"tutorial_start")
	_act(&"open_menu")
	assert_true(_act(&"abandon_run"))
	assert_false(_tut()["active"])
	assert_false(Hourglass.is_paused())


func test_second_new_game_does_not_ask() -> void:
	_act(&"next_life")
	_act(&"tutorial_refuse")
	_act(&"back_from_characters")
	assert_true(_act(&"next_life"))
	assert_eq(GameAPI.between_screen, GameAPI.SCREEN_CHARACTER_SELECT)


## Powtorka z Ustawien: nastepna nowa gra (takze starego gracza) zaczyna szkolenie bez pytania, potem cisza.
func test_replay_starts_without_question() -> void:
	Meta.tutorial_asked = true
	Meta.lives_played = 5
	assert_eq(_listed(&"tutorial_replay")["params"], {"on": true})
	assert_true(_act(&"tutorial_replay"))
	assert_true(Meta.tutorial_replay)
	assert_eq(_listed(&"tutorial_replay")["params"], {"on": false}, "da sie cofnac")
	assert_true(_act(&"tutorial_replay"))
	assert_false(Meta.tutorial_replay)
	_act(&"next_life")
	assert_eq(GameAPI.between_screen, GameAPI.SCREEN_CHARACTER_SELECT, "cofniete – bez pytania")
	_act(&"back_from_characters")
	_act(&"tutorial_replay")
	_act(&"next_life")
	assert_true(_listed(&"tutorial_refuse").is_empty(), "nie ma pytania, wiec nie ma NIE")
	assert_true(_act(&"tutorial_start"))
	assert_true(Run.is_alive)
	assert_eq(_tut()["call_state"], "ringing")
	assert_false(Meta.tutorial_replay, "start gasi powtorke")
	before_each_again()
	Meta.tutorial_asked = true
	_act(&"next_life")
	assert_eq(GameAPI.between_screen, GameAPI.SCREEN_CHARACTER_SELECT)
	_act(&"back_from_characters")
	GameAPI.tutorial_ui = false
	assert_true(_listed(&"tutorial_replay").is_empty(), "bez okna samouczka nie ma czego powtarzac")


func test_ask_returns_after_escape_to_menu() -> void:
	_act(&"next_life")
	assert_true(_listed(&"choose_character").is_empty(), "na pytaniu tylko samouczek i menu")
	assert_true(_act(&"main_menu"))
	assert_false(Meta.tutorial_asked)
	_act(&"next_life")
	assert_eq(GameAPI.between_screen, &"tutorial_ask")


func test_no_question_for_old_player_or_without_window() -> void:
	Meta.lives_played = 1
	_act(&"next_life")
	assert_eq(GameAPI.between_screen, GameAPI.SCREEN_CHARACTER_SELECT)
	_act(&"back_from_characters")
	Meta.lives_played = 0
	GameAPI.tutorial_ui = false
	assert_true(_listed(&"tutorial_start").is_empty())
	_act(&"next_life")
	assert_eq(GameAPI.between_screen, GameAPI.SCREEN_CHARACTER_SELECT)


func test_meta_flags_roundtrip() -> void:
	Meta.tutorial_asked = true
	Meta.tutorial_seen = true
	Meta.tutorial_replay = true
	var d: Dictionary = JSON.parse_string(JSON.stringify(Meta.to_dict()))
	Meta.reset()
	assert_false(Meta.tutorial_asked)
	Meta.load_from_dict(d)
	assert_true(Meta.tutorial_asked and Meta.tutorial_seen and Meta.tutorial_replay)
	d.erase("tutorial_asked")
	d.erase("tutorial_seen")
	d.erase("tutorial_replay")
	Meta.load_from_dict(d)
	assert_false(Meta.tutorial_asked or Meta.tutorial_seen or Meta.tutorial_replay)


func test_next_unlocks_when_step_impossible() -> void:
	_to_job()
	_act(&"tutorial_next")
	assert_eq(_tut()["step"], "lever")
	assert_false(_tut()["next_enabled"])
	assert_eq(GameAPI.decide({"id": "tutorial_next"})["result"]["why_disabled"], "do_the_step")
	var cost := int(DB.balance.get_value("reels.cost_coins"))
	assert_eq(int(_tut()["text_args"]["cost"]), cost, "samouczek podaje cene z danych")
	assert_eq(_listed(&"pull_lever")["cost"], {"blood": cost})
	Run.spend(&"blood", Run.blood, &"test")
	assert_true(_listed(&"pull_lever").is_empty(), "nie stac na krecenie")
	assert_true(_tut()["next_enabled"])
	assert_true(_act(&"tutorial_next"))
	assert_ne(_tut()["step"], "lever")


## Lekcja krecenia w walce: bez Dusz szkolenie daje na dwa krecenia; kogo stac, nie dostaje nic.
func test_battle_lesson_gives_souls_when_broke() -> void:
	var cost := int(DB.balance.get_value("battle_reels.cost_souls"))
	for have: int in [0, cost * 5]:
		before_each_again()
		_to_job()
		for id: String in ["break", "battle_pull"]:
			assert_true(_play_until(id), id)
			if id == "break":
				Run.spend(&"souls", Run.souls, &"test")
				Run.earn(&"souls", have, &"test")
		if have == 0:
			assert_eq(Run.souls, cost * 2)
			assert_false(_tut()["next_enabled"], "czynnosc da sie zrobic")
		else:
			assert_gte(Run.souls, have)
			assert_lt(Run.souls, have + cost * 2)
		assert_true(_act(&"battle_pull"))
		assert_ne(_tut()["step"], "battle_pull")


func test_faster_player_passes_steps() -> void:
	_to_job()
	assert_true(_act(&"build_machine"))
	assert_true(_act(&"pull_lever"))
	assert_eq(_tut()["step"], "clock", "krok czeka na DALEJ")
	_act(&"tutorial_next")
	assert_true(_play_until("families"))
	var by := {}
	for p: Dictionary in _payloads(&"tutorial_step_done"):
		by[p["step"]] = p["by"]
	assert_eq([by["lever"], by["build"]], ["retro", "retro"])


func test_aside_covers_step_and_gives_it_back() -> void:
	_to_job()
	EventBus.emit(&"alarm_started", {})
	GameAPI.advance(1)
	var t := _tut()
	assert_eq([t["aside"], t["step"], t["text_key"], t["pauses"]], ["a_alarm", "clock", "TUT_A_ALARM", false])
	assert_false(Hourglass.is_paused_by(Hourglass.PAUSE_TUTORIAL))
	GameAPI.advance(DB.balance.s_to_ticks(float(DB.balance.get_value("tutorial.aside_s"))) + 1)
	t = _tut()
	assert_eq([t["aside"], t["text_key"], t["pauses"]], ["", "TUT_CLOCK", true])
	EventBus.emit(&"alarm_started", {})
	GameAPI.advance(1)
	assert_eq(_tut()["aside"], "", "raz na szkolenie")


func test_death_and_abandon() -> void:
	_to_job()
	GameAPI.end_life(&"sand_out")
	assert_eq([_tut()["step"], _tut()["text_key"]], ["life_end", "TUT_END_TIME"])
	assert_true(Meta.tutorial_seen)
	_act(&"tutorial_next")
	assert_eq(_payloads(&"tutorial_done")[0]["reason"], "life_ended")
	before_each_again()
	_to_job()
	assert_true(_act(&"open_menu"))
	assert_true(_act(&"abandon_run"))
	assert_false(_tut()["active"])
	assert_eq(_payloads(&"tutorial_done")[0]["reason"], "abandoned")
	assert_false(Meta.tutorial_seen)


func test_leaving_report_ends_tutorial() -> void:
	_to_job()
	GameAPI.end_life(&"sand_out")
	assert_true(_act(&"next_life"))
	assert_false(_tut()["active"])
	assert_eq(GameAPI.between_screen, GameAPI.SCREEN_CHARACTER_SELECT)


func test_save_and_continue_keep_step() -> void:
	_to_job()
	_act(&"tutorial_next")
	assert_eq(GameAPI.run_save_block(), &"", "zapis dozwolony w pauzie samouczka")
	var d: Dictionary = JSON.parse_string(JSON.stringify(Save.run_to_dict()))
	GameAPI.suspend()
	assert_false(Run.tutorial.active)
	assert_true(bool(GameAPI.resume_from_save(d)["ok"]))
	assert_eq([_tut()["step"], _tut()["call_state"]], ["lever", "live"])
	assert_true(Hourglass.is_paused_by(Hourglass.PAUSE_TUTORIAL))
	assert_true(_act(&"pull_lever"))
	assert_ne(_tut()["step"], "lever", "zdarzenia podlaczone po wczytaniu")
	# Zapis sprzed samouczka: brak pola = nieaktywny.
	var st: Dictionary = JSON.to_native(d["state"])
	(st["systems"] as Dictionary).erase("tutorial")
	(st["hourglass"]["_pauses"] as Dictionary).clear()
	d["state"] = JSON.from_native(st)
	assert_true(bool(GameAPI.resume_from_save(d)["ok"]))
	assert_false(_tut()["active"])
	assert_false(Hourglass.is_blocked())


func test_inactive_is_silent() -> void:
	GameAPI.decide({"id": "begin_life", "params": {"seed": SEED}})
	GameAPI.advance(50)
	assert_true(_events.is_empty())
	var t := _tut()
	assert_eq([t["active"], t["call_state"], t["step"], t["text_key"]], [false, "none", "", ""])
	assert_eq(_exits(), [])


## „Co dalej?”: wtracenie wskazuje druki, konczy je wybor pokoju, a wraca krok sprzed niego.
func test_room_choice_aside() -> void:
	_to_job()
	var before := str(_tut()["step"])
	EventBus.emit(&"choice_offered", {"depth": 1, "wave": 2, "options": []})
	GameAPI.advance(1)
	var t := _tut()
	assert_eq([t["aside"], t["text_key"], t["highlight"], t["pauses"]], ["a_choice", "TUT_A_CHOICE", ["forms"], false])
	EventBus.emit(&"choice_picked", {"id": "shop", "kind": "shop"})
	GameAPI.advance(1)
	assert_eq([_tut()["aside"], _tut()["step"]], ["", before])


## Losowa trasa ze Sklepem i drzwiami obcych firm: szkolenie zawsze dochodzi do konca, wtracenia raz.
func test_random_routes_with_shop_and_doors() -> void:
	var seen := {}
	for life_seed in [3, 7, 21]:
		before_each_again()
		DB.balance.override("phase.route.shop_every_floors", 1)
		DB.balance.override("phase.route.event.enabled", true)
		DB.balance.override("phase.route.firms.from_floor", 1)  # naprawde od 2. pietra
		_to_job()
		Rng.set_seed(life_seed)
		assert_true(_play_until(""), "ziarno %d: koniec szkolenia" % life_seed)
		assert_false(Hourglass.is_paused_by(Hourglass.PAUSE_TUTORIAL))
		for p: Dictionary in _payloads(&"tutorial_step_done"):
			seen[p["step"]] = true
	assert_true(seen.has("a_shop"), "Sklep")
	assert_true(seen.has("a_event"), "drzwi obcych firm")
