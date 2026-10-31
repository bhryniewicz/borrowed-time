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
	var r := GameAPI.decide({"id": "end_life"})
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
