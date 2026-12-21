extends GutTest
# M5 headless (§12): bot krwawy na koncie srednim dochodzi do tier II, bot buduje tier III majac schemat i srodki
# (make_room), oferta deterministyczna, ten sam seed = ten sam dziennik.

const TMP := preload("res://tests/tmp_paths.gd")

var log_a: String = TMP.path("test_m5_a.jsonl")
var log_b: String = TMP.path("test_m5_b.jsonl")
const BLOODY := preload("res://scripts/sim/bots/bot_bloody.gd")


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


func _play(bot: BotBase, seed: int, max_s: float) -> void:
	if Run.demon != null:
		Run.demon.clear()  # dymki demona z poprzedniego testu nie przechodza do przebiegu A/B
	GameAPI.max_ticks = DB.balance.s_to_ticks(max_s)
	GameAPI.start_life({"seed": seed})
	var step := DB.balance.s_to_ticks(1.0)
	while Run.is_alive:
		GameAPI.advance(step)
		if not Run.is_alive:
			break
		bot.years_step()
		bot.step()
		bot.economy_step()
		bot.schematic_step()


## Konto srednie: perki piasku + start 10:00 (ROBOCZE zamiast profilu Analityka).
func _medium_account() -> void:
	Meta.perks_owned = [&"sand_reserve", &"deep_reserve", &"scrap_stash"]
	DB.balance.override("hourglass.start_sand", 600)


func test_bloody_bot_reaches_tier2() -> void:
	_medium_account()
	var bot: BotBase = BLOODY.new(5)
	_play(bot, 5, 600.0)
	var s := GameAPI.last_summary
	assert_gt(float(s["tier2_first_at_s"]), 0.0, "tier II w <= 10 min: %s" % s["schematics_bought_at_s"])
	assert_lte(float(s["tier2_first_at_s"]), 600.0)


func test_bot_builds_tier3_with_resources() -> void:
	var bot: BotBase = BLOODY.new(6)
	GameAPI.start_life({"seed": 6})
	Run.blood = 2000
	Run.souls = 500
	Run.scrap = 40
	Run.add_crystal(&"quartz", 4, &"test")
	Hourglass.add_sand(DB.balance.s_to_ticks(900.0), &"test")
	# 21.12.2026: schematow sie nie kupuje – zdobyte z bonusu automatu (zrodlo reels), bot je buduje.
	for id in [&"sand_cage", &"acid_vat", &"great_wheel"]:
		Run.schematics.grant(id, ReelSystem.SOURCE_WIN)
	for i in 30:
		GameAPI.advance(DB.balance.s_to_ticks(1.0))
		bot.schematic_step()
	assert_true(Run.schematics.is_bought(&"great_wheel"), str(Run.schematics.bought))
	var defs: Array = Run.machines.instances.map(func(m: MachineSystem.MachineInst) -> String: return String(m.def_id))
	assert_true(defs.has("great_wheel"), "tier III na posadzce: %s" % [defs])


func test_offer_deterministic_jsonl() -> void:
	_medium_account()
	EventBus.enable_log(log_a)
	_play(BLOODY.new(7), 7, 330.0)
	EventBus.disable_log()
	Meta.reset()
	_medium_account()
	EventBus.enable_log(log_b)
	_play(BLOODY.new(7), 7, 330.0)
	EventBus.disable_log()
	var a := FileAccess.get_file_as_string(log_a)
	var b := FileAccess.get_file_as_string(log_b)
	TMP.remove([log_a, log_b])
	assert_eq(a, b)
	assert_true(a.contains("schematic_offer_shown"), "oferta o 5:00")
