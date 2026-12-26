extends GutTest
# Godzina na kredyt (decyzja autora 22.12.2026, CreditSystem): jedna oferta na zycie z timerem, trzy warunki spelniane
# od razu, blokady z powodem, pauza piasku na ekranie, zapis zycia, bot, determinizm.

const Calm := preload("res://tests/fixtures/calm.gd")
const Flow := preload("res://tests/fixtures/flow.gd")
const Recorder := preload("res://tests/fixtures/event_recorder.gd")

var rec: RefCounted = null


func before_each() -> void:
	Calm.apply()
	DB.balance.override("years.shackles_offered", true)
	EventBus.disable_log()
	GameAPI.end_life(&"test")
	Flow.reset_between()
	GameAPI.max_ticks = 0
	GameAPI.sim_mode = true
	Meta.reset()
	_start(2212)
	rec = Recorder.new(["credit_offered", "credit_taken", "credit_expired", "credit_declined", "credit_waiver_offered",
		"credit_waiver_resolved", "coin_tossed", "shackle_picked",
		"screen_opened", "screen_closed"])


func after_each() -> void:
	rec.call(&"stop")
	GameAPI.end_life(&"test")
	DB.reset_overrides()
	Meta.reset()


func _start(life_seed: int) -> void:
	GameAPI.start_life({"seed": life_seed})


func _b(path: String) -> float:
	return float(DB.balance.get_value(path, 0.0))


## Stan z oferta: fala progu i piasek tuz pod progiem.
func _offer() -> void:
	Run.chute.waves = int(_b("credit.offer.min_wave"))
	Run.sand_ticks = DB.balance.s_to_ticks(_b("credit.offer.sand_below_s") - 1.0)
	GameAPI.advance(1)
	assert_eq(_credit()["state"], "offered")


func _credit() -> Dictionary:
	return GameAPI.snapshot()["run"]["credit"]


func _do(id: String, params: Dictionary = {}) -> Dictionary:
	return GameAPI.decide({"id": id, "params": params})


func _why(r: Dictionary) -> String:
	return str((r["result"] as Dictionary).get("why_disabled", ""))


func _take(term: String) -> Dictionary:
	return _do("credit_take", {"term": term})


func test_offer_needs_wave_and_low_sand() -> void:
	assert_eq(_credit()["state"], "none")
	assert_eq(_why(_do("credit_open")), "no_offer")
	Run.chute.waves = int(_b("credit.offer.min_wave")) - 1
	Run.sand_ticks = DB.balance.s_to_ticks(_b("credit.offer.sand_below_s") - 1.0)
	GameAPI.advance(1)
	assert_eq(_credit()["state"], "none", "za wczesna fala")
	Run.chute.waves = int(_b("credit.offer.min_wave"))
	Run.sand_ticks = DB.balance.s_to_ticks(_b("credit.offer.sand_below_s") + 5.0)
	GameAPI.advance(1)
	assert_eq(_credit()["state"], "none", "za duzo piasku")
	_offer()
	assert_eq(rec.call(&"count", "credit_offered"), 1)
	assert_almost_eq(float(_credit()["timer_s"]), _b("credit.offer.timer_s"), 0.001)


func test_offer_expires_once() -> void:
	_offer()
	GameAPI.advance(DB.balance.s_to_ticks(_b("credit.offer.timer_s")))
	assert_eq(_credit()["state"], "gone")
	assert_eq(rec.call(&"count", "credit_expired"), 1)
	assert_eq(_why(_do("credit_open")), "offer_gone")
	GameAPI.advance(100)
	assert_eq(rec.call(&"count", "credit_offered"), 1, "nie wraca")


func test_open_pauses_sand_and_timer() -> void:
	_offer()
	assert_true(_do("credit_open")["ok"])
	assert_true(Hourglass.is_paused_by(&"credit"))
	assert_eq(Run.screen(), &"credit_hour")
	var sand := Run.sand_ticks
	var timer := float(_credit()["timer_s"])
	GameAPI.advance(DB.balance.s_to_ticks(_b("credit.offer.timer_s") * 2.0))
	assert_eq(Run.sand_ticks, sand)
	assert_eq(float(_credit()["timer_s"]), timer)
	assert_eq(_credit()["state"], "open")
	assert_false(_do("close_screen")["ok"], "ekran zamyka tylko credit_close / credit_take")
	assert_eq(GameMenu.save_block(), GameAPI.WHY_DECISION_OPEN)


