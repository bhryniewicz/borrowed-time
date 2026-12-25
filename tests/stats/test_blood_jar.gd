extends "res://tests/fixtures/legacy_test.gd"
# Sloj Krwi (M5 §12): 10 000 rzutow – przezycie / smierc / odbicie = liczby z preview (40 / 45 / 15) ± 1 pp (F9).

const N := 10000
const TOL := 0.01


func before_each() -> void:
	EventBus.disable_log()
	GameAPI.max_ticks = 0
	Meta.reset()
	GameAPI.start_life({"seed": 42})
	Run.slots_total = 15


func after_each() -> void:
	GameAPI.end_life(&"test")
	DB.reset_overrides()


func test_blood_jar_40_45_15() -> void:
	var m := Run.machines.build(&"blood_jar", true)
	var pv := Run.resolve.preview(m, Run.victims.make_victim(&"medium", &"plain"))
	var counts := {"survived": 0, "died": 0, "backfire": 0}
	for i in N:
		m.victims.append(Run.victims.make_victim(&"medium", &"plain"))
		var o: Dictionary = Run.resolve.resolve(m)[0]
		m.victims.clear()
		var k := "survived" if o["outcome"] == "spared" else ("backfire" if bool(o.get("backfire", false)) else "died")
		counts[k] = int(counts[k]) + 1
		Hourglass.add_sand(DB.balance.s_to_ticks(60.0), &"test")
	assert_almost_eq(float(counts["survived"]) / N, float(pv["p_survive"]), TOL)
	assert_almost_eq(float(counts["backfire"]) / N, float(pv["p_backfire"]), TOL)
	assert_almost_eq(float(counts["died"]) / N, float(pv["p_die"]), TOL)
