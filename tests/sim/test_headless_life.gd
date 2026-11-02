extends GutTest

const LOG_A := "user://test_life_a.jsonl"
const LOG_B := "user://test_life_b.jsonl"


func before_each() -> void:
	EventBus.disable_log()
	GameAPI.max_ticks = 0
	Meta.reset()


func after_each() -> void:
	EventBus.disable_log()
	GameAPI.max_ticks = 0
	GameAPI.end_life(&"test")
	Meta.reset()


## Cale zycie tak jak runner: advance(1 s gry) + krok bota, do life_settled.
func _play_life(life_seed: int, bot_seed: int) -> Dictionary:
	var bot := BotRandom.new(bot_seed)
	GameAPI.max_ticks = 2000
	GameAPI.start_life({"seed": life_seed})
	var step := DB.balance.s_to_ticks(1.0)
	while Run.is_alive:
		GameAPI.advance(step)
		if Run.is_alive:
			bot.step()
	return GameAPI.last_summary


func test_life_runs_without_scenes() -> void:
	var before := ScreenRouter.instances_created
	var children := get_tree().root.get_child_count()
	var summary := _play_life(1, 1)
	assert_false(Run.is_alive)
	assert_true(summary.has("ticks"))
	assert_eq(ScreenRouter.instances_created, before, "zadna scena ekranu nie zostala zinstancjonowana")
	assert_eq(ScreenRouter.instances_created, 0)
	assert_eq(get_tree().root.get_child_count(), children)


func test_determinism_same_seed() -> void:
	EventBus.enable_log(LOG_A)
	_play_life(7, 7)
	EventBus.disable_log()
	Meta.reset()
	EventBus.enable_log(LOG_B)
	_play_life(7, 7)
	EventBus.disable_log()
	var a := FileAccess.get_file_as_string(LOG_A)
	var b := FileAccess.get_file_as_string(LOG_B)
	assert_gt(a.length(), 0)
	assert_eq(a, b, "ten sam seed + ten sam bot = identyczny JSONL")
	var lines := EventLog.read(LOG_A)
	assert_eq(EventLog.count(lines, "life_started"), 1)
	assert_eq(EventLog.count(lines, "life_ended"), 1)
	assert_eq(EventLog.count(lines, "life_settled"), 1)


func test_fixed_step_independent_of_delta() -> void:
	GameAPI.start_life({"seed": 1})
	GameAPI.advance(100)
	var a := GameAPI.snapshot()
	GameAPI.end_life(&"test")
	Meta.reset()
	GameAPI.start_life({"seed": 1})
	for i in 10:
		GameAPI.advance(10)
	var b := GameAPI.snapshot()
	assert_eq(JSON.stringify(a), JSON.stringify(b))
	assert_eq(int(a["run"]["tick"]), 100)


func test_max_ticks_guard() -> void:
	GameAPI.max_ticks = 50
	GameAPI.start_life({"seed": 3})
	GameAPI.advance(200)
	assert_false(Run.is_alive)
	assert_eq(Run.tick_count, 50)
	assert_eq(GameAPI.last_summary["reason"], "max_ticks")


func test_tick_1s_only_verbose() -> void:
	EventBus.enable_log(LOG_A)
	EventBus.verbose = true
	GameAPI.start_life({"seed": 2})
	GameAPI.advance(DB.balance.s_to_ticks(3.0))
	GameAPI.end_life(&"test")
	EventBus.verbose = false
	EventBus.disable_log()
	assert_eq(EventLog.count(EventLog.read(LOG_A), "tick_1s"), 3)


func test_random_bot_dies_at_start_sand() -> void:
	EventBus.enable_log(LOG_A)
	GameAPI.max_ticks = 0
	var bot := BotRandom.new(5)
	GameAPI.start_life({"seed": 5})
	while Run.is_alive:
		GameAPI.advance(DB.balance.s_to_ticks(1.0))
		if Run.is_alive:
			bot.step()
	EventBus.disable_log()
	var summary := GameAPI.last_summary
	assert_eq(summary["reason"], "sand_out")
	assert_between(float(summary["seconds"]), 179.0, 181.0)
	var lines := EventLog.read(LOG_A)
	assert_eq(EventLog.count(lines, "alarm_started"), 1)
	assert_eq(EventLog.count(lines, "sand_out"), 1)
	var flow: Array = lines.filter(func(l: Dictionary) -> bool:
		return l["e"] == "sand_changed" and l["p"]["reason"] == "flow")
	assert_eq(flow.size(), 180 * 4, "sand_changed co 0,25 s")
	for i in range(1, flow.size()):
		assert_eq(int(flow[i]["t"]) - int(flow[i - 1]["t"]), DB.balance.s_to_ticks(0.25))
	for l in lines:
		if l["e"] == "action":
			assert_false(String(l["p"]["id"]).begins_with("debug_"), "bot losowy bez akcji debug")


func test_override_start_sand_changes_length() -> void:
	GameAPI.max_ticks = 0
	GameAPI.start_life({"seed": 1, "overrides": {"hourglass.start_sand": 120}})
	GameAPI.advance(DB.balance.s_to_ticks(300.0))
	assert_almost_eq(float(GameAPI.last_summary["seconds"]), 120.0, 0.05)
	DB.reload()