func test_close_loses_offer() -> void:
	_offer()
	_do("credit_open")
	assert_true(_do("credit_close")["ok"])
	assert_eq(_credit()["state"], "gone")
	assert_false(Hourglass.is_paused())
	assert_eq(Run.screen(), &"")
	assert_eq(rec.call(&"count", "credit_declined"), 1)
	assert_eq(rec.call(&"of", "screen_closed")[-1]["id"], "credit_hour")
	assert_eq(_why(_do("credit_open")), "offer_gone")
	assert_eq(_why(_take("blood")), "offer_gone")


func test_take_blood() -> void:
	_offer()
	Run.blood = int(Run.credit.term("blood")["amount"])
	_do("credit_open")
	var sand := Run.sand_ticks
	assert_true(_take("blood")["ok"])
	assert_eq(Run.blood, 0)
	assert_eq(Run.sand_ticks - sand, DB.balance.s_to_ticks(_b("credit.sand_s")))
	assert_eq(_credit()["state"], "taken")
	assert_eq(_credit()["taken_term"], "blood")
	assert_false(Hourglass.is_paused())
	assert_eq(rec.call(&"of", "credit_taken")[0]["term"], "blood")
	assert_eq(_why(_do("credit_open")), "already_taken")
	assert_eq(_why(_take("blood")), "already_taken")
	GameAPI.advance(1)
	assert_eq(rec.call(&"count", "credit_offered"), 1)


func test_take_crystal_cheapest_owned() -> void:
	_offer()
	Run.crystals = {&"onyx": 1, &"quartz": 1}
	_do("credit_open")
	assert_true(_take("crystal")["ok"])
	assert_eq(Run.crystals, {&"onyx": 1}, "najtanszy")
	assert_eq(rec.call(&"of", "credit_taken")[0]["crystal"], "quartz")


func test_take_crystal_amethyst() -> void:
	_offer()
	Run.crystals = {&"onyx": 1, &"amethyst": 1}
	_do("credit_open")
	assert_true(_take("crystal")["ok"], "piaty krysztal tez jest zaplata")
	assert_eq(Run.crystals, {&"onyx": 1})
	assert_eq(rec.call(&"of", "credit_taken")[0]["crystal"], "amethyst")


func test_take_shackle_worn_now() -> void:
	_offer()
	_do("credit_open")
	assert_true(_take("shackle")["ok"])
	assert_eq(Run.years_sys.shackles.size(), 1)
	var got: Dictionary = rec.call(&"of", "credit_taken")[0]
	assert_eq(got["shackles"], [String(Run.years_sys.shackles[0])])
	assert_eq(rec.call(&"of", "shackle_picked")[0]["source"], "credit")
	assert_eq(Run.years_sys.unrest_stage, 0, "etapy Niepokoju bez zmian")


func test_blocked_terms_have_reasons() -> void:
	Run.blood = 0
	Run.crystals = {}
	Run.crystals_machines_only = {&"quartz": 1}
	_offer()
	assert_eq(_why(_take("shackle")), "no_screen", "ekran zamkniety")
	_do("credit_open")
	assert_eq(_why(_take("blood")), "no_currency")
	assert_eq(_why(_take("crystal")), "no_crystal", "zapas tylko do Maszyn sie nie liczy")
	assert_eq(_credit()["state"], "open", "nieudana proba nie zamyka oferty")
	var rows: Array = _credit()["terms"]
	assert_eq(rows.map(func(r: Dictionary) -> bool: return r["ok"]), [false, false, true])
	assert_eq(rows[0]["why"], {"key": "WHY_NO_CURRENCY", "args": {}})
	assert_eq(rows[1]["why"], {"key": "WHY_NO_CRYSTAL", "args": {}})
	for r: Dictionary in rows:
		assert_ne(tr(str(r["label_key"])), str(r["label_key"]), "tekst istnieje")


