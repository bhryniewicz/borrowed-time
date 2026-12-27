extends GutTest
# Automat przygotowawczy za monety (reels.fuel coins; autor 27.12.2026): koszt, odmowa, zegar bez zmian, darmowe
# krecenia, zwrot, monety na start, przelacznik na czas, boty krecace oboma automatami.

const Flow := preload("res://tests/fixtures/phase_flow.gd")
const Recorder := preload("res://tests/fixtures/event_recorder.gd")
const COST := 10
const DUD := [{"id": "dud", "weight": 1}]
const SOUL := [{"id": "soul", "weight": 1, "res": "souls", "amount": 6, "grade": 1}]
const PLANS := [[{"kind": "wave", "count": 6}, {"kind": "horde", "count": 6}], [{"kind": "horde", "count": 1}]]

var rec: RefCounted = null


func before_each() -> void:
	rec = Recorder.new(["reels_spun", "currency_changed", "battle_reels_spun"])


func after_each() -> void:
	rec.call(&"stop")
	Flow.stop()


func _start(overrides: Dictionary = {}) -> void:
	Flow.start({"reels.fuel": "coins", "reels.cost_coins": COST, "reels.start_coins": 0,
		"reels.symbols": DUD}.merged(overrides, true), PLANS)
	rec.call(&"clear")


func _fuel() -> Dictionary:
	return GameAPI.snapshot()["run"]["reels"]["fuel"]


func test_data_gives_5_to_8_first_pulls() -> void:
	DB.reset_overrides()
	assert_eq(DB.balance.get_value("reels.fuel"), "coins")
	assert_eq(ReelSystem.ReelFuel.validate(), [] as Array[String])
	GameAPI.start_life({"seed": 1})
	assert_eq(Run.blood, ReelSystem.ReelFuel.start_coins())
	assert_between(int(_fuel()["pulls_left"]), 5, 8)


func test_pull_takes_coins_not_time() -> void:
	_start()
	Run.blood = 2 * COST + 5
	Run.souls = 7
	var sand := Run.sand_ticks
	assert_eq(Flow.action(&"pull_lever")["cost"], {"blood": COST})
	assert_true(Flow.act(&"pull_lever"))
	assert_eq([Run.blood, Run.souls, Run.sand_ticks], [COST + 5, 7, sand])
	assert_eq(rec.call(&"of", "reels_spun")[0]["cost"], {"blood": COST})
	var paid: Dictionary = rec.call(&"of", "currency_changed")[0]
	assert_eq([paid["currency"], int(paid["delta"]), paid["source"]], ["blood", -COST, "reels_spin"])
	assert_eq(_fuel(), {"mode": "coins", "currency": "blood", "have": float(COST + 5), "cost": float(COST),
		"pulls_left": 1})


func test_no_coins_refuses_with_reason() -> void:
	_start()
	Run.blood = COST - 1
	var a := Flow.action(&"pull_lever")
	assert_eq([a["enabled"], a["why_disabled"]], [false, &"no_blood"])
	assert_ne(tr("WHY_NO_BLOOD"), "WHY_NO_BLOOD")
	assert_false(Flow.act(&"pull_lever"))
	assert_eq(Run.blood, COST - 1)
	Run.blood = COST
	assert_true(Flow.act(&"pull_lever"), "dokladnie tyle, ile kosztuje")
	assert_eq(Run.blood, 0)


func test_free_spins_cost_nothing() -> void:
	_start()
	Run.blood = 0
	Run.reels.class_power.armed = ReelClassPower.FX_FREE_SPIN
	assert_eq(Flow.action(&"pull_lever")["cost"], {})
	assert_true(Flow.act(&"pull_lever"))
	var p: Dictionary = rec.call(&"of", "reels_spun")[0]
	assert_eq([p["cost"], p["class_power"]["saved"]], [{"blood": 0}, {"blood": COST}])
	Run.reels.mode = ReelSystem.MODE_BONUS
	Run.reels.bonus_spins_left = 1
	assert_true(bool(Flow.action(&"pull_lever")["enabled"]), "bonus za darmo")


func test_refund_gives_coins_back() -> void:
	_start()
	Run.blood = COST
	Run.reels.class_power.armed = ReelClassPower.FX_REFUND
	assert_true(Flow.act(&"pull_lever"))
	assert_eq(Run.blood, COST)
	DB.balance.override("reels.symbols", SOUL)
	Run.reels.class_power.armed = ReelClassPower.FX_REFUND
	assert_true(Flow.act(&"pull_lever"))
	assert_eq(Run.blood, 0, "wygrana = bez zwrotu")


func test_time_switch_restores_seconds() -> void:
	_start({"reels.fuel": "time", "reels.start_coins": 60, "reels.cost_sand": 5})
	assert_eq(Run.blood, 0, "monety na start tylko przy coins")
	var sand := Run.sand_ticks
	assert_eq(Flow.action(&"pull_lever")["cost"], {"sand_s": 5.0})
	assert_true(Flow.act(&"pull_lever"))
	assert_eq(Run.sand_ticks, sand - DB.balance.s_to_ticks(5.0))


func test_validate_catches_bad_fuel() -> void:
	DB.balance.override("reels.fuel", "krew")
	assert_eq(ReelSystem.ReelFuel.validate().size(), 1)
	DB.balance.override("reels.fuel", "coins")
	DB.balance.override("reels.cost_coins", 0)
	assert_eq(ReelSystem.ReelFuel.validate().size(), 1)


func test_random_bot_spins_both_machines() -> void:
	_start({"reels.start_coins": 60, "reels.symbols": SOUL, "battle_reels.fuel": "souls",
		"battle_reels.cost_souls": 5})
	var bot := BotRandom.new(1)
	bot.act_chance = 0.0
	assert_eq(Run.phase.phase, PhaseSystem.PREP_START)
	bot.phase_step()
	assert_eq(rec.call(&"count", "reels_spun"), bot.lever_pulls_per_step, "krecenia przed fala")
	assert_true(BattleReelSystem.active(), "bot od razu zaczyna fale")
	GameAPI.advance(1)
	bot.phase_step()
	assert_gt(rec.call(&"count", "battle_reels_spun"), 0)


func test_floor_bot_keeps_coin_reserve_and_spins_every_wave() -> void:
	_start({"reels.symbols": SOUL, "battle_reels.fuel": "souls", "battle_reels.cost_souls": 5})
	var bot: BotBase = load("res://scripts/sim/bots/bot_floor.gd").new(3)
	assert_true(bot.call(&"load_profile", "zrownowazony"))
	bot.get(&"params").merge({"order": ["lever"], "lever_reserve": COST}, true)
	Run.blood = 2 * COST
	Run.souls = 0
	bot.step()
	assert_eq([rec.call(&"count", "reels_spun"), Run.blood], [1, COST])
	assert_true(Flow.act(&"start_wave"))
	GameAPI.advance(DB.balance.s_to_ticks(10.0))
	Run.souls = 5
	bot.phase_step()
	assert_eq(rec.call(&"count", "battle_reels_spun"), 1, "zwykla fala, nie tylko horda")
