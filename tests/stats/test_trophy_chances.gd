extends GutTest
# 10 000 Prob tier I (M7 §12, Z1, K1): Trofeum przy smierci 30 ± 1 pp; z Katem przy Maszynie 40 ± 1 pp (+10 pkt).
# Liczone na zabojstwach (Proba rozstrzygana smiercia – trial_base_survive 0, min 0).

const N := 10000


func before_each() -> void:
	EventBus.disable_log()
	GameAPI.max_ticks = 0
	GameAPI.sim_mode = true
	Meta.reset()
	DB.override_def("machines/key_chest", "trial_base_survive", 0)
	DB.balance.override("resolve.trial_survive_min", 0.0)
	DB.balance.override("helpers.trial_points", 0)
	GameAPI.start_life({"seed": 103})


func after_each() -> void:
	GameAPI.end_life(&"test")
	DB.reset_overrides()


func _rate(m: MachineSystem.MachineInst) -> float:
	var drops := 0
	for i in N:
		m.victims.append(Run.victims.make_victim(&"heavy", &"greed", &"plain"))
		var o: Dictionary = Run.resolve.resolve(m)[0]
		m.victims.clear()
		if bool(o["trophy"]):
			drops += 1
	return float(drops) / N


func test_trial_tier1_30() -> void:
	var m := Run.machines.build(&"key_chest", true)
	var exp := float((DB.machine(&"key_chest") as MachineDef).trophy_chance) / 100.0
	assert_almost_eq(_rate(m), exp, 0.01)


func test_trial_tier1_with_executioner_40() -> void:
	var m := Run.machines.build(&"key_chest", true)
	var h := Run.helpers.add(&"executioner", HelperSystem.ORIGIN_RECRUIT)
	Run.helpers.assign(h, m.id, false)
	var exp := (float((DB.machine(&"key_chest") as MachineDef).trophy_chance)
		+ float(DB.balance.get_value("helpers.executioner_trophy_pts", 0))) / 100.0
	assert_almost_eq(_rate(m), exp, 0.01)
