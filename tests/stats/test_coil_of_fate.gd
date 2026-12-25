extends "res://tests/fixtures/legacy_test.gd"
# Cewka Losu (M5 §12): 10 000 grup po 3 – ofiara 1 ginie 100%, ofiara 2 przezywa 100%, ofiara 3 ≈ p z preview ± 1 pp.

const N := 10000
const TOL := 0.01


func before_each() -> void:
	EventBus.disable_log()
	GameAPI.max_ticks = 0
	Meta.reset()
	GameAPI.start_life({"seed": 43})
	Run.slots_total = 15


func after_each() -> void:
	GameAPI.end_life(&"test")
	DB.reset_overrides()


func test_coil_roles_10k() -> void:
	var m := Run.machines.build(&"coil_of_fate", true)
	var p3 := Run.resolve.trial_chance(m)
	var lived := [0, 0, 0]
	for i in N:
		for k in 3:
			m.victims.append(Run.victims.make_victim(&"medium", &"plain"))
		var out: Array = Run.resolve.resolve(m)
		m.victims.clear()
		for k in 3:
			if out[k]["outcome"] == "spared":
				lived[k] += 1
	assert_eq(lived[0], 0, "pierwsza zawsze ginie")
	assert_eq(lived[1], N, "druga zawsze zyje")
	assert_almost_eq(float(lived[2]) / N, p3, TOL)
