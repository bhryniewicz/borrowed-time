extends GutTest
# Q-179 (M9): klucze polityki Lat BotBase – break_ids (Zerwanie po id), key_year (Klucz na +1 rok, gdy zaden cel
# z economy.keys nie jest dostepny), reroll_offer_max (reroll oferty demona za Lata) – oraz bot chciwy (greedy).
# Bot dziala tylko przez available_actions()/decide() (wym. 4).

const Fx := preload("res://tests/fixtures/shackle_fixtures.gd")
const BotGreedy := preload("res://scripts/sim/bots/bot_greedy.gd")

var bot: BotBase = null


func before_each() -> void:
	EventBus.disable_log()
	GameAPI.max_ticks = 0
	Meta.reset()
	Fx.install()
	GameAPI.start_life({"seed": 97})
	Run.tutorial.skip_all()
	Run.demon.clear()
	Hourglass.add_sand(DB.balance.s_to_ticks(3000.0), &"debug")
	bot = BotGreedy.new(97)
	bot.cache_reads = false


func after_each() -> void:
	GameAPI.end_life(&"test")
	DB.reset_overrides()
	Meta.reset()


func _set_years(pol: Dictionary) -> void:
	bot.set(&"params", {"years": pol, "economy": {"keys": []}, "schematics": {"offer": ["verdict"]}})


func test_greedy_defaults_spend_years() -> void:
	var b := BotGreedy.new(1)
	assert_eq(b.bot_name, &"greedy")
	var pol: Dictionary = b.years_policy()
	assert_eq(int(pol.get("years_reserve", -1)), 0, "chciwy nic nie odklada")
	assert_gt(int(pol.get("reroll_offer_max", 0)), 0)
	assert_true(bool(pol.get("key_year", false)))


func test_break_ids() -> void:
	Run.years_sys._wear(YearsSystem.shackle(&"heavy_sand"))
	Run.years = 50.0
	_set_years({"break_ids": ["heavy_sand"]})
	bot.years_step()
	assert_false(Run.years_sys.shackles.has(&"heavy_sand"), "Zerwanie po id")
	assert_lt(Run.years, 50.0)


func test_key_year_only_when_no_economy_target() -> void:
	Run.add_keys(1, &"test")
	bot.set(&"params", {"years": {"key_year": true}, "economy": {"keys": ["workshop"]}})
	bot.years_step()
	assert_eq(Run.keys, 1, "Warsztat z economy.keys ma pierwszenstwo")
	_set_years({"key_year": true})
	bot.years_step()
	assert_eq(Run.keys, 0)
	assert_almost_eq(float(Run.years_sys.by_source.get("key", 0.0)), 1.0, 0.0001)


func test_reroll_offer_max() -> void:
	Run.schematics.make_offer()
	if not Run.schematics.has_offer():
		pass_test("brak kandydatow oferty na starcie")
		return
	Run.years = 100.0
	# Rodzina, ktorej w ofercie nigdy nie ma – reroll do limitu.
	bot.set(&"params", {"years": {"reroll_offer_max": 2}, "schematics": {"offer": ["no_such_family"]}})
	bot.call(&"_reroll_offer", ["no_such_family"])
	assert_eq(Run.schematics.rerolls, 2, "najwyzej reroll_offer_max na zycie")
	bot.call(&"_reroll_offer", ["no_such_family"])
	assert_eq(Run.schematics.rerolls, 2)
	assert_true(Run.schematics.has_offer())
