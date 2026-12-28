extends GutTest
# Paliwo automatu bitewnego: Dusze zamiast Krwi (battle_reels.fuel), odmowa no_souls, ladunek 0..1, bot, zapis.

const Flow := preload("res://tests/fixtures/phase_flow.gd")
const Recorder := preload("res://tests/fixtures/event_recorder.gd")
const PLANS := [[{"kind": "horde", "count": 30}], [{"kind": "horde", "count": 1}]]
const COST := 5
const FULL_PULLS := 8

var rec: RefCounted = null


func before_each() -> void:
	rec = Recorder.new(["battle_reels_spun", "currency_changed"])


func after_each() -> void:
	rec.call(&"stop")
	Flow.stop()


func _horde(overrides: Dictionary = {}) -> void:
	Flow.start({"phase.boss.mini_hp": 100000, "battle_reels.fuel": "souls", "battle_reels.cost_souls": COST,
		"battle_reels.fuel_full_pulls": FULL_PULLS}.merged(overrides, true), PLANS)
	assert_true(Flow.until(PhaseSystem.HORDE))
	Run.blood = 0
	Run.souls = 0


func _fuel() -> Dictionary:
	return GameAPI.snapshot()["run"]["battle_reels"]["fuel"]


func _bet(level: int) -> void:
	assert_true(bool(GameAPI.decide({"id": "battle_set_stake", "params": {"level": level}})["ok"]))


func test_data_runs_on_souls() -> void:
	DB.reset_overrides()
	assert_eq(DB.balance.get_value("battle_reels.fuel"), "souls")
	assert_eq(BattleReelSystem.BattleFuel.validate(), [] as Array[String])


func test_pull_takes_souls_not_blood_nor_time() -> void:
	_horde()
	Run.souls = 12
	Run.blood = 100
	var sand := Run.sand_ticks
	assert_eq(Flow.action(&"battle_pull")["cost"], {"souls": COST})
	rec.call(&"clear")
	assert_true(Flow.act(&"battle_pull"))
	assert_eq([Run.souls, Run.blood], [12 - COST, 100])
	assert_gte(Run.sand_ticks, sand)
	var paid: Dictionary = rec.call(&"of", "currency_changed")[0]
	assert_eq([paid["currency"], int(paid["delta"]), paid["source"]], ["souls", -COST, "battle_pull"])
	var spun: Dictionary = rec.call(&"of", "battle_reels_spun")[0]
	assert_eq(int(spun["fuel"]["have"]), 12 - COST, "stan po zaplacie")
	assert_eq(int(spun["fuel"]["pulls_left"]), 1)


func test_no_souls_is_refused_with_reason() -> void:
	_horde()
	Run.blood = 1000
	Run.souls = COST - 1
	var a := Flow.action(&"battle_pull")
	assert_false(bool(a["enabled"]))
	assert_eq(a["why_disabled"], &"no_souls")
	assert_false(Flow.act(&"battle_pull"))
	assert_eq(Run.souls, COST - 1)
	assert_ne(tr("WHY_NO_SOULS"), "WHY_NO_SOULS")


func test_charge_and_pulls_left() -> void:
	_horde()
	assert_eq(_fuel(), {"mode": "souls", "currency": "souls", "have": 0, "cost": COST, "pulls_left": 0, "charge": 0.0,
		"full": COST * FULL_PULLS})
	Run.souls = floori(COST * FULL_PULLS / 2.0) + 1
	assert_eq(int(_fuel()["pulls_left"]), floori(FULL_PULLS / 2.0))
	var level := float(_fuel()["charge"])
	assert_almost_eq(level, 0.525, 0.001)
	_bet(3)
	assert_eq(int(_fuel()["cost"]), COST * 4)
	assert_eq(int(_fuel()["pulls_left"]), 1)
	assert_eq(float(_fuel()["charge"]), level, "stawka nie rusza slupa")
	Run.souls = 10000
	assert_eq(float(_fuel()["charge"]), 1.0)


func test_currency_switch_restores_blood() -> void:
	_horde({"battle_reels.fuel": "currency", "battle_reels.cost": {"blood": 20}})
	Run.blood = 45
	assert_eq(Flow.action(&"battle_pull")["cost"], {"blood": 20})
	assert_eq([_fuel()["currency"], int(_fuel()["pulls_left"])], ["blood", 2])
	Run.blood = 0
	assert_eq(Flow.action(&"battle_pull")["why_disabled"], CounterSystem.WHY_NO_CURRENCY)


func test_both_shows_the_scarcer_one() -> void:
	_horde({"battle_reels.fuel": "both", "battle_reels.cost": {"blood": 20}})
	Run.blood = 20
	Run.souls = 50
	assert_eq(Flow.action(&"battle_pull")["cost"], {"blood": 20, "souls": COST})
	assert_eq([_fuel()["currency"], int(_fuel()["pulls_left"])], ["blood", 1])
	assert_true(Flow.act(&"battle_pull"))
	assert_eq([Run.blood, Run.souls], [0, 50 - COST])


