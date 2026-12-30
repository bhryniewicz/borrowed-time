extends GutTest
# Los Ocalonego: trzy opcje z danych gry (decyzja autora 29.12.2026) – Alembik, monety, Dusze.

const BOT_FLOOR := preload("res://scripts/sim/bots/bot_floor.gd")

var _picked: Array = []
var _paid: Array = []


func before_each() -> void:
	EventBus.disable_log()
	GameAPI.max_ticks = 0
	GameAPI.sim_mode = true
	Meta.reset()
	_picked = []
	_paid = []
	GameAPI.start_life({"seed": 100})
	EventBus.reels_survivor_picked.connect(_on_picked)
	EventBus.currency_changed.connect(_on_paid)


func after_each() -> void:
	EventBus.reels_survivor_picked.disconnect(_on_picked)
	EventBus.currency_changed.disconnect(_on_paid)
	GameAPI.end_life(&"test")
	DB.reset_overrides()


func _on_picked(p: Dictionary) -> void:
	_picked.append(p)


func _on_paid(p: Dictionary) -> void:
	_paid.append(p)


func _picks() -> Array:
	return GameAPI.available_actions().filter(
		func(a: Dictionary) -> bool: return a["id"] == ReelSystem.ACTION_SURVIVOR_PICK)


func _pick(target: String) -> Dictionary:
	return GameAPI.decide({"id": "reels_survivor_pick", "params": {"target": target}})


func _cfg(target: String) -> int:
	return int(DB.balance.get_value("reels.survivor.payouts.%s.amount" % target, 0))


func test_three_options_show_their_numbers() -> void:
	Run.reels.survivor_pending = 1
	var list := _picks()
	assert_eq(list.map(func(a: Dictionary) -> String: return a["params"]["target"]), ["alembic", "coins", "souls"])
	assert_true(list.all(func(a: Dictionary) -> bool: return a["enabled"] and a["cost"] == {}))
	assert_eq(float(list[0]["preview"]["time_s"]), float(DB.balance.get_value("survivors.alembic_time_s", 0)))
	assert_eq(int(list[0]["preview"]["free"]), Run.survivors.cauldrons.size())
	assert_eq([list[1]["preview"]["currency"], list[1]["preview"]["amount"]], ["blood", _cfg("coins")])
	assert_eq([list[2]["preview"]["currency"], list[2]["preview"]["amount"]], ["souls", _cfg("souls")])


func test_alembic_as_before() -> void:
	Run.reels.survivor_pending = 1
	var before := [Run.blood, Run.souls]
	assert_true(bool(_pick("alembic")["ok"]))
	assert_eq(Run.survivors.cauldrons[0].state(), SurvivorSystem.CAULDRON_WORKING)
	assert_eq([Run.blood, Run.souls], before)
	assert_eq([_picked[0]["cauldron"], _picked[0]["currency"], _picked[0]["amount"]], [0, "", 0])


func test_coins_and_souls_pay_at_once() -> void:
	for t: String in ["coins", "souls"]:
		_picked = []
		_paid = []
		Run.reels.survivor_pending = 1
		var before := {"blood": Run.blood, "souls": Run.souls}
		var cur := "blood" if t == "coins" else "souls"
		assert_true(bool(_pick(t)["ok"]))
		before[cur] += _cfg(t)
		assert_eq({"blood": Run.blood, "souls": Run.souls}, before, t)
		assert_eq([_picked[0]["target"], _picked[0]["currency"], _picked[0]["amount"], _picked[0]["pending"]],
			[t, cur, _cfg(t), 0])
		assert_eq(str(_paid[0]["source"]), String(SurvivorSystem.SOURCE_CASH))
		assert_eq(int(Run.survivors.choices[t]), 1)
	assert_eq(Run.survivors.free_cauldrons(), Run.survivors.cauldrons.size(), "naczynia puste")


func test_queue_and_full_alembic_do_not_block() -> void:
	Run.reels.survivor_pending = 3
	while Run.survivors.free_cauldrons() > 1:
		Run.survivors.brew(Run.survivors.spawn(0))
	assert_true(bool(_pick("alembic")["ok"]))
	assert_eq(_pick("alembic")["reason"], String(GameAPI.REASON_NOT_AVAILABLE), "ostatnie wolne naczynie zajete")
	assert_eq(_picks()[0]["why_disabled"], SurvivorSystem.WHY_NO_CAULDRON)
	assert_true(Run.reels.survivor_waiting())
	assert_true(bool(_pick("coins")["ok"]))
	assert_true(bool(_pick("souls")["ok"]))
	assert_eq(_picked.map(func(p: Dictionary) -> int: return p["pending"]), [2, 1, 0])
	assert_true(_picks().is_empty())
	assert_true(bool(Run.reels.can_spin()["ok"]))


func test_helpers_outside_the_list_are_refused() -> void:
	DB.balance.override("helpers.enabled", true)
	Run.reels.survivor_pending = 1
	assert_eq(_pick("executioner")["reason"], String(GameAPI.REASON_NOT_AVAILABLE))
	assert_eq(Run.reels.survivor_pending, 1)


func test_pending_choice_survives_save() -> void:
	Run.reels.survivor_pending = 2
	var before := _picks()
	var d: Dictionary = JSON.parse_string(JSON.stringify(Save.run_to_dict()))
	assert_eq(Save.apply_run_dict(d), "")
	assert_eq(_picks(), before)
	assert_true(bool(_pick("souls")["ok"]))
	assert_eq(Run.reels.survivor_pending, 1)


func test_floor_bot_falls_back_when_alembic_is_full() -> void:
	var bot: BotBase = BOT_FLOOR.new(1)
	assert_true(bot.call(&"load_profile", "hazardzista"))  # lista profilu: pomocnicy i Alembik
	Run.reels.survivor_pending = 2
	while Run.survivors.free_cauldrons() > 1:
		Run.survivors.brew(Run.survivors.spawn(0))
	assert_true(bot.call(&"_survivor"))
	assert_true(bot.call(&"_survivor"))
	assert_eq(_picked.map(func(p: Dictionary) -> String: return p["target"]), ["alembic", "coins"])
	assert_eq(Run.reels.survivor_pending, 0)


func test_random_bot_same_seed_same_choices() -> void:
	var runs: Array = []
	for i in 2:
		GameAPI.end_life(&"test")
		GameAPI.start_life({"seed": 5})
		_picked = []
		Run.reels.survivor_pending = 6
		Run.blood = 0  # bez krecenia
		var bot := BotRandom.new(9)
		for n in 4:
			bot.lever_step()
		assert_eq(Run.reels.survivor_pending, 0, "bot niczego nie zostawia")
		runs.append(_picked.map(func(p: Dictionary) -> String: return p["target"]))
	assert_eq(runs[0], runs[1])


func test_bad_data_is_reported() -> void:
	assert_eq(ReelSystem.validate_bonus(), [] as Array[String])
	DB.balance.override("reels.survivor.targets", ["alembic", "nobody"])
	DB.balance.override("reels.survivor.payouts.coins.amount", 0)
	assert_eq(ReelSystem.validate_bonus().size(), 1)
	DB.balance.override("reels.survivor.targets", ["coins"])
	assert_eq(ReelSystem.validate_bonus().size(), 1)
	assert_false(bool(ReelSystem.survivor_option_check("coins")["ok"]))
