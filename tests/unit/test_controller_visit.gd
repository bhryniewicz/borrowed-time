extends GutTest
# Wizyta kontrolera (ControllerVisit; decyzja autora 23.12.2026): jeden symbol na siatce -> wybor rozporzadzenia tym
# samym przeplywem co progi fal. Brzegi: bonus, Ocalony, dwa symbole, trwajaca oferta, pusta pula, wyplata, zapis, bot.

const Calm := preload("res://tests/fixtures/calm.gd")
const EventRecorder := preload("res://tests/fixtures/event_recorder.gd")
const VISIT := {"id": "controller", "weight": 1, "visit": true}
const DUD := {"id": "dud", "weight": 1}
const BLOOD := {"id": "blood", "weight": 1, "res": "blood", "amount": 6, "grade": 1}
const EVENTS := ["reels_spun", "currency_changed", "controller_visit", "shackle_offer", "shackle_picked",
	"shackle_skipped", "screen_opened"]

var rec: EventRecorder
var ys: YearsSystem


func before_each() -> void:
	Calm.apply()
	DB.balance.override("years.shackles_offered", true)
	DB.balance.override("reels.visit.first_floor_min_spins", 0)  # bez bezpiecznikow – test samej wizyty
	DB.balance.override("reels.visit.min_spins_between", 0)
	DB.balance.override("reels.visit.max_per_floor", 1000000)
	EventBus.disable_log()
	GameAPI.max_ticks = 0
	GameAPI.sim_mode = true
	Meta.reset()
	GameAPI.start_life({"seed": 100})
	Run.sand_ticks = DB.balance.s_to_ticks(100000.0)
	DB.balance.override("reels.bonus.spins", 0)
	ys = Run.years_sys
	rec = EventRecorder.new(EVENTS)


func after_each() -> void:
	rec.stop()
	GameAPI.end_life(&"test")
	DB.reset_overrides()
	Meta.reset()


func _pull(bag: Array) -> Dictionary:
	DB.balance.override("reels.symbols", bag)
	return GameAPI.decide({"id": "pull_lever"})


func _delay_ticks() -> int:
	return DB.balance.s_to_ticks(float(DB.balance.get_value("reels.visit.delay_s", 0.0)))


func _enabled(id: StringName) -> Array:
	return GameAPI.available_actions().filter(
		func(a: Dictionary) -> bool: return a["id"] == id and bool(a["enabled"]))


func test_visit_then_delay_then_offer_then_pick() -> void:
	(DB.defs[&"decrees"] as Dictionary).clear()  # same Kajdany
	var r := _pull([VISIT])
	assert_eq((r["result"]["visit_cells"] as Array).size(), 9)
	assert_eq(rec.count("controller_visit"), 1, "dziewiec symboli = jedna wizyta")
	var v := rec.of("controller_visit")[0]
	assert_true(bool(v["offer"]))
	assert_eq(int(v["spin_n"]), 1)
	assert_eq(rec.count("shackle_offer"), 0, "najpierw animacja")
	assert_false(Hourglass.is_paused(), "animacja wizyty kosztuje czas")
	var sand := Run.sand_ticks
	GameAPI.advance(_delay_ticks() - 1)
	assert_eq(rec.count("shackle_offer"), 0)
	assert_eq(_enabled(&"pull_lever").size(), 0, "wajcha stoi")
	GameAPI.advance(1)
	assert_eq(rec.count("shackle_offer"), 1)
	assert_eq(rec.of("screen_opened")[0]["id"], "shackle_pick")
	var o := rec.of("shackle_offer")[0]
	assert_eq(o["source"], "controller")
	assert_eq(int(o["stage"]), 0)
	assert_eq((o["cards"] as Array).size(), ControllerVisit.choices_for(9), "liczba drukow z liczby kontrolerow")
	assert_true(Hourglass.is_paused_by(&"shackles"))
	sand -= _delay_ticks()
	assert_eq(Run.sand_ticks, sand, "piasek lecial do otwarcia wyboru")
	GameAPI.advance(40)
	var picks := _enabled(&"pick_shackle")
	assert_eq(picks.size(), (o["cards"] as Array).size())
	assert_true(bool(GameAPI.decide(picks[0])["ok"]))
	assert_eq(rec.of("shackle_picked")[0]["source"], "controller")
	assert_eq(ys.shackles.size(), 1)
	assert_eq(ys.unrest_stage, 0, "Niepokoj i progi bez zmian")
	assert_false(ys.stages_done.has(true))
	assert_false(Hourglass.is_paused())
	assert_eq(Run.sand_ticks, sand, "piasek stoi od otwarcia wyboru")
	assert_eq(_enabled(&"pull_lever").size(), 1)


