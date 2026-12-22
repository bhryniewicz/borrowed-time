extends GutTest
# Q-176: argumenty tekstow Kregu i Sceny jako int (brak ".0" w tekscie), rule_args = data/circles.json.

const Recorder := preload("res://tests/fixtures/event_recorder.gd")
const Fx := preload("res://tests/fixtures/shackle_fixtures.gd")
const KEYS := ["circle", "threshold", "stage_pcts", "stage_pcts_list", "stage_shift_pp", "scene_pct", "shackle_choices",
	"marked_cut_pct", "years_price_pct", "final_shackles"]
const FMT := ("{threshold}|{stage_shift_pp}|{scene_pct}|{shackle_choices}|{marked_cut_pct}|{years_price_pct}"
	+ "|{final_shackles}")

var rec: Recorder = null


func before_each() -> void:
	DB.balance.override("years.enabled", true)  # 21.12.2026: Lata wylaczone w danych – test starej mechaniki
	EventBus.disable_log()
	GameAPI.max_ticks = 0
	Meta.reset()
	Fx.install()


func after_each() -> void:
	if rec != null:
		rec.stop()
		rec = null
	GameAPI.end_life(&"test")
	DB.reset_overrides()
	Meta.reset()


func _life(circle: int) -> YearsSystem:
	GameAPI.start_life({"seed": 91, "circle": circle})
	Run.tutorial.skip_all()
	Run.demon.clear()
	Hourglass.add_sand(DB.balance.s_to_ticks(3000.0), &"debug")
	return Run.years_sys


func _close(ys: YearsSystem) -> void:
	for i in 20:
		if ys.overlay() != YearsSystem.OVERLAY_PICK:
			return
		if bool(ys.offer["seal_required"]):
			GameAPI.decide({"id": "seal_pick", "params": {"shackle": ys.offer["cards"][0]}})
		else:
			GameAPI.decide({"id": "pick_shackle", "params": {"shackle": ys.offer["cards"][0]}})


func _assert_ints(d: Dictionary, what: String) -> void:
	for k: Variant in d:
		var v: Variant = d[k]
		if v is String:
			continue  # stage_pcts – tekst (E7), sprawdzany w test_stage_pcts_text
		if v is Array:
			for x: Variant in v:
				assert_typeof(x, TYPE_INT, "%s.%s[] int" % [what, k])
		else:
			assert_typeof(v, TYPE_INT, "%s.%s int" % [what, k])


func test_rule_args_match_data() -> void:
	for n in range(1, DB.circle_count() + 1):
		var c := DB.circle(n)
		var a := DB.circle_rule_args(n)
		for k: String in KEYS:
			assert_true(a.has(k), "Krag %d: %s" % [n, k])
		assert_eq(a["threshold"], int(c["threshold"]))
		assert_eq(a["scene_pct"], roundi(float(c["scene_pct"]) * 100.0))
		assert_eq(a["shackle_choices"], int(c["shackle_choices"]))
		assert_eq(a["final_shackles"], int(c["final_shackles"]))
		assert_eq(a["marked_cut_pct"], roundi((1.0 - float(c["marked_mult"])) * 100.0))
		assert_eq(a["years_price_pct"], roundi((float(c["years_price_mult"]) - 1.0) * 100.0))
		assert_eq(a["stage_shift_pp"],
			roundi((float(DB.circle(1)["stage_pcts"][0]) - float(c["stage_pcts"][0])) * 100.0))
		_assert_ints(a, "circle %d" % n)
		assert_false(FMT.format(a).contains(".0"), "Krag %d bez .0: %s" % [n, FMT.format(a)])


func test_known_values() -> void:
	assert_eq(DB.circle_rule_args(1)["stage_shift_pp"], 0)
	assert_eq(DB.circle_rule_args(2)["stage_shift_pp"], 5, "20% -> 15% = 5 pp wczesniej (6 etapow – feedback 14.11)")
	assert_eq(DB.circle_rule_args(4)["scene_pct"], 15)
	assert_eq(DB.circle_rule_args(5)["shackle_choices"], 2)
	assert_eq(DB.circle_rule_args(6)["marked_cut_pct"], 25)
	assert_eq(DB.circle_rule_args(6)["years_price_pct"], 25)
	assert_eq(DB.circle_rule_args(7)["final_shackles"], 2)
	assert_eq(DB.circle_rule_args(2)["stage_pcts_list"], [15, 35, 50, 65, 75, 85])


