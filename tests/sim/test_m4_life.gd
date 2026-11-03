extends GutTest
# M4 §12 (headless): bot krwawy kupuje Upust przez available_actions (zycie > 180 s), bot duszny – Okup;
# determinizm M4 (Lada, Zaplecze, krysztaly w dzienniku – ten sam seed = identyczny JSONL).

const LOG_A := "user://test_m4_a.jsonl"
const LOG_B := "user://test_m4_b.jsonl"
const BLOODY := "res://scripts/sim/bots/bot_bloody.gd"
const SOULFUL := "res://scripts/sim/bots/bot_soulful.gd"


func before_each() -> void:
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


## Zycie jak w runnerze: advance(1 s) + step() + economy_step().
func _play(bot_path: String, life_seed: int) -> Dictionary:
	var bot := (load(bot_path) as GDScript).new(life_seed) as BotBase
	GameAPI.max_ticks = DB.balance.s_to_ticks(900.0)
	GameAPI.start_life({"seed": life_seed})
	var step := DB.balance.s_to_ticks(1.0)
	while Run.is_alive:
		GameAPI.advance(step)
		if Run.is_alive:
			bot.step()
		if Run.is_alive:
			bot.economy_step()
	return GameAPI.last_summary


func test_bloody_bot_buys_discount() -> void:
	var s := _play(BLOODY, 1)
	assert_gt(int((s["counter_uses"] as Dictionary).get("discount", 0)), 0, "Upust kupiony")
	assert_gt(float(s["sand_bought_s"]), 0.0)
	assert_gt(float(s["life_time_s"]), 180.0, "życie dłuższe niż sam piasek startowy")
	# Q-090 b: domyslny profil nie stawia Zlomowiska w M4 (Zlom bez ujscia) i nie kupuje krysztalow ponad wolne sloty.
	assert_lt(float(s["scrapyard_built_at_s"]), 0.0, "Złomowisko niezbudowane (do M5)")
	assert_eq(int(s["crystals_unused"]), 0, "kryształ kupowany tylko pod wolny slot (od razu włożony)")


func test_soulful_bot_buys_ransom() -> void:
	var s := _play(SOULFUL, 1)
	assert_gt(int(s["ransom_level"]), 0, "ransom_level_at_death > 0 u dusznego")


func test_determinism_m4() -> void:
	EventBus.enable_log(LOG_A)
	_play(BLOODY, 3)
	EventBus.disable_log()
	Meta.reset()
	if Run.demon != null:
		Run.demon.clear()
	EventBus.enable_log(LOG_B)
	_play(BLOODY, 3)
	EventBus.disable_log()
	var a := FileAccess.get_file_as_string(LOG_A)
	assert_gt(a.length(), 0)
	assert_eq(a, FileAccess.get_file_as_string(LOG_B), "ten sam seed + bot = identyczny JSONL")
	var lines := EventLog.read(LOG_A)
	assert_gt(EventLog.count(lines, "counter_bought"), 0)
