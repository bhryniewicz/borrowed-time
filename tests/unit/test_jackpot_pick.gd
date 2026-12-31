extends GutTest
# Jackpot wielkiego bebna bonusowego: wybor ulepszenia albo nowego perka (jackpot_pick.gd, Run.jackpot).

const Flow := preload("res://tests/fixtures/phase_flow.gd")
const Recorder := preload("res://tests/fixtures/event_recorder.gd")
const JackpotPick := preload("res://scripts/systems/jackpot_pick.gd")
const DELAY := "reels.bonus.jackpot.delay_s"
const CHOICES := "reels.bonus.jackpot.choices"
const ALL: Array = ["careful_hands", "chalk_outline", "ripe_sinners", "quartz_seed"]
const TOP := {"careful_hands": 3, "chalk_outline": 2, "ripe_sinners": 2, "quartz_seed": 3}

var rec: RefCounted


func before_each() -> void:
	rec = Recorder.new(["jackpot_offered", "jackpot_picked", "perk_leveled", "reels_bonus_spun"])


func after_each() -> void:
	rec.call(&"stop")
	Flow.stop()


func _start(perks: Array = [], levels: Dictionary = {}, over: Dictionary = {}) -> void:
	Flow.start(over, Flow.PLANS, Flow.SEED, {"perks": perks, "perk_levels": levels})
	Run.sand_ticks = DB.balance.s_to_ticks(10000.0)


## Rzut wielkim bebnem przez GameAPI, w ktorym wypada tylko jackpot.
func _throw(spins: int = 1) -> Dictionary:
	DB.balance.override("reels.bonus.symbols", (DB.balance.get_value("reels.bonus.symbols") as Array).filter(
		func(s: Dictionary) -> bool: return s["id"] == "jackpot"))
	Run.reels.mode = ReelSystem.MODE_BONUS
	Run.reels.bonus_spins_left = spins
	return GameAPI.decide({"id": "pull_lever"})["result"]


func _wait() -> void:
	GameAPI.advance(DB.balance.s_to_ticks(float(DB.balance.get_value(DELAY))))


func _cards() -> Array:
	return GameAPI.available_actions().filter(func(a: Dictionary) -> bool: return a["id"] == &"jackpot_pick")


func _pick(index: int) -> Dictionary:
	return GameAPI.decide({"id": "jackpot_pick", "params": {"index": index}})


func _lever() -> Dictionary:
	return GameAPI.available_actions().filter(func(a: Dictionary) -> bool: return a["id"] == &"pull_lever")[0]


func _kinds() -> Array:
	return Run.jackpot.options.map(func(o: Dictionary) -> String: return o["kind"])


func test_jackpot_opens_a_choice_after_the_show() -> void:
	_start(["careful_hands"])
	var blood := Run.blood
	var r := _throw()
	assert_eq([r["res"], int(r["amount"]), r["jackpot"], r["fields"][0]["fallback"]], ["perk", 1, true, false])
	assert_eq(Run.blood, blood, "bez monet")
	assert_false(Hourglass.is_paused(), "pokaz kosztuje czas")
	assert_eq(_lever()["why_disabled"], &"jackpot_pending")
	var sand := Run.sand_ticks
	_wait()
	assert_lt(Run.sand_ticks, sand)
	assert_eq(GameAPI.overlay(), &"jackpot")
	assert_true(Hourglass.is_paused_by(Hourglass.PAUSE_JACKPOT))
	assert_eq(GameAPI.run_save_block(), GameAPI.WHY_DECISION_OPEN)
	sand = Run.sand_ticks
	GameAPI.advance(100)
	assert_eq(Run.sand_ticks, sand, "decyzja zatrzymuje zegar")
	var snap: Dictionary = GameAPI.snapshot()["run"]["jackpot"]
	assert_eq([snap["open"], snap["pending"], snap["options"].size()], [true, 1, 3])
	assert_eq(GameAPI.available_actions().map(func(a: Dictionary) -> StringName: return a["id"]),
		[&"jackpot_pick", &"jackpot_pick", &"jackpot_pick", &"open_menu"])
	assert_eq(_cards()[1]["preview"], snap["options"][1])
	assert_false(bool(_pick(3)["ok"]), "spoza listy")


