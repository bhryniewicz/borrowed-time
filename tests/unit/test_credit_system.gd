extends GutTest
# Godzina na kredyt (decyzja autora 22.12.2026, CreditSystem): jedna oferta na zycie z timerem, trzy warunki spelniane
# od razu, blokady z powodem, pauza piasku na ekranie, zapis zycia, bot, determinizm.

const Flow := preload("res://tests/fixtures/flow.gd")
const Recorder := preload("res://tests/fixtures/event_recorder.gd")
const BotBloody := preload("res://scripts/sim/bots/bot_bloody.gd")

var rec: RefCounted = null


func before_each() -> void:
	EventBus.disable_log()
	GameAPI.end_life(&"test")
	Flow.reset_between()
	GameAPI.max_ticks = 0
	GameAPI.sim_mode = true
	Meta.reset()
	_start(2212)
	rec = Recorder.new(["credit_offered", "credit_taken", "credit_expired", "credit_declined", "shackle_picked",
		"screen_opened", "screen_closed"])


func after_each() -> void:
	rec.call(&"stop")
	GameAPI.end_life(&"test")
	DB.reset_overrides()
	Meta.reset()


func _start(life_seed: int) -> void:
	GameAPI.start_life({"seed": life_seed})
	Run.tutorial.skip_all()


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
	assert_eq(GameAPI.last_summary["credit"], {"state": "open", "term": ""})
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


func test_bot_takes_cheapest() -> void:
	var bot: BotBase = BotBloody.new(3)
	_offer()
	Run.blood = 0
	Run.crystals = {}
	bot.economy_step()
	assert_eq(String(Run.credit.state), "offered", "nie stac – bot nie bierze Kajdan")
	Run.blood = 1000
	bot.cache_reads = false
	bot._credit_step({})
	assert_eq(Run.credit.taken_term, "blood")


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
