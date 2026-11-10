extends GutTest
# M7 headless (§12): bot krwawy wiesza Trofea (trophy_step – polityka DEFAULT_TROPHIES), determinizm dziennika
# z Trofeami, rzadkimi, Naznaczonymi, Latami, Tlumem i Sitem.

const TMP := preload("res://tests/tmp_paths.gd")

var log_a: String = TMP.path("test_m7_a.jsonl")
var log_b: String = TMP.path("test_m7_b.jsonl")


func before_each() -> void:
	EventBus.disable_log()
	GameAPI.max_ticks = 0
	GameAPI.sim_mode = true
	Meta.reset()


func after_each() -> void:
	GameAPI.end_life(&"test")
	EventBus.disable_log()
	DB.reset_overrides()
	Meta.reset()


## Bot w miniaturze: kladzie pierwsza legalna pare (gracz), potem trophy_step polityki "bloody".
func _life(seed: int, max_s: float) -> Dictionary:
	DB.balance.override("hourglass.start_sand", 600)
	GameAPI.max_ticks = DB.balance.s_to_ticks(max_s)
	GameAPI.start_life({"seed": seed})
	Run.blood = 300
	Run.souls = 300
	Run.machines.build(&"key_chest", true)
	Run.machines.build(&"iron_maiden", true)
	var bot := BotBase.new(seed)
	bot.bot_name = &"bloody"
	var step := DB.balance.s_to_ticks(1.0)
	while Run.is_alive:
		GameAPI.advance(step)
		if not Run.is_alive:
			break
		bot.years_step()
		for i in 3:
			var places := bot.legal_of(&"place_victim")
			if places.is_empty():
				break
			bot.decide(places[0])
		bot.trophy_step()
	return GameAPI.last_summary


func test_bloody_bot_hangs_trophies() -> void:
	var s := _life(7, 300.0)
	assert_gt(int(s["trophies_total"]), 2)
	assert_gt(int(s["trophies_hung"]), 0, "krwawy wiesza")
	assert_true(s.has("years_collected"))
	assert_true(s.has("rare_victims"))
	assert_true(s.has("crowd_level"))


func _logged(path: String) -> String:
	EventBus.enable_log(path)
	_life(9, 240.0)
	EventBus.disable_log()
	return FileAccess.get_file_as_string(path)


func test_determinism_m7() -> void:
	var a := _logged(log_a)
	Meta.reset()
	DB.reset_overrides()
	var b := _logged(log_b)
	assert_gt(a.length(), 1000)
	assert_eq(a, b, "ten sam seed → identyczny JSONL (Trofea, Naznaczeni, Lata)")
	assert_true(a.contains("trophy_added"))