func test_pick_upgrades_and_the_clock_runs_again() -> void:
	_start(["careful_hands"])
	_throw()
	_wait()
	var o: Dictionary = Run.jackpot.options[0]
	assert_eq([o["perk"], o["kind"], o["level_from"], o["level_to"], o["max_level"]],
		["careful_hands", "upgrade", 1, 2, 3])
	assert_eq([o["desc_args_from"]["pct"], o["desc_args"]["pct"]], ["50", "75"])
	assert_true(bool(_pick(0)["ok"]))
	assert_eq(Run.perk_level(&"careful_hands"), 2)
	assert_false(Hourglass.is_paused_by(Hourglass.PAUSE_JACKPOT))
	assert_eq(GameAPI.overlay(), &"")
	assert_true(bool(_lever()["enabled"]))
	assert_eq(rec.call(&"of", "jackpot_picked"), [{"perk": "careful_hands", "kind": "upgrade", "level_from": 1,
		"level_to": 2, "index": 0, "pending": 0}])
	assert_eq(rec.call(&"of", "jackpot_offered")[0]["options"].size(), 3)


func test_pick_new_perk() -> void:
	_start()
	_throw()
	_wait()
	assert_eq(_kinds(), ["new", "new", "new"])
	var id := StringName(str(Run.jackpot.options[1]["perk"]))
	assert_eq(Run.jackpot.options[1]["level_from"], 0)
	assert_eq(Run.jackpot.options[1]["desc_args_from"], {})
	_pick(1)
	assert_eq(Run.perks, [id] as Array[StringName])
	assert_eq(Run.perk_level(id), 1)


func test_mix_always_has_both_kinds_when_possible() -> void:
	_start(["careful_hands", "quartz_seed"], {}, {CHOICES: 2})
	for _i in 100:
		assert_eq(JackpotPick.roll().map(func(o: Dictionary) -> String: return o["kind"]), ["upgrade", "new"])
	DB.balance.override(CHOICES, 3)
	var third := {}
	for _i in 200:
		var cards := JackpotPick.roll()
		assert_eq(cards.size(), 3)
		var ids := {}
		for c in cards:
			ids[c["perk"]] = true
		assert_eq(ids.size(), 3, "bez powtorek")
		third[cards[1]["kind"]] = true
	assert_eq(third.size(), 2, "trzecia karta raz ulepszenie, raz nowy")


func test_perk_cap_and_top_levels() -> void:
	_start(["careful_hands", "chalk_outline"], {}, {"phase.reward.max_perks": 2})
	assert_eq(JackpotPick.roll().map(func(o: Dictionary) -> String: return o["kind"]), ["upgrade", "upgrade"])
	Flow.stop()
	_start(["careful_hands"], TOP)
	for o in JackpotPick.roll():
		assert_eq(o["kind"], "new", "perk na maksimum nie wraca")


func test_nothing_to_give_pays_coins_at_once() -> void:
	_start(ALL, TOP, {"phase.reward.pool": ALL})
	var fb: Dictionary = ReelSystem.bonus_symbol_def("jackpot")["fallback"]
	var blood := Run.blood
	var r := _throw()
	assert_eq([r["res"], int(r["amount"]), r["fields"][0]["fallback"], r["jackpot"]],
		[fb["res"], int(fb["amount"]), true, true])
	assert_eq(Run.blood - blood, int(fb["amount"]))
	assert_false(Run.jackpot.active())
	assert_true(bool(_lever()["enabled"]))


