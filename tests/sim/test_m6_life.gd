extends GutTest
# M6 headless (§12): bot z pomocnikami gra „sam” (automation_share > 50% po 2 pomocnikach), determinizm dziennika
# z Ocalonymi, Alembikiem i pomocnikami.

const TMP := preload("res://tests/tmp_paths.gd")

var log_a: String = TMP.path("test_m6_a.jsonl")
var log_b: String = TMP.path("test_m6_b.jsonl")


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


## Bot „automation” w miniaturze: tylko helper_step (pomocnicy kladą), gracz nic nie kladzie.
func _hands_free(seed: int, max_s: float) -> Dictionary:
	DB.balance.override("hourglass.start_sand", 600)
	GameAPI.max_ticks = DB.balance.s_to_ticks(max_s)
	GameAPI.start_life({"seed": seed})
	Run.blood = 1000
	Run.souls = 1000
	var cage := Run.machines.build(&"sand_cage", true)
	for cls: StringName in [&"executioner", &"confessor"]:
		Run.helpers.add(cls, HelperSystem.ORIGIN_HIRE)
	Run.helpers.assign(Run.helpers.list[0], cage.id, false)
	Run.helpers.assign(Run.helpers.list[1], Run.machines.instances[0].id, false)
	var bot := BotBase.new(seed)
	var step := DB.balance.s_to_ticks(1.0)
	while Run.is_alive:
		GameAPI.advance(step)
		if Run.is_alive:
			bot.years_step()
			bot.helper_step()
	return GameAPI.last_summary


func test_automation_bot_runs_hands_free() -> void:
	var s := _hands_free(3, 240.0)
	assert_gt(int(s["helpers_placed"]), 10)
	assert_gt(float(s["automation_share"]), 0.5, "po 2 pomocnikach gra kladzie sama")


func _logged(path: String) -> String:
	EventBus.enable_log(path)
	_hands_free(5, 200.0)
	EventBus.disable_log()
	return FileAccess.get_file_as_string(path)


func test_determinism_m6() -> void:
	var a := _logged(log_a)
	Meta.reset()
	DB.reset_overrides()
	var b := _logged(log_b)
	assert_gt(a.length(), 1000)
	assert_eq(a, b, "ten sam seed → identyczny JSONL (pomocnicy, Ocaleni)")
	assert_true(a.contains("helper_fetching"))
