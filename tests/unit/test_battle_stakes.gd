extends GutTest
# Stawki automatu bitewnego: koszt, przyrost komor, przeladowanie, akcja battle_set_stake, zapis, wybor bota.

const Flow := preload("res://tests/fixtures/phase_flow.gd")
const Recorder := preload("res://tests/fixtures/event_recorder.gd")
const PLANS := [[{"kind": "horde", "count": 30}], [{"kind": "horde", "count": 1}]]
const CELLS := 9
const RICH := 1000

var rec: RefCounted = null


func before_each() -> void:
	rec = Recorder.new(["battle_reels_spun", "spell_cast", "battle_stake_changed"])


func after_each() -> void:
	rec.call(&"stop")
	Flow.stop()


func _horde(overrides: Dictionary = {}) -> void:
	Flow.start({"phase.boss.mini_hp": 20}.merged(overrides), PLANS)
	assert_true(Flow.until(PhaseSystem.HORDE))
	Run.blood = RICH


func _bet(level: int) -> bool:
	return bool(GameAPI.decide({"id": "battle_set_stake", "params": {"level": level}})["ok"])


func _only(spell: String, need: int) -> Dictionary:
	return {"battle_reels.symbols": [{"id": spell, "weight": 1, "spell": spell}],
		"battle_reels.spells.%s.charge_need" % spell: need}


func _stakes() -> Array:
	return DB.balance.get_value("battle_reels.stakes")


func test_higher_stake_has_better_rate() -> void:
	var last := 0.0
	for s: Dictionary in _stakes():
		var rate := float(s["gain_mult"]) / float(s["cost_mult"])
		assert_gt(rate, last)
		last = rate
	assert_eq(_stakes().size(), 3)
	assert_true(bool(_stakes()[2]["overload"]))


func test_action_only_in_battle_free_no_pause() -> void:
	Flow.start({}, PLANS)
	assert_eq(Flow.action(&"battle_set_stake")["why_disabled"], PhaseSystem.WHY_WRONG_PHASE)
	assert_false(_bet(2))
	Flow.stop()
	_horde()
	assert_false(_bet(1), "juz wybrana")
	assert_true(_bet(3))
	assert_false(_bet(4))
	assert_eq(Run.blood, RICH)
	assert_false(Hourglass.is_paused())
	assert_eq(Run.battle.stake, 3)
	var ev: Dictionary = rec.call(&"of", "battle_stake_changed")[0]
	assert_eq([ev["level"], ev["prev"]], [3, 1])
	Flow.stop()
	GameAPI.start_life({"seed": 1})
	assert_true(Flow.action(&"battle_set_stake").is_empty(), "poza petla pietra nie ma stawek")


func test_pull_costs_and_fills_by_stake() -> void:
	_horde(_only("overtime", 1000))
	var base := int(DB.balance.get_value("battle_reels.cost.blood"))
	for level in range(1, 4):
		if level > 1:
			assert_true(_bet(level))
		Run.blood = RICH
		Run.battle.meters = {}
		var s: Dictionary = _stakes()[level - 1]
		var price := roundi(base * float(s["cost_mult"]))
		assert_eq(Flow.action(&"battle_pull")["cost"], {"blood": price})
		assert_true(Flow.act(&"battle_pull"))
		assert_eq(Run.blood, RICH - price)
		var gained := floori(CELLS * float(s["gain_mult"]))
		assert_eq(Run.battle.to_json()["last"]["gained"]["overtime"], gained)
		assert_eq(Run.battle.meters_json()[0]["have"], gained)
	Run.blood = base
	assert_eq(Flow.action(&"battle_pull")["why_disabled"], CounterSystem.WHY_NO_CURRENCY, "wyzsza stawka – za malo Krwi")


## 9 × 2,5 = 22,5: polowka nie ginie, dwa krecenia daja 45.
func test_half_symbols_carry_over() -> void:
	var half := [{"cost_mult": 1, "gain_mult": 2.5, "overload": false}]
	_horde(_only("overtime", 1000).merged({"battle_reels.stakes": half}))
	assert_true(Flow.act(&"battle_pull"))
	assert_eq(Run.battle.meters_json()[0]["have"], 22)
	assert_true(Flow.act(&"battle_pull"))
	assert_eq(Run.battle.meters_json()[0]["have"], 45)
	assert_eq(Run.battle.last_gained["overtime"], 23)


func test_overload_casts_stronger() -> void:
	_horde(_only("overtime", CELLS * 6))
	assert_true(_bet(3))
	var sand := Run.sand_ticks
	assert_true(Flow.act(&"battle_pull"))
	var one := DB.balance.s_to_ticks(float(DB.balance.get_value("battle_reels.spells.overtime.effect.value")))
	var extra := int(DB.balance.get_value("battle_reels.overload_count"))
	assert_gt(extra, 0)
	assert_eq(Run.sand_ticks - sand, one * (1 + extra))
	var ev: Dictionary = rec.call(&"of", "spell_cast")[0]
	assert_eq([ev["count"], ev["overload"]], [1 + extra, true])
	assert_true(bool(rec.call(&"of", "battle_reels_spun")[0]["spells"][0]["overload"]))
	assert_eq(int(rec.call(&"of", "battle_reels_spun")[0]["stake"]), 3)
	_bet(1)
	DB.balance.override("battle_reels.spells.overtime.charge_need", CELLS)
	assert_true(Flow.act(&"battle_pull"))
	assert_false(bool(rec.call(&"of", "spell_cast")[1]["overload"]), "nizsza stawka bez przeladowania")


func test_snapshot_and_save() -> void:
	_horde()
	assert_true(_bet(2))
	Flow.act(&"battle_pull")
	var j: Dictionary = GameAPI.snapshot()["run"]["battle_reels"]
	assert_eq(j["stake"], 2)
	assert_eq(j["stakes"].size(), 3)
	assert_eq(j["stakes"][1], {"level": 2, "cost": BattleReelSystem.cost(2), "gain_mult": 2.5, "overload": false})
	assert_eq(j["cost"], BattleReelSystem.cost(2))
	var before := JSON.stringify(Run.snapshot())
	var d: Dictionary = JSON.parse_string(JSON.stringify(Save.run_to_dict()))
	_bet(1)
	assert_true(bool(GameAPI.resume_from_save(d)["ok"]))
	assert_eq(Run.battle.stake, 2)
	assert_eq(JSON.stringify(Run.snapshot()), before)


func test_no_stakes_for_lines_and_charges() -> void:
	for o: Dictionary in [{"battle_reels.mode": "lines"}, {"battle_reels.pay": "charges"}]:
		_horde(o)
		assert_true(Flow.action(&"battle_set_stake").is_empty())
		assert_eq(Run.battle.to_json()["stakes"], [])
		Flow.stop()


func test_bot_raises_stake_when_rich() -> void:
	_horde({"battle_reels.cost": {"blood": 10}})
	var bot := BotBase.new(1)
	bot.phase_step()
	assert_eq(Run.battle.stake, 3)
	Run.blood = bot.battle_reserve + 20
	GameAPI.advance(1)
	bot.phase_step()
	assert_lt(Run.battle.stake, 3)
	bot.battle_stake = 3
	GameAPI.advance(1)
	bot.phase_step()
	assert_eq(Run.battle.stake, 3, "stala stawka")


func test_validate_catches_bad_stakes() -> void:
	assert_eq(BattleReelSystem.validate(), [] as Array[String])
	DB.balance.override("battle_reels.stakes", [{"cost_mult": 0, "gain_mult": 1, "overload": false}])
	assert_eq(BattleReelSystem.validate().size(), 1)