func test_options_gone_during_the_show_pay_coins() -> void:
	_start()
	_throw()
	DB.balance.override("phase.reward.pool", [])
	var blood := Run.blood
	_wait()
	assert_eq(Run.blood - blood, int(ReelSystem.bonus_symbol_def("jackpot")["fallback"]["amount"]))
	assert_false(Run.jackpot.active())
	assert_false(Hourglass.is_paused())


func test_ui_show_replaces_the_delay() -> void:
	_start()
	Hourglass.push_pause(Hourglass.PAUSE_REELS_BONUS_ANIM)
	_throw()
	_wait()
	_wait()
	assert_false(Run.jackpot.is_open(), "pokaz jeszcze trwa")
	Hourglass.pop_pause(Hourglass.PAUSE_REELS_BONUS_ANIM)
	GameAPI.advance(1)
	assert_true(Run.jackpot.is_open())


func test_opens_while_the_wave_waits_for_play() -> void:
	_start()
	Hourglass.push_pause(Hourglass.PAUSE_WAVE_READY)
	_throw()
	_wait()
	assert_true(Run.jackpot.is_open(), "czekanie na PLAY nie wstrzymuje wyboru")


func test_two_jackpots_wait_for_the_last_spin_and_open_one_by_one() -> void:
	_start()
	_throw(2)
	_wait()
	assert_false(Run.jackpot.is_open(), "najpierw reszta bonusu")
	assert_true(bool(_lever()["enabled"]))
	GameAPI.decide({"id": "pull_lever"})
	_wait()
	assert_eq(Run.jackpot.pending, 2)
	_pick(0)
	assert_false(Run.jackpot.is_open())
	_wait()
	assert_true(Run.jackpot.is_open())
	_pick(0)
	assert_eq(Run.jackpot.pending, 0)
	assert_eq(rec.call(&"of", "perk_leveled").size(), 2)


## Zepsuty beben nie psuje darmowego krecenia bonusu i czeka dalej na platne.
func test_broken_drum_spares_the_bonus() -> void:
	_start()
	Run.reels.dud_next = true
	assert_true(bool(_throw()["jackpot"]))
	assert_true(Run.jackpot.active())
	assert_true(Run.reels.dud_next)


func test_pending_jackpot_survives_a_save() -> void:
	_start(["careful_hands"], {"careful_hands": 2})
	_throw()
	var copy: Dictionary = JSON.parse_string(JSON.stringify(Save.run_to_dict()))
	assert_true(bool(GameAPI.resume_from_save(copy)["ok"]))
	assert_eq(Run.jackpot.pending, 1)
	_wait()
	assert_eq(Run.jackpot.options[0]["level_to"], 3)


func test_life_end_clears_the_pause() -> void:
	_start()
	_throw()
	_wait()
	GameAPI.end_life(&"test")
	assert_false(Hourglass.is_paused())


func test_bot_picks() -> void:
	_start()
	_throw()
	_wait()
	BotBase.new(1).years_step()
	assert_eq(Run.perks.size(), 1)
	assert_false(Hourglass.is_paused_by(Hourglass.PAUSE_JACKPOT))


func test_same_seed_same_cards() -> void:
	var seen: Array = []
	for _i in 2:
		_start(["careful_hands"])
		_throw()
		_wait()
		seen.append(Run.jackpot.options.duplicate(true))
		Flow.stop()
	assert_eq(seen[0], seen[1])


func test_validate() -> void:
	assert_eq(ReelSystem.validate_bonus(), [] as Array[String])
	DB.balance.override(CHOICES, 0)
	DB.balance.override("reels.bonus.symbols", [{"id": "jackpot", "weight": 1, "res": "perk", "amount": 1}])
	var errs := ReelSystem.validate_bonus()
	assert_true(errs.any(func(e: String) -> bool: return e.contains("jackpot.choices")))
	assert_true(errs.any(func(e: String) -> bool: return e.contains("bez fallback")))