func test_new_life_new_offer_and_pause_released() -> void:
	_offer()
	_do("credit_open")
	GameAPI.end_life(&"test")
	assert_false(Hourglass.is_paused_by(&"credit"), "smierc zdejmuje pauze")
	assert_eq(GameAPI.last_summary["credit"], {"state": "open", "term": "", "waiver": "available"})
	Flow.reset_between()
	_start(5)
	assert_eq(_credit()["state"], "none")


func test_state_survives_save() -> void:
	_offer()
	GameAPI.advance(20)
	var left := Run.credit.timer_ticks
	var d := Save.run_to_dict()
	assert_eq(Save.apply_run_dict(JSON.parse_string(JSON.stringify(d))), "")
	assert_eq(String(Run.credit.state), "offered")
	assert_eq(Run.credit.timer_ticks, left)


func test_deterministic() -> void:
	var worn: Array = []
	for i in 2:
		GameAPI.end_life(&"test")
		Flow.reset_between()
		_start(77)
		_offer()
		_do("credit_open")
		_take("shackle")
		GameAPI.advance(200)
		worn.append([Run.years_sys.shackles.duplicate(), Run.sand_ticks, Rng.state()])
	assert_eq(worn[0], worn[1])


func test_removed_from_shop() -> void:
	assert_true(DB.counter_item(&"credit_hour").is_empty())
	assert_eq(DB.validate().filter(func(m: String) -> bool: return m.contains("credit")), [])


# --- aneks „Umorzenie kary” (26.12.2026) ---------------------------------------------------------------------------

func _bet(term: String, win: float) -> Dictionary:
	DB.balance.override("credit.waiver.win_chance", win)
	return _do("credit_waiver_bet", {"term": term})


func _amount(term: String) -> int:
	return int(Run.credit.term(term)["amount"])


func test_waiver_offer_is_visible_in_numbers() -> void:
	var mult := int(_b("credit.waiver.loss_mult"))
	_offer()
	assert_eq(_credit()["waiver"]["state"], "none")
	assert_eq(_why(_bet("shackle", 0.5)), "no_screen")
	Run.blood = _amount("blood") * mult
	_do("credit_open")
	assert_eq(rec.call(&"of", "credit_waiver_offered")[0]["loss_mult"], mult)
	assert_eq(_credit()["waiver"], {"state": "available", "term": "", "chance": 0.5, "loss_mult": mult,
		"ends_run": false, "side": ""})
	var row: Dictionary = _credit()["terms"][0]["waiver"]
	assert_true(row["ok"])
	assert_eq([row["loss_amount"], row["label_args"]], [_amount("blood") * mult, {"n": _amount("blood") * mult}])
	var a: Dictionary = GameAPI.available_actions().filter(func(x: Dictionary) -> bool:
		return x["id"] == &"credit_waiver_bet" and x["params"]["term"] == "blood")[0]
	assert_true(a["enabled"])
	assert_eq(a["preview"], {"kind": "blood", "chance": 0.5, "win_amount": 0, "loss_amount": _amount("blood") * mult,
		"lose_ends_run": false})


func test_coin_side_matches_waiver() -> void:
	for win: float in [1.0, 0.0]:
		_uncovered("blood")
		var r: Dictionary = _bet("blood", win)["result"]
		var side := "demon" if win > 0.0 else "controller"
		assert_eq([r["side"], r["won"], _credit()["waiver"]["side"]], [side, win > 0.0, side])
		assert_eq(rec.call(&"of", "coin_tossed")[-1],
			{"place": "term", "side": side, "won": win > 0.0, "chance": win})
		assert_eq(rec.call(&"of", "credit_waiver_resolved")[-1]["side"], side)


## Zapas o wlos za maly na przegrana zakladu o `id`.
func _short_of(id: String) -> void:
	Run.blood = _amount("blood") * int(_b("credit.waiver.loss_mult")) - 1
	Run.crystals = {&"quartz": 1}
	if id == "shackle":
		var need := _amount("shackle") * int(_b("credit.waiver.loss_mult"))
		while Run.years_sys.wearable().size() >= need:
			Run.years_sys.wear_random(&"test")


