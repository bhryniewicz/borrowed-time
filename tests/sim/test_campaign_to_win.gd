extends GutTest
# M9 §12 (headless): konto pozne + bot krwawy, przyspieszone lata z czasu (--override years.time_rates) – zycie
# (Lata – stara mechanika, years.enabled true) dochodzi do Sceny Demona i drugiego Progu (wygrana) w jednym zyciu;
# Krag II odblokowany i automatycznie w nastepnym;
# determinizm (ten sam seed -> identyczny JSONL). Kajdany z fixture (format data/shackles/).

const TMP := preload("res://tests/tmp_paths.gd")

const Fx := preload("res://tests/fixtures/shackle_fixtures.gd")
const BotBloody := preload("res://scripts/sim/bots/bot_bloody.gd")
const LATE := "res://sim/profile_meta/konto-pozne.json"
## Przyspieszenie testu: 60 lat / min od startu (kamien §12: --override years.time_rates).
const FAST_RATES := [[0, 60.0]]


func before_each() -> void:
	DB.balance.override("years.enabled", true)  # 21.12.2026: Lata wylaczone w danych – test starej mechaniki
	EventBus.disable_log()
	GameAPI.max_ticks = 0
	Meta.reset()
	Fx.install()
	DB.balance.override("years.time_rates", FAST_RATES)


func after_each() -> void:
	EventBus.disable_log()
	if Run.is_alive:
		GameAPI.end_life(&"test")
	GameAPI.max_ticks = 0
	DB.reset_overrides()
	Meta.reset()


func _life(seed: int, path: String = "", max_s: float = 600.0) -> Dictionary:
	if path != "":
		EventBus.enable_log(path)
	preload("res://tests/fixtures/flow.gd").skip_unlocks()
	GameAPI.decide({"id": "begin_life", "params": {"seed": seed}})
	var bot: BotBase = BotBloody.new(seed)
	GameAPI.max_ticks = DB.balance.s_to_ticks(max_s)
	while Run.is_alive:
		GameAPI.advance(DB.balance.s_to_ticks(1.0))
		for f: StringName in [&"years_step", &"step", &"envelope_step", &"economy_step", &"schematic_step",
				&"helper_step", &"trophy_step"]:
			if Run.is_alive:
				bot.call(f)
	EventBus.disable_log()
	return GameAPI.last_summary


func _late() -> void:
	# Bez dymkow przeniesionych z poprzedniego testu (carry przy sand_out) – determinizm.
	GameAPI.start_life({"seed": 1})
	GameAPI.end_life(&"test")
	Meta.reset()
	assert_true(Meta.load_from_file(LATE), "konto pozne")
	DB.balance.override("years.time_rates", FAST_RATES)


func test_late_account_reaches_scene_and_wins() -> void:
	_late()
	var s := _life(5)
	assert_true(bool(s.get("scene_reached", false)), "Scena Demona")
	assert_true(bool(s.get("won", false)), "drugi Prog – wygrana (reason %s, years %s)" % [s["reason"], s["years"]])
	assert_eq(s["reason"], "game_won")
	assert_eq((s["final_shackles"] as Array).size(), 1, "Ostatnie Kajdany")
	assert_gt(int(s["stage_reached"]), 3)
	assert_eq(Meta.circle_unlocked, 2)
	assert_gt(int(s["scars_years"]), 0, "Blizny za lata")
	var s2 := _life(6, "", 5.0)
	assert_eq(int(s2["circle"]), 2, "nastepne zycie na Kregu II")
	assert_eq(float(s2["threshold"]), 125.0)


func test_determinism_m9() -> void:
	_late()
	_life(9, TMP.path("m9_a.jsonl"), 120.0)
	_late()
	_life(9, TMP.path("m9_b.jsonl"), 120.0)
	var a := FileAccess.get_file_as_string(TMP.path("m9_a.jsonl"))
	var b := FileAccess.get_file_as_string(TMP.path("m9_b.jsonl"))
	var ia := a.find("\"e\":\"life_started\"")
	var ib := b.find("\"e\":\"life_started\"")
	a = a.substr(a.rfind("\n", ia) + 1)
	b = b.substr(b.rfind("\n", ib) + 1)
	assert_true(a.contains("shackle_picked"), "Kajdany w dzienniku")
	assert_eq(a.hash(), b.hash(), "ten sam seed → ten sam JSONL")
