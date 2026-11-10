extends GutTest
# M11 §12 (headless): 5 postaci × bot krwawy × seed 1 – kazde zycie konczy sie (--allow-locked), argument
# --allow-locked w runnerze, ten sam seed + postac = identyczny dziennik.

const TMP := preload("res://tests/tmp_paths.gd")

const BotBloody := preload("res://scripts/sim/bots/bot_bloody.gd")
const SESSION := "res://scripts/sim/sim_session.gd"
var log_a: String = TMP.path("test_m11_a.jsonl")
var log_b: String = TMP.path("test_m11_b.jsonl")
const MAX_S := 420.0


func before_each() -> void:
	EventBus.disable_log()
	if Run.is_alive:
		GameAPI.end_life(&"test")
	if Run.demon != null:
		Run.demon.clear()
	GameAPI.max_ticks = 0
	GameAPI.allow_locked = true
	Meta.reset()


func after_each() -> void:
	EventBus.disable_log()
	if Run.is_alive:
		GameAPI.end_life(&"test")
	GameAPI.max_ticks = 0
	GameAPI.allow_locked = false
	Meta.reset()


func _life(character: String, seed: int) -> Dictionary:
	var bot: BotBase = BotBloody.new(seed)
	bot.between_step()
	var r := GameAPI.decide({"id": "begin_life", "params": {"seed": seed, "character": character}})
	assert_true(r["ok"], "begin_life %s" % character)
	GameAPI.max_ticks = DB.balance.s_to_ticks(MAX_S)
	while Run.is_alive:
		GameAPI.advance(DB.balance.s_to_ticks(1.0))
		for f: StringName in [&"years_step", &"step", &"envelope_step", &"economy_step", &"schematic_step",
				&"helper_step", &"trophy_step", &"upgrade_step"]:
			if Run.is_alive:
				bot.call(f)
	return GameAPI.last_summary


func test_five_characters_bloody_seed1() -> void:
	for c in ["condemned", "butcher", "penitent", "gambler", "clockmaker"]:
		Meta.reset()
		if Run.demon != null:
			Run.demon.clear()
		var s := _life(c, 1)
		assert_eq(s["character"], c)
		assert_true(["sand_out", "max_ticks"].has(str(s["reason"])), "%s: zycie sie konczy (%s)" % [c, s["reason"]])
		assert_gt(float(s["time_s"]), 60.0, c)


func test_allow_locked_arg() -> void:
	var session: RefCounted = (load(SESSION) as GDScript).new()
	var err: String = session.call(&"_parse_args", PackedStringArray(["--sim", "--allow-locked", "--character=gambler"]))
	assert_eq(err, "")
	var opts: Dictionary = session.get(&"_opts")
	assert_true(bool(opts["allow_locked"]))
	assert_eq(opts["character"], "gambler")


func test_determinism_m11() -> void:
	EventBus.enable_log(log_a)
	var a := _life("clockmaker", 7)
	EventBus.disable_log()
	Meta.reset()
	if Run.demon != null:
		Run.demon.clear()
	EventBus.enable_log(log_b)
	var b := _life("clockmaker", 7)
	EventBus.disable_log()
	assert_eq(JSON.stringify(a), JSON.stringify(b))
	var la := FileAccess.get_file_as_string(log_a).split("\n", true, 2)
	var lb := FileAccess.get_file_as_string(log_b).split("\n", true, 2)
	assert_eq(la[2], lb[2], "Zegarmistrz: ten sam seed = identyczny JSONL")
	assert_true(la[2].contains("\"origin\":\"character\""), "Kat postaci w dzienniku (helper_added)")
