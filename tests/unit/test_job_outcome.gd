extends GutTest
# Wynik zlecenia (26.12.2026): summary.outcome completed | failed | abandoned. Porzucone – statystyki zostaja, Udzialow
# brak i bez oferty „postaw premie”; przegrane do konca – Udzialy jak dotad. abandon_run z menu pauzy i z zapisu.

const TMP := preload("res://tests/tmp_paths.gd")
const Flow := preload("res://tests/fixtures/flow.gd")
const FOUND := 10
const PLAYED_S := 130.0

var _old: Dictionary = {}


func before_each() -> void:
	EventBus.disable_log()
	GameAPI.end_life(&"test")
	GameAPI.max_ticks = 0
	Flow.reset_between()
	Meta.reset()
	_old = {"enabled": Save.enabled, "path": Save.path, "run_path": Save.run_path}
	Save.enabled = false
	DB.balance.override("share_gamble.offer_chance_lost", 1.0)
	DB.balance.override("share_gamble.offer_chance_finished", 1.0)
	GameAPI.start_life({"seed": 4})


func after_each() -> void:
	GameAPI.menu_open = false
	GameAPI.main_menu_open = false
	GameAPI.end_life(&"test")
	if Save.enabled:
		Save.clear_run(&"test")
		Save.delete_save()
	Save.enabled = bool(_old["enabled"])
	Save.path = str(_old["path"])
	Save.run_path = str(_old["run_path"])
	Flow.reset_between()
	DB.reset_overrides()
	Meta.reset()


func _play() -> void:
	Run.sand_ticks = DB.balance.s_to_ticks(PLAYED_S * 2.0)
	Run.life_time_ticks = DB.balance.s_to_ticks(PLAYED_S)
	Run.life.scars_found = FOUND
	Run.kills = 3


func _do(id: String) -> Dictionary:
	return GameAPI.decide({"id": id})


func _assert_abandoned() -> void:
	var s: Dictionary = GameAPI.snapshot()["summary"]
	assert_eq([s["outcome"], s["reason"], s["won"]], ["abandoned", "abandoned", false])
	assert_eq([s["scars_total"], s["scars_gained"], s["scar_rows"], s["first_bonuses"]], [0, 0, [], []])
	assert_eq([Meta.scars, Meta.shares_pending], [0, 0])
	assert_eq([s["gamble"], s["share_unlocks"]], [{}, []], "bez oferty, bez odblokowan kursu")
	assert_eq(s["kills"], 3, "statystyki zostaja")
	assert_almost_eq(float(s["time_s"]), PLAYED_S, 0.1)
	assert_eq(GameAPI.decide({"id": "gamble_shares", "params": {"accept": true}})["reason"], "not_available")


func test_abandon_from_pause_menu() -> void:
	_play()
	assert_false(_do("abandon_run")["ok"], "tylko w menu")
	_do("open_menu")
	assert_true(_do("abandon_run")["ok"])
	assert_false(Run.is_alive)
	assert_false(Hourglass.is_paused_by(&"menu"))
	assert_eq(String(GameAPI.state), "between_lives")
	_assert_abandoned()
	assert_eq(Meta.lives_played, 1)


func test_abandon_saved_run_from_main_menu() -> void:
	Save.path = TMP.path("test_outcome.json")
	Save.run_path = TMP.path("test_outcome_run.json")
	Save.enabled = true
	_play()
	_do("open_menu")
	assert_true(_do("main_menu")["ok"])
	assert_true(Save.has_run())
	assert_true(_do("abandon_run")["ok"])
	_assert_abandoned()
	assert_false(Save.has_run(), "zapis zniknal")
	assert_eq(String(GameAPI.state), "between_lives")
	GameAPI.enter_main_menu()
	assert_eq(_do("abandon_run")["result"]["why_disabled"], "no_run")


func test_lost_job_still_pays() -> void:
	_play()
	var s := GameAPI.end_life(&"sand_out")
	assert_eq([s["outcome"], s["won"]], ["failed", false])
	assert_gt(int(s["scars_total"]), FOUND, "czas + znalezione")
	assert_eq(Meta.shares_pending, int(s["scars_total"]), "oferta „postaw premie” jak dotad")
	_do("next_life")
	assert_eq(Meta.scars, int(s["scars_total"]))


func test_completed_job() -> void:
	_play()
	var s := GameAPI.end_life(LevelSystem.REASON_CLOSED)
	assert_eq([s["outcome"], s["won"]], ["completed", true])
	assert_gt(int(s["scars_total"]), FOUND)
