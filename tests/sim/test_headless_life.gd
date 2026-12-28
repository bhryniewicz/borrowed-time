extends GutTest

const Calm := preload("res://tests/fixtures/calm.gd")
const LegacyBalance := preload("res://tests/fixtures/legacy_balance.gd")

const TMP := preload("res://tests/tmp_paths.gd")

var log_a: String = TMP.path("test_life_a.jsonl")
var log_b: String = TMP.path("test_life_b.jsonl")


func before_each() -> void:
	LegacyBalance.apply()  # bez wzrostu cen Maszyn
	EventBus.disable_log()
	GameAPI.max_ticks = 0
	Meta.reset()


func after_each() -> void:
	EventBus.disable_log()
	GameAPI.max_ticks = 0
	GameAPI.end_life(&"test")
	DB.reload()
	Meta.reset()


## Drugie przejscie musi startowac z tego samego stanu wejscia co pierwsze: Meta od zera i pusta kolejka
## dymkow demona (dymki przechodza do nastepnego zycia z carried: true – Q-034b – wiec sa stanem wejscia).
func _reset_between_lives() -> void:
	Meta.reset()


## Cale zycie tak jak runner: advance(1 s gry) + krok bota, do life_settled.
func _play_life(life_seed: int, bot_seed: int, max_ticks: int = 2000) -> Dictionary:
	var bot := BotRandom.new(bot_seed)
	GameAPI.max_ticks = max_ticks
	GameAPI.start_life({"seed": life_seed})
	var step := DB.balance.s_to_ticks(1.0)
	while Run.is_alive:
		GameAPI.advance(step)
		if Run.is_alive:
			bot.years_step()
			bot.phase_step()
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
	EventBus.enable_log(log_a)
	_play_life(7, 7)
	EventBus.disable_log()
	_reset_between_lives()
	EventBus.enable_log(log_b)
	_play_life(7, 7)
	EventBus.disable_log()
	var a := FileAccess.get_file_as_string(log_a)
	var b := FileAccess.get_file_as_string(log_b)
	assert_gt(a.length(), 0)
	assert_eq(a, b, "ten sam seed + ten sam bot = identyczny JSONL")
	var lines := EventLog.read(log_a)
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
	EventBus.enable_log(log_a)
	EventBus.verbose = true
	GameAPI.start_life({"seed": 2})
	GameAPI.advance(DB.balance.s_to_ticks(3.0))
	GameAPI.end_life(&"test")
	EventBus.verbose = false
	EventBus.disable_log()
	assert_eq(EventLog.count(EventLog.read(log_a), "tick_1s"), 3)


## Bot bezczynny (M2: losowy buduje i zabija, wiec zyje inaczej niz start_sand) – przygotowania trwaja do konca piasku.
func test_idle_bot_dies_at_start_sand() -> void:
	Calm.apply()
	EventBus.enable_log(log_a)
	GameAPI.max_ticks = 0
	var bot := BotBase.new(5)
	GameAPI.start_life({"seed": 5})
	while Run.is_alive:
		GameAPI.advance(DB.balance.s_to_ticks(1.0))
		if Run.is_alive:
			bot.years_step()
			bot.step()
	EventBus.disable_log()
	var summary := GameAPI.last_summary
	assert_eq(summary["reason"], "sand_out")
	var start := Calm.FLOOR_S
	assert_between(float(summary["seconds"]), start - 1.0, start + 1.0)
	var lines := EventLog.read(log_a)
	assert_eq(EventLog.count(lines, "alarm_started"), 1)
	assert_eq(EventLog.count(lines, "sand_out"), 1)
	var flow: Array = lines.filter(func(l: Dictionary) -> bool:
		return l["e"] == "sand_changed" and l["p"]["reason"] == "flow")
	assert_eq(flow.size(), int(start) * 4, "sand_changed co 0,25 s")
	for i in range(1, flow.size()):
		assert_eq(int(flow[i]["t"]) - int(flow[i - 1]["t"]), DB.balance.s_to_ticks(0.25))


func test_random_bot_no_debug_or_screen_actions() -> void:
	EventBus.enable_log(log_a)
	_play_life(5, 5)
	EventBus.disable_log()
	var lines := EventLog.read(log_a)
	assert_gt(EventLog.count(lines, "action"), 0)
	for l in lines:
		if l["e"] == "action":
			assert_false(String(l["p"]["id"]).begins_with("debug_"), "bot losowy bez akcji debug")
			assert_false(String(l["p"]["id"]) in ["open_build", "close_screen"], "bot bez ekranow (pauza)")


## Bot losowy gra fale: stwory spadaja, pulapki bija, oczyszczona fala placi.
func test_random_bot_plays_waves() -> void:
	EventBus.enable_log(log_a)
	var s := _play_life(3, 3, 0)
	EventBus.disable_log()
	var lines := EventLog.read(log_a)
	assert_gt(EventLog.count(lines, "victim_arrived"), 0)
	assert_gt(EventLog.count(lines, "wave_paid"), 0)
	assert_gt(int(s["kills"]), 0)
	assert_gt(int(s["blood_total"]), 0)


func test_determinism_with_machines() -> void:
	EventBus.enable_log(log_a)
	_play_life(9, 5, 6000)
	EventBus.disable_log()
	_reset_between_lives()
	EventBus.enable_log(log_b)
	_play_life(9, 5, 6000)
	EventBus.disable_log()
	var a := FileAccess.get_file_as_string(log_a)
	assert_eq(a, FileAccess.get_file_as_string(log_b))
	var lines := EventLog.read(log_a)
	assert_gt(EventLog.count(lines, "victim_arrived"), 2)
	assert_gt(EventLog.count(lines, "enemy_killed"), 0, "pulapki pracuja")


func test_override_floor_time_changes_length() -> void:
	GameAPI.max_ticks = 0
	GameAPI.start_life({"seed": 1, "overrides": {"phase.floor_time_s.min": 120, "phase.floor_time_s.max": 120,
		"phase.clock.runs_in_prep": true}})
	GameAPI.advance(DB.balance.s_to_ticks(300.0))
	assert_almost_eq(float(GameAPI.last_summary["seconds"]), 120.0, 0.05)