func test_no_symbol_no_visit() -> void:
	assert_eq(_pull([DUD])["result"]["visit_cells"], [])
	assert_eq(rec.count("controller_visit"), 0)
	assert_false(Hourglass.is_paused())


func test_cells_in_grid_and_column() -> void:
	DB.balance.override("reels.symbols", [VISIT, DUD])
	var g := ["dud", "controller", "dud", "dud", "dud", "dud", "controller", "dud", "dud"]
	assert_eq(ControllerVisit.cells_in(g, 3), [1, 6] as Array[int])
	assert_eq(ControllerVisit.cells_in(g, 3, 1), [1] as Array[int])
	assert_eq(ControllerVisit.cells_in(g, 3, 2), [] as Array[int])


func test_win_from_same_spin_is_paid_first() -> void:
	DB.balance.override("reels.symbols", [VISIT, BLOOD])
	var before := Run.blood
	var paid := false
	for _i in 60:
		before = Run.blood
		rec.clear()
		var p := Run.reels.spin_normal()
		var both: bool = not (p["visit_cells"] as Array).is_empty() and int(p["total"]["blood"]) > 0
		if both and rec.count("controller_visit") == 1:
			assert_eq(Run.blood - before, int(p["total"]["blood"]))
			var names := rec.events.map(func(e: Dictionary) -> String: return String(e["e"]))
			assert_lt(names.find("reels_spun"), names.find("currency_changed"))
			assert_lt(names.find("currency_changed"), names.find("controller_visit"))
			paid = true
			break
		ys.visit.phase = ControllerVisit.IDLE
	assert_true(paid, "spin z wygrana i kontrolerem")


func test_waits_for_bonus() -> void:
	DB.balance.override("reels.bonus.spins", 1)
	Run.reels.mode = ReelSystem.MODE_BONUS
	Run.reels.bonus_spins_left = 1
	ys.visit.request([4] as Array[int], 1)
	GameAPI.advance(_delay_ticks() * 2)
	assert_eq(rec.count("controller_visit"), 0, "najpierw bonus")
	assert_eq(_enabled(&"pull_lever").size(), 1, "bonus da sie zakrecic")
	assert_true(bool(GameAPI.decide({"id": "pull_lever"})["ok"]))
	GameAPI.advance(1)
	assert_eq(rec.count("controller_visit"), 1)
	GameAPI.advance(_delay_ticks())
	assert_eq(rec.count("shackle_offer"), 1)


func test_bonus_spin_never_calls_controller() -> void:
	for id in ReelSystem.bonus_symbol_ids():
		assert_false(bool(ReelSystem.bonus_symbol_def(id).get("visit", false)), id)


func test_waits_for_survivor_pick() -> void:
	assert_true(ReelSystem._any_survivor_option(), "warunek testu: jest wolna opcja")
	Run.reels.survivor_pending = 1
	ys.visit.request([0] as Array[int], 1)
	GameAPI.advance(_delay_ticks() * 2)
	assert_eq(rec.count("controller_visit"), 0)
	assert_true(bool(GameAPI.decide(_enabled(&"reels_survivor_pick")[0])["ok"]))
	GameAPI.advance(1 + _delay_ticks())
	assert_eq(rec.count("controller_visit"), 1)
	assert_eq(rec.count("shackle_offer"), 1)


func test_waits_for_open_offer() -> void:
	ys.pending.append({"stage": 1, "n": 1, "of": 1})
	GameAPI.advance(1)
	assert_eq(rec.count("shackle_offer"), 1)
	ys.visit.request([0] as Array[int], 1)
	GameAPI.advance(_delay_ticks() * 2)
	assert_eq(rec.count("controller_visit"), 0)
	GameAPI.decide(_enabled(&"pick_shackle")[0])
	assert_false(Hourglass.is_paused(), "miedzy wyborem a nastepna oferta piasek leci")
	GameAPI.advance(1 + _delay_ticks())
	assert_eq(rec.count("controller_visit"), 1)
	assert_eq(rec.count("shackle_offer"), 2)


func test_empty_pool_skips_choice() -> void:
	for d in YearsSystem.all_shackles():
		ys.shackles.append(d.id)
	(DB.defs[&"decrees"] as Dictionary).clear()
	_pull([VISIT])
	assert_false(bool(rec.of("controller_visit")[0]["offer"]))
	assert_eq(rec.of("shackle_skipped")[0]["reason"], "pool_empty")
	assert_eq(rec.of("shackle_skipped")[0]["source"], "controller")
	assert_false(Hourglass.is_paused(), "gra nie staje")
	assert_eq(_enabled(&"pull_lever").size(), 1)