func _uncovered(id: String) -> void:
	GameAPI.end_life(&"test")
	Flow.reset_between()
	_start(41)
	_offer()
	_short_of(id)
	_do("credit_open")


func _take_action(id: String) -> Dictionary:
	return GameAPI.available_actions().filter(func(a: Dictionary) -> bool:
		return a["id"] == &"credit_take" and a["params"]["term"] == id)[0]


func test_uncovered_loss_ends_run() -> void:
	var ended := Recorder.new(["life_ended"])
	for id: String in ["blood", "crystal", "shackle"]:
		_uncovered(id)
		var rows: Array = _credit()["terms"].filter(func(x: Dictionary) -> bool: return x["id"] == id)
		var row: Dictionary = rows[0]["waiver"]
		assert_eq([row["ok"], row["lose_ends_run"]], [true, true], id)
		var r: Dictionary = _bet(id, 0.0)["result"]
		assert_eq([r["won"], r["ends_run"]], [false, true])
		assert_true(Run.is_alive, "wynik najpierw widac, zycie konczy credit_take")
		assert_true(_credit()["waiver"]["ends_run"])
		assert_eq([_take_action(id)["cost"], _take_action(id)["preview"]], [{}, {"ends_run": true}])
		assert_eq(_why(_do("credit_close")), "waiver_used")
		var taken: int = rec.call(&"count", "credit_taken")
		assert_true(_take(id)["result"]["ends_run"])
		assert_false(Run.is_alive)
		assert_false(Hourglass.is_paused_by(&"credit"))
		assert_eq(ended.call(&"of", "life_ended")[-1]["reason"], "credit_gamble")
		assert_eq([GameAPI.last_summary["reason"], GameAPI.last_summary["outcome"], GameAPI.last_summary["won"]],
			["credit_gamble", LevelSystem.OUTCOME_FAILED, false])
		assert_eq(rec.call(&"count", "credit_taken"), taken, "bez pozyczki")
	ended.call(&"stop")


func test_uncovered_win_is_free() -> void:
	for id: String in ["blood", "crystal", "shackle"]:
		_uncovered(id)
		var before := [Run.blood, Run.crystals.duplicate(), Run.years_sys.shackles.size()]
		assert_false(_bet(id, 1.0)["result"]["ends_run"])
		assert_true(_take(id)["ok"])
		assert_true(Run.is_alive)
		assert_eq([Run.blood, Run.crystals, Run.years_sys.shackles.size()], before)


func test_uncovered_loss_survives_save() -> void:
	_uncovered("blood")
	_bet("blood", 0.0)
	assert_eq(Save.apply_run_dict(JSON.parse_string(JSON.stringify(Save.run_to_dict()))), "")
	assert_true(_credit()["waiver"]["ends_run"])
	_take("blood")
	assert_false(Run.is_alive)


func test_waiver_can_be_declined_without_cover() -> void:
	_offer()
	Run.blood = _amount("blood") * int(_b("credit.waiver.loss_mult")) - 1
	Run.crystals = {&"quartz": 1}
	_do("credit_open")
	assert_true(_take("blood")["ok"], "bez zakladu placi zwykla kare")
	assert_eq(_credit()["waiver"]["state"], "declined")
	assert_eq(rec.call(&"of", "credit_taken")[0]["waiver"], "declined")


func test_waiver_won_takes_nothing() -> void:
	_offer()
	Run.blood = 1000
	_do("credit_open")
	var sand := Run.sand_ticks
	var r: Dictionary = _bet("blood", 1.0)["result"]
	assert_eq([r["accepted"], r["won"], r["penalty"]], [true, true, 0])
	assert_eq([_credit()["state"], _credit()["waiver"]["state"]], ["open", "won"], "ekran czeka na credit_take")
	assert_eq([Run.blood, Run.sand_ticks], [1000, sand])
	assert_true(_take("blood")["ok"])
	assert_eq(Run.blood, 1000)
	assert_eq(Run.sand_ticks - sand, DB.balance.s_to_ticks(_b("credit.sand_s")))
	var got: Dictionary = rec.call(&"of", "credit_taken")[0]
	assert_eq([got["waiver"], got["amount"]], ["won", 0])
	assert_false(Hourglass.is_paused())


