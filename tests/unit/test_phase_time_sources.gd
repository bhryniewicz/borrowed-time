extends GutTest
# Czas w petli pietra: dolewaja go tylko zrodla z phase.time_sources (automat, automat bitewny, bossowie, umowa).

const Flow := preload("res://tests/fixtures/phase_flow.gd")
const Recorder := preload("res://tests/fixtures/event_recorder.gd")
const S := 5.0
const TIME_ITEMS: Array[StringName] = [&"discount", &"hour_vial", &"soul_wick", &"bloodletting"]
const CUT: Array[StringName] = [&"kill", &"counter:hour_vial", &"perk:clockwork_heart", &"crystal:quartz",
	&"double", &"blood_to_sand"]

var rec: RefCounted = null


func before_each() -> void:
	rec = Recorder.new(["sand_added", "borrowed_minute_used"])


func after_each() -> void:
	rec.call(&"stop")
	Flow.stop()


func _adds(source: StringName) -> bool:
	var before := Run.sand_ticks
	var said := Hourglass.add_sand(DB.balance.s_to_ticks(S), source)
	assert_eq(Run.sand_ticks > before, said, String(source))
	return said


func test_only_listed_sources_add_time() -> void:
	Flow.start()
	for ok: StringName in [ReelSystem.SOURCE_WIN, ReelClassPower.SOURCE, &"spell:overtime",
			PhaseSystem.SOURCE_BOSS_KILL, PhaseSystem.Encounter.Contracts.SOURCE, &"debug"]:
		assert_true(_adds(ok), String(ok))
	for cut in CUT:
		assert_false(_adds(cut), String(cut))


func test_kills_give_no_time() -> void:
	Flow.start()
	assert_eq(Hourglass.add_kill_sand(S, Hourglass.SOURCE_KILL), 0.0)
	assert_eq(Hourglass.kill_sand_preview(S), 0.0, "podglad = wykonanie")
	assert_eq(rec.call(&"count", "sand_added"), 0)


func test_list_comes_from_data() -> void:
	Flow.start({"phase.time_sources": ["kill"]})
	assert_gt(Hourglass.add_kill_sand(S, Hourglass.SOURCE_KILL), 0.0)
	assert_false(_adds(ReelSystem.SOURCE_WIN))


func test_shop_sells_no_time() -> void:
	Flow.start()
	for id in TIME_ITEMS:
		assert_false(Run.counter.pool().has(id), String(id))
		assert_false(Run.counter.shelf.has(id), String(id))
	assert_gt(Run.counter.shelf.size(), 0)


## Malo czasu: w sali nikt nie proponuje pozyczki (Dzial umow jest tylko pod „?”).
func test_no_loan_when_time_runs_low() -> void:
	Flow.start()
	assert_true(Flow.until(PhaseSystem.WAVE))
	Run.chute.waves = 99
	Hourglass.set_sand(DB.balance.s_to_ticks(10.0), &"test")
	GameAPI.advance(5)
	assert_eq(GameAPI.available_actions().filter(func(a: Dictionary) -> bool:
		return String(a["id"]).begins_with("credit") or a["id"] == &"contracts_sign"), [])
	assert_eq(rec.call(&"count", "sand_added"), 0)


func test_rescue_perk_does_not_save() -> void:
	Flow.start()
	Run.effects.apply_effect({"type": "extra_life_minute_once", "value": 60}, &"perk:borrowed_minute")
	Hourglass.set_sand(1, &"test")
	GameAPI.advance(3)
	assert_eq(Run.end_reason, &"sand_out")
	assert_eq(rec.call(&"count", "borrowed_minute_used"), 0)


## Autor 31.12.2026: Zegarek i duzy zegar w bonusie daja pelne sekundy; mnoznik dalej dziala z danych.
func test_reels_time_is_full_and_scaled_from_data() -> void:
	Flow.start()
	assert_eq(float(DB.balance.get_value("phase.reels_sand_mult")), 1.0)
	var big: Array = ReelSystem.bonus_fields().filter(func(f: Dictionary) -> bool: return f["sym"] == "big_sand")
	assert_eq(float(big[0]["amount"]), float(ReelSystem.bonus_symbol_def("big_sand")["amount"]))
	DB.balance.override("phase.reels_sand_mult", 0.1)
	var grid: Array = []
	grid.resize(ReelSystem.cols() * ReelSystem.rows())
	grid.fill("hourglass")
	var base: float = float(ReelSystem.symbol_def("hourglass")["amount"])
	assert_almost_eq(float(ReelSystem.wins_for(grid)[0]["amount"]), base * 0.1, 0.001)
