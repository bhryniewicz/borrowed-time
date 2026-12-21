extends GutTest
# M5 headless (§12): bot krwawy – tier II tylko z bonusu automatu, bot buduje tier III majac schemat i srodki
# (make_room), ten sam seed = ten sam dziennik (oferty schematu nie ma od 21.12.2026).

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


## 21.12.2026: tier II+ tylko z bonusu automatu (zrodlo reels) – bot nie ma innej drogi (Stol, oferta usuniete).
func test_bloody_bot_tier2_only_from_reels() -> void:
	_medium_account()
	var got: Array = []
	var cb := func(p: Dictionary) -> void: got.append(p)
	EventBus.schematic_bought.connect(cb)
	_play(BLOODY.new(5), 5, 600.0)
	EventBus.schematic_bought.disconnect(cb)
	var t1 := 0
	for p: Dictionary in got:
		if int(p["tier"]) == 1:
			t1 += 1
			assert_eq(p["source"], "start")
		else:
			assert_eq(p["source"], ReelSystem.SOURCE_WIN, "tier %d tylko z bonusu" % int(p["tier"]))
	assert_gt(t1, 1, "wszystkie tier I na start")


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


func test_same_seed_same_jsonl() -> void:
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
	assert_false(a.contains("schematic_offer_shown"), "oferty schematu nie ma (21.12.2026)")