func test_ui_animation_holds_offer() -> void:
	_pull([VISIT])
	Hourglass.push_pause(Hourglass.PAUSE_CONTROLLER_ANIM)
	var sand := Run.sand_ticks
	GameAPI.advance(_delay_ticks() * 3)
	assert_eq(Run.sand_ticks, sand - _delay_ticks() * 3, "animacja kosztuje czas")
	assert_eq(rec.count("shackle_offer"), 0, "czeka na koniec animacji")
	Hourglass.pop_pause(Hourglass.PAUSE_CONTROLLER_ANIM)
	GameAPI.advance(1)
	assert_eq(rec.count("shackle_offer"), 1, "od razu po animacji")


func test_menu_pause_holds_countdown() -> void:
	_pull([VISIT])
	GameAPI.decide({"id": "open_menu"})
	GameAPI.advance(_delay_ticks() * 2)
	assert_eq(rec.count("shackle_offer"), 0)
	GameAPI.decide({"id": "resume"})
	GameAPI.advance(_delay_ticks())
	assert_eq(rec.count("shackle_offer"), 1)


func test_save_during_visit() -> void:
	_pull([VISIT])
	GameAPI.advance(1)
	var d: Dictionary = JSON.parse_string(JSON.stringify(Save.run_to_dict()))
	assert_eq(Save.apply_run_dict(d), "")
	assert_false(Hourglass.is_paused())
	GameAPI.advance(_delay_ticks())
	assert_eq(rec.count("shackle_offer"), 1)
	assert_eq(Hourglass.pause_reasons(), [&"shackles"] as Array[StringName])


func test_end_life_during_visit_clears_pause() -> void:
	_pull([VISIT])
	GameAPI.end_life(&"test")
	assert_false(Hourglass.is_paused())
	GameAPI.start_life({"seed": 5})
	assert_false(Run.years_sys.visit.active())


func test_tape_symbols_hide_rare_controller() -> void:
	assert_true(ReelSystem.symbol_ids().has("controller"))
	assert_false((Run.snapshot()["reels"]["symbols"] as Array).has("controller"))


func test_rate_matches_weight() -> void:
	# Czestosc na siatke = 1 − (1 − waga/suma)^9; waga × 100, zeby 10 000 rzutow wystarczylo.
	var bag: Array = (DB.balance.get_value("reels.symbols", []) as Array).duplicate(true)
	var sum := 0.0
	for s: Dictionary in bag:
		if s["id"] == "controller":
			s["weight"] = float(s["weight"]) * 100.0
		sum += float(s["weight"])
	DB.balance.override("reels.symbols", bag)
	var w := float(ReelSystem.symbol_def("controller")["weight"])
	var want := 1.0 - pow(1.0 - w / sum, 9)
	var hit := 0
	var ids := ReelSystem.symbol_ids()
	var weights := ReelSystem.symbol_weights()
	for _i in 10000:
		var g: Array = []
		for _c in 9:
			g.append(Rng.pick_weighted(ReelSystem.STREAM, ids, weights))
		if not ControllerVisit.cells_in(g, 3).is_empty():
			hit += 1
	assert_almost_eq(hit / 10000.0, want, 0.015)


func test_bot_life_with_reels_finishes() -> void:
	DB.balance.override("reels.bonus.spins", 1)
	var bag: Array = (DB.balance.get_value("reels.symbols", []) as Array).duplicate(true)
	bag[-1]["weight"] = 1.0
	GameAPI.end_life(&"test")
	DB.balance.override("reels.symbols", bag)
	GameAPI.start_life({"seed": 4})
	rec.clear()
	var bot: BotBase = BotRandom.new(4)
	bot.allow_reels = true
	GameAPI.max_ticks = DB.balance.s_to_ticks(1800.0)  # pelny bieg bota trwa ok. 850–1050 s
	while Run.is_alive:
		GameAPI.advance(DB.balance.s_to_ticks(1.0))
		if Run.is_alive:
			bot.years_step()
		if Run.is_alive:
			bot.step()
	assert_gt(rec.count("controller_visit"), 0)
	assert_ne(str(GameAPI.last_summary["reason"]), "max_ticks", "zycie nie utknelo na wizycie")
	GameAPI.max_ticks = 0