func test_waiver_is_final_and_single() -> void:
	_offer()
	Run.blood = 1000
	_do("credit_open")
	_bet("blood", 0.0)
	assert_eq(_why(_bet("blood", 1.0)), "waiver_used")
	assert_eq(_why(_take("shackle")), "waiver_used", "inna kara po przegranej niedostepna")
	assert_eq(_why(_do("credit_close")), "waiver_used", "nie da sie uciec")
	assert_eq(rec.call(&"count", "credit_waiver_resolved"), 1)
	assert_ne(tr("WHY_WAIVER_USED"), "WHY_WAIVER_USED")
	assert_ne(tr("ACTION_CREDIT_WAIVER_BET"), "ACTION_CREDIT_WAIVER_BET")


func test_waiver_lost_doubles_each_penalty() -> void:
	var mult := int(_b("credit.waiver.loss_mult"))
	for id: String in ["blood", "crystal", "shackle"]:
		GameAPI.end_life(&"test")
		Flow.reset_between()
		_start(31)
		_offer()
		Run.blood = 1000
		Run.crystals = {&"onyx": 1, &"quartz": 1}
		_do("credit_open")
		assert_eq(_bet(id, 0.0)["result"]["penalty"], _amount(id) * mult)
		assert_true(_take(id)["ok"], id)
		var got: Dictionary = rec.call(&"of", "credit_taken")[-1]
		assert_eq([got["waiver"], got["amount"]], ["lost", _amount(id) * mult])
		match id:
			"blood":
				assert_eq(Run.blood, 1000 - _amount(id) * mult)
			"crystal":
				assert_eq(Run.crystals, {}, "dwie kary = dwa najtansze, takze roznych rodzajow")
				assert_eq(got["crystals"], ["quartz", "onyx"])
			"shackle":
				var worn: Array = got["shackles"]
				assert_eq([worn.size(), Run.years_sys.shackles.size()], [mult, mult])
				assert_ne(worn[0], worn[1], "dwoje roznych Kajdan")


func test_waiver_result_survives_save() -> void:
	_offer()
	Run.blood = 1000
	_do("credit_open")
	_bet("blood", 0.0)
	var d := Save.run_to_dict()
	assert_eq(Save.apply_run_dict(JSON.parse_string(JSON.stringify(d))), "")
	assert_eq([_credit()["state"], _credit()["waiver"]["state"], _credit()["waiver"]["term"]], ["open", "lost", "blood"])
	assert_true(_take("blood")["ok"])
	assert_eq(Run.blood, 1000 - _amount("blood") * int(_b("credit.waiver.loss_mult")))


func test_waiver_deterministic() -> void:
	var got: Array = []
	for i in 2:
		GameAPI.end_life(&"test")
		Flow.reset_between()
		_start(77)
		var seq: Array = []
		for n in 20:
			Run.credit._bet_waiver(Run.credit.term("blood"))
			seq.append(Run.credit.waiver_state)
		got.append(seq)
	assert_eq(got[0], got[1])
	assert_true(got[0].has(&"won") and got[0].has(&"lost"))


func test_random_bot_settles_open_credit() -> void:
	var bets := 0
	for i in 20:
		GameAPI.end_life(&"test")
		Flow.reset_between()
		_start(100 + i)
		_offer()
		Run.blood = 1000 * (i % 2)  # co drugi bot bez pokrycia przegranej
		_do("credit_open")
		var bot := BotRandom.new(i)
		bot.act_chance = 1.0
		for n in 60:
			if Run.credit.is_open():
				bot.step()
		assert_false(Run.credit.is_open(), "bot nie utknal na ekranie")
		bets += int(Run.credit.waiver_settled())
	assert_gt(bets, 0, "bot czasem gra o umorzenie")
