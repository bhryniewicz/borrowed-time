extends GutTest

const ACTION_KEYS := ["id", "kind", "params", "cost", "enabled", "why_disabled", "label_key"]

var _actions: Array = []


func before_each() -> void:
	EventBus.disable_log()
	GameAPI.max_ticks = 0
	Meta.reset()
	GameAPI.start_life({"seed": 7})
	_actions.clear()


func after_each() -> void:
	if EventBus.action.is_connected(_on_action):
		EventBus.action.disconnect(_on_action)
	GameAPI.end_life(&"test")


func _on_action(payload: Dictionary) -> void:
	_actions.append(payload)


func test_decide_rejects_unlisted() -> void:
	var r := GameAPI.decide({"id": "fly_to_the_moon", "params": {}})
	assert_false(r["ok"])
	assert_eq(r["reason"], "not_available")
	assert_true(Run.is_alive)


func test_decide_rejects_disabled() -> void:
	GameAPI.end_life(&"test")
	var noop: Dictionary = GameAPI.available_actions()[0]
	assert_false(noop["enabled"])
	assert_eq(noop["why_disabled"], &"no_life")
	var r := GameAPI.decide({"id": "noop"})
	assert_false(r["ok"])
	assert_eq(r["reason"], "not_available")


func test_available_actions_schema() -> void:
	var actions := GameAPI.available_actions()
	assert_gt(actions.size(), 0)
	for a in actions:
		for key in ACTION_KEYS:
			assert_true(a.has(key), "akcja %s ma pole %s" % [a.get("id"), key])
		assert_true(a["params"] is Dictionary)
		assert_true(a["cost"] is Dictionary)
		assert_true(a["enabled"] is bool)


func test_every_enabled_action_succeeds() -> void:
	for a in GameAPI.available_actions():
		if not a["enabled"]:
			continue
		# Swiezy stan jak w before_each (Meta.reset: kwestia samouczka INTRO raz na gre – po 21.12.2026 demon nie
		# mowi nic innego na starcie, wiec bez resetu dismiss_speech nie mialby dymka).
		GameAPI.end_life(&"test")
		Meta.reset()
		GameAPI.start_life({"seed": 7})
		var r := GameAPI.decide({"id": a["id"], "params": a["params"]})
		assert_true(r["ok"], "akcja %s z enabled=true wykonuje sie" % a["id"])


func test_action_logged() -> void:
	EventBus.action.connect(_on_action)
	GameAPI.decide({"id": "noop"})
	assert_eq(_actions.size(), 1)
	assert_eq(_actions[0]["id"], "noop")
	assert_eq(_actions[0]["ok"], true)


func test_end_life_action_settles() -> void:
	var r := GameAPI.decide({"id": "debug_end_life"})
	assert_true(r["ok"])
	assert_false(Run.is_alive)
	assert_eq(r["result"]["reason"], "end_life_action")
	assert_eq(Meta.lives_played, 1)
	assert_eq(GameAPI.last_summary["life"], 1)


func test_snapshot_shape() -> void:
	var s := GameAPI.snapshot()
	assert_true(s.has("run") and s.has("meta") and s.has("actions"))
	assert_eq(s["run"]["seed"], 7)
	assert_eq(JSON.parse_string(JSON.stringify(s))["run"]["tick"], 0.0, "snapshot to czysty JSON")


func test_start_life_overrides_apply_in_memory() -> void:
	GameAPI.start_life({"seed": 1, "overrides": {"time.tick_seconds": 0.1}})
	assert_almost_eq(DB.balance.tick_seconds, 0.1, 0.000001)
	DB.reload()


func _find(id: StringName) -> Dictionary:
	for a in GameAPI.available_actions():
		if a["id"] == id:
			return a
	return {}


func test_debug_sand_actions() -> void:
	var a := _find(&"debug_add_sand")
	assert_eq(a["kind"], &"debug")
	var s := Hourglass.sand_ticks
	assert_true(GameAPI.decide({"id": "debug_add_sand", "params": a["params"]})["ok"])
	assert_eq(Hourglass.sand_ticks, s + DB.balance.s_to_ticks(60.0))
	for i in ceili(Hourglass.sand_s() / 60.0):
		GameAPI.decide({"id": "debug_remove_sand", "params": a["params"]})
	assert_eq(Hourglass.sand_ticks, 0, "F2 ponizej 0 daje 0")
	GameAPI.advance(1)
	assert_false(Run.is_alive)
	assert_eq(GameAPI.last_summary["reason"], "sand_out")


func test_debug_add_sand_rejects_other_amount() -> void:
	var r := GameAPI.decide({"id": "debug_add_sand", "params": {"s": 9999}})
	assert_false(r["ok"])
	assert_eq(r["reason"], "not_available")


func test_debug_pause_toggles() -> void:
	var r := GameAPI.decide({"id": "debug_pause"})
	assert_true(r["result"]["paused"])
	assert_true(Hourglass.is_paused())
	GameAPI.decide({"id": "debug_pause"})
	assert_false(Hourglass.is_paused())


func test_debug_actions_hidden_without_debug_build_or_sim() -> void:
	# Build testowy jest debug – akcje wlaczone; kind = debug, wiec bot ich nie widzi (Q-019b).
	var bot := BotBase.new(1)
	for a in bot.legal():
		assert_ne(a["kind"], &"debug", "BotBase.legal() pomija %s" % a["id"])
	bot.allow_debug = true
	var ids: Array = bot.legal().map(func(a: Dictionary) -> StringName: return a["id"])
	assert_true(ids.has(&"debug_end_life"), "--allow-debug odslania akcje debug")


func test_life_settled_has_life_time() -> void:
	GameAPI.advance(40)
	GameAPI.decide({"id": "debug_end_life"})
	assert_almost_eq(float(GameAPI.last_summary["life_time_s"]), 2.0, 0.0001)
