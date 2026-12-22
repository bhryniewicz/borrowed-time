extends GutTest
# Q-176: argumenty tekstow Kregu jako int (brak ".0" w tekscie), rule_args = data/circles.json.

const Fx := preload("res://tests/fixtures/shackle_fixtures.gd")
const KEYS := ["circle", "shackle_choices", "marked_cut_pct"]


func before_each() -> void:
	EventBus.disable_log()
	GameAPI.max_ticks = 0
	Meta.reset()
	Fx.install()


func after_each() -> void:
	GameAPI.end_life(&"test")
	DB.reset_overrides()
	Meta.reset()


func _life(circle: int) -> YearsSystem:
	GameAPI.start_life({"seed": 91, "circle": circle})
	Run.tutorial.skip_all()
	Run.demon.clear()
	Hourglass.add_sand(DB.balance.s_to_ticks(3000.0), &"debug")
	return Run.years_sys


func _assert_ints(d: Dictionary, what: String) -> void:
	for k: Variant in d:
		assert_typeof(d[k], TYPE_INT, "%s.%s int" % [what, k])


func test_rule_args_match_data() -> void:
	for n in range(1, DB.circle_count() + 1):
		var c := DB.circle(n)
		var a := DB.circle_rule_args(n)
		assert_eq(a.keys(), KEYS, "Krag %d" % n)
		assert_eq(a["shackle_choices"], int(c["shackle_choices"]))
		assert_eq(a["marked_cut_pct"], roundi((1.0 - float(c["marked_mult"])) * 100.0))
		_assert_ints(a, "circle %d" % n)
		var text: String = tr(str(c.get("rule_key", ""))).format(a)
		assert_false(text.contains("{") or text.contains(".0"), "Krag %d bez pustych {x} i .0: %s" % [n, text])
	DB.balance.override("circles.1.shackle_choices", 4)
	assert_eq(DB.circle_rule_args(1)["shackle_choices"], 4, "nadpisanie")


func test_years_state_and_snapshot() -> void:
	_life(2)
	var ys_json: Dictionary = GameAPI.snapshot()["run"]["years_state"]
	assert_eq(ys_json["rule_key"], "CIRCLE_2_RULE")
	assert_eq(ys_json["rule_args"], DB.circle_rule_args(2))
	var rules: Array = GameAPI.snapshot()["circle_rules"]
	assert_eq(rules.size(), DB.circle_count())
	assert_eq(rules[6]["rule_args"], DB.circle_rule_args(7))
	assert_eq(rules[6]["rule_key"], "CIRCLE_7_RULE")