func test_free_and_charges_have_no_fuel_limit() -> void:
	_horde({"battle_reels.pay": "charges"})
	assert_eq(BattleReelSystem.cost(1), {})
	assert_eq([int(_fuel()["pulls_left"]), float(_fuel()["charge"])], [-1, 1.0])
	assert_true(Flow.act(&"battle_pull"))


func test_bot_spends_last_souls() -> void:
	_horde()
	Run.souls = COST
	var bot := BotBase.new(1)
	bot.phase_step()
	assert_eq(Run.souls, 0)
	GameAPI.advance(1)
	bot.phase_step()
	assert_eq(rec.call(&"count", "battle_reels_spun"), 1)


func test_save_keeps_fuel() -> void:
	_horde()
	Run.souls = 23
	var before := _fuel()
	var d: Dictionary = JSON.parse_string(JSON.stringify(Save.run_to_dict()))
	Run.souls = 0
	assert_true(bool(GameAPI.resume_from_save(d)["ok"]))
	assert_eq(_fuel(), before)


func _coin_feed() -> Dictionary:
	return GameAPI.decide({"id": "buy_counter", "params": {"item": "coin_feed"}})


## Towar coin_feed: do konca zlecenia automat bojowy bierze monety, Dusze zostaja; zapis to trzyma.
func test_coin_feed_switches_to_coins_for_the_job() -> void:
	Flow.start({"phase.boss.mini_hp": 100000, "battle_reels.fuel": "souls", "battle_reels.cost_souls": COST,
		"counter.shelf_by_floor": [99]}, PLANS)
	var changed := Recorder.new(["battle_fuel_changed"])
	var price := int(DB.balance.get_value("counter.coin_feed_cost"))
	var coins := int(DB.balance.get_value("battle_reels.cost.blood"))
	Run.blood = price + coins
	Run.souls = 50
	assert_eq(_fuel()["mode"], "souls")
	assert_true(bool(_coin_feed()["ok"]))
	assert_eq(Run.blood, coins)
	assert_eq(changed.of("battle_fuel_changed"), [{"mode": "currency", "prev": "souls", "source": "counter:coin_feed"}])
	assert_eq([_fuel()["mode"], _fuel()["currency"], int(_fuel()["cost"])], ["currency", "blood", coins])
	assert_false(Run.counter.pool().has(&"coin_feed"), "drugi raz nic by nie dal")
	assert_false(bool(_coin_feed()["ok"]))
	var d: Dictionary = JSON.parse_string(JSON.stringify(Save.run_to_dict()))
	assert_true(bool(GameAPI.resume_from_save(d)["ok"]))
	assert_eq(_fuel()["mode"], "currency", "zapis")
	assert_true(Flow.until(PhaseSystem.HORDE))
	Run.blood = coins
	Run.souls = 50
	assert_eq(Flow.action(&"battle_pull")["cost"], {"blood": coins})
	assert_true(Flow.act(&"battle_pull"))
	assert_eq([Run.blood, Run.souls], [0, 50])
	assert_eq(Flow.action(&"battle_pull")["why_disabled"], CounterSystem.WHY_NO_CURRENCY)
	changed.stop()
	GameAPI.end_life(&"test")
	GameAPI.start_life({"seed": 5})
	assert_eq(BattleReelSystem.BattleFuel.mode(), "souls", "nowe zlecenie znow na Duszach")


func test_removed_source_restores_fuel() -> void:
	_horde()
	assert_true(Run.effects.apply_effect({"type": "battle_fuel_set", "fuel": "currency"}, &"counter:coin_feed"))
	assert_eq(_fuel()["mode"], "currency")
	assert_eq(BattleReelSystem.BattleFuel.data_mode(), "souls")
	Run.effects.remove_source(&"counter:coin_feed")
	assert_eq(_fuel()["mode"], "souls")
	assert_eq(BattleReelSystem.BattleFuel.validate_effect({"fuel": "steam"}).size(), 1)
	assert_eq(BattleReelSystem.BattleFuel.validate_effect({"fuel": "currency"}).size(), 0)


func test_validate_catches_bad_fuel() -> void:
	DB.balance.override("battle_reels.fuel", "steam")
	DB.balance.override("battle_reels.fuel_full_pulls", 0)
	assert_eq(BattleReelSystem.BattleFuel.validate().size(), 2)
	DB.balance.override("battle_reels.fuel", "souls")
	DB.balance.override("battle_reels.cost_souls", 0)
	assert_eq(BattleReelSystem.BattleFuel.validate().size(), 2)