## E7: zasada Kregu II pokazywala tablice „at [20, 45, 70, 85]%” – stage_pcts to gotowy tekst.
func test_stage_pcts_text() -> void:
	assert_eq(DB.circle_rule_args(1)["stage_pcts"], "20 / 40 / 55 / 70 / 80 / 90")
	assert_eq(DB.circle_rule_args(2)["stage_pcts"], "15 / 35 / 50 / 65 / 75 / 85")
	assert_typeof(DB.circle_rule_args(2)["stage_pcts"], TYPE_STRING)
	for n in range(1, DB.circle_count() + 1):
		var text: String = tr(str(DB.circle(n).get("rule_key", ""))).format(DB.circle_rule_args(n))
		assert_false(text.contains("["), "Krag %d bez tablicy: %s" % [n, text])
		assert_false(text.contains("{"), "Krag %d bez pustych {x}: %s" % [n, text])
	var loc := TranslationServer.get_locale()
	DB.balance.override("circles.2.stage_pcts", [0.2, 0.455, 0.7, 0.85])
	TranslationServer.set_locale("en")
	assert_eq(DB.circle_rule_args(2)["stage_pcts"], "20 / 45.5 / 70 / 85", "nadpisanie, niecalkowite z 0,01")
	TranslationServer.set_locale("pl")
	assert_eq(DB.circle_rule_args(2)["stage_pcts"], "20 / 45,5 / 70 / 85", "przecinek w PL (TextFmt)")
	TranslationServer.set_locale(loc)


func test_override_follows() -> void:
	DB.balance.override("circles.1.scene_pct", 0.125)
	assert_almost_eq(float(DB.circle_rule_args(1)["scene_pct"]), 12.5, 0.0001, "nie calkowite zostaje float")
	DB.balance.override("circles.1.threshold", 140)
	assert_eq(DB.circle_rule_args(1)["threshold"], 140)


func test_years_state_and_snapshot() -> void:
	_life(2)
	var ys_json: Dictionary = GameAPI.snapshot()["run"]["years_state"]
	assert_eq(ys_json["rule_key"], "CIRCLE_2_RULE")
	assert_eq(ys_json["rule_args"], DB.circle_rule_args(2))
	var rules: Array = GameAPI.snapshot()["circle_rules"]
	assert_eq(rules.size(), DB.circle_count())
	assert_eq(rules[6]["rule_args"], DB.circle_rule_args(7))
	assert_eq(rules[6]["rule_key"], "CIRCLE_7_RULE")


func test_scene_line_args_int() -> void:
	var ys := _life(1)
	ys.add_years(100.0, &"test")
	_close(ys)
	assert_eq(ys.overlay(), YearsSystem.OVERLAY_SCENE)
	var la: Dictionary = ys.to_json()["scene"]["line_args"]
	assert_typeof(la["threshold"], TYPE_INT)
	assert_eq(la["threshold"], 100)
	assert_eq(la["pct"], 10)
	assert_eq(la["cut"], 10)
	_assert_ints(la, "line_args")
	assert_false("{threshold} {pct}% {cut}".format(la).contains(".0"))


func test_game_won_rule_args() -> void:
	rec = Recorder.new(["game_won"])
	var ys := _life(1)
	ys.add_years(100.0, &"test")
	for i in 30:
		if ys.overlay() == YearsSystem.OVERLAY_SCENE:
			GameAPI.decide({"id": "continue_scene"})
		elif ys.overlay() == YearsSystem.OVERLAY_PICK:
			_close(ys)
		else:
			break
	ys.add_years(20.0, &"test")
	assert_true(ys.won)
	var ra: Dictionary = rec.of("game_won")[0]["rule_args"]
	assert_eq(ra, DB.circle_rule_args(2), "zasada nastepnego Kregu")
	assert_typeof(ra["threshold"], TYPE_INT)
	assert_eq(ra["threshold"], 125)
	assert_false("{threshold}".format(ra).contains(".0"))
