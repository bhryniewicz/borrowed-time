extends GutTest

const LegacyBalance := preload("res://tests/fixtures/legacy_balance.gd")

const TMP := preload("res://tests/tmp_paths.gd")

var log_a: String = TMP.path("test_life_a.jsonl")
var log_b: String = TMP.path("test_life_b.jsonl")


func before_each() -> void:
	LegacyBalance.apply()  # Z24/Z25/D227 neutralnie – test starej mechaniki
	EventBus.disable_log()
	if Run.demon != null:
		Run.demon.clear()
	GameAPI.max_ticks = 0
	Meta.reset()


func after_each() -> void:
	EventBus.disable_log()
	GameAPI.max_ticks = 0
	GameAPI.end_life(&"test")
	Meta.reset()


## Drugie przejscie musi startowac z tego samego stanu wejscia co pierwsze: Meta od zera i pusta kolejka
## dymkow demona (dymki przechodza do nastepnego zycia z carried: true – Q-034b – wiec sa stanem wejscia).
func _reset_between_lives() -> void:
	Meta.reset()
	if Run.demon != null:
		Run.demon.clear()


## Cale zycie tak jak runner: advance(1 s gry) + krok bota, do life_settled.
func _play_life(life_seed: int, bot_seed: int) -> Dictionary:
	var bot := BotRandom.new(bot_seed)
	GameAPI.max_ticks = 2000
	GameAPI.start_life({"seed": life_seed})
	var step := DB.balance.s_to_ticks(1.0)
	while Run.is_alive:
		GameAPI.advance(step)
		if Run.is_alive:
			bot.years_step()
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


## Bot bezczynny (M2: losowy buduje i zabija, wiec zyje inaczej niz start_sand) – czysta Klepsydra (D238: 600 s).
func test_idle_bot_dies_at_start_sand() -> void:
	DB.balance.override("levels.waves.1.1", 0)  # bez Kajdan od fal (Peknieta Klepsydra przyspiesza piasek)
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
	var start := float(DB.balance.get_value("hourglass.start_sand", 0.0))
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


## Prosty bot krwawy w tescie (boty strategii pisze Analityk): buduje Klatki z Piaskiem, kladzie do Wyroku.
func test_bloody_bot_life() -> void:
	GameAPI.max_ticks = 0
	GameAPI.start_life({"seed": 3})
	Run.schematics.grant(&"sand_cage", &"debug")  # M5: schemat podarowany – test zycia, nie Stolu
	var step := DB.balance.s_to_ticks(1.0)
	while Run.is_alive:
		GameAPI.advance(step)
		if not Run.is_alive:
			break
		for a in GameAPI.available_actions():
			if a["id"] == &"build_machine" and a["params"]["machine"] == "sand_cage" and a["enabled"] \
					and Run.machines.instances.size() < 2:
				GameAPI.decide(a)
				break
		var placed := true
		while placed:
			placed = false
			for a in GameAPI.available_actions():
				if a["id"] == &"place_victim" and a["preview"]["family"] == "verdict" and not a["preview"]["nothing"]:
					placed = bool(GameAPI.decide(a)["ok"])
					break
	var s := GameAPI.last_summary
	assert_eq(s["reason"], "sand_out")
	assert_gt(int(s["kills"]), 0)
	assert_gt(int(s["blood_total"]), 0)
	assert_almost_eq(float(s["life_time_s"]),
		float(DB.balance.get_value("hourglass.start_sand", 0.0)) - 15.0 + float(s["kills"]), 1.0,
		"start_sand − 0:15 budowy + 1 s za zabojstwo (limit 15/min nieosiagniety)")
	assert_eq(s["scales"], "bloody")


func test_determinism_with_machines() -> void:
	# Przebieg seed 9 / bot 5 (22.12.2026: krotsza lista akcji)
	# z piaskiem 3:00 (sprzed D238) – przy 10:00 bot losowy rozbiera Maszyne i nie kladzie.
	DB.balance.override("hourglass.start_sand", 180)
	EventBus.enable_log(log_a)
	_play_life(9, 5)
	EventBus.disable_log()
	_reset_between_lives()
	EventBus.enable_log(log_b)
	_play_life(9, 5)
	EventBus.disable_log()
	var a := FileAccess.get_file_as_string(log_a)
	assert_eq(a, FileAccess.get_file_as_string(log_b))
	var lines := EventLog.read(log_a)
	assert_gt(EventLog.count(lines, "victim_arrived"), 2)
	assert_gt(EventLog.count(lines, "machine_cycle_finished"), 0, "bot losowy uruchamia Maszyny")
	DB.reload()
	LegacyBalance.apply()


func test_override_start_sand_changes_length() -> void:
	DB.balance.override("levels.waves.1.1", 0)  # poziom bez konca: bez Kajdan od fal i bez wygranej
	GameAPI.max_ticks = 0
	GameAPI.start_life({"seed": 1, "overrides": {"hourglass.start_sand": 120}})
	GameAPI.advance(DB.balance.s_to_ticks(300.0))
	assert_almost_eq(float(GameAPI.last_summary["seconds"]), 120.0, 0.05)
	DB.reload()
