extends "res://tests/fixtures/legacy_test.gd"
# Pomocnik przy Probie (M6 §12, D16, D91): 10 000 Prob przy bazie 50% ze Spowiednikiem → 50 + trial_points
# (balance.helpers.trial_points, dzis 10 → ≈ 60%), z Katem → 50 − trial_points (≈ 40%). Szansa w preview (popup
# `50% +10`) = szansa w rzucie (F9).

const N := 10000
const TOL := 0.01


func before_each() -> void:
	EventBus.disable_log()
	GameAPI.max_ticks = 0
	Meta.reset()
	GameAPI.start_life({"seed": 67})


func after_each() -> void:
	GameAPI.end_life(&"test")
	DB.reset_overrides()


func _odds(cls: StringName) -> Array:
	var def := DB.machine(&"key_chest") as MachineDef
	def.trial_base_survive = 50
	var m: MachineSystem.MachineInst = Run.machines.instances[0]
	for h in Run.helpers.list.duplicate():
		Run.helpers.dismiss(h)
	var h2 := Run.helpers.add(cls, HelperSystem.ORIGIN_HIRE)
	Run.helpers.assign(h2, m.id, false)
	var shown := float(Run.resolve.preview(m, Run.victims.make_victim(&"medium", &"plain"))["p_survive"])
	var survived := 0
	for i in N:
		m.victims.append(Run.victims.make_victim(&"medium", &"plain"))
		var o: Dictionary = Run.resolve.resolve(m)[0]
		m.victims.clear()
		if o["outcome"] == "spared":
			survived += 1
	return [shown, float(survived) / N]


func test_confessor_plus_points() -> void:
	var pts := float(DB.balance.get_value("helpers.trial_points", 0))
	var r := _odds(&"confessor")
	assert_almost_eq(r[0], (50.0 + pts) / 100.0, 0.0001, "popup 50%% +%d" % pts)
	assert_almost_eq(r[1], r[0], TOL, "10 000 Prob ≈ szansa w UI")


func test_executioner_minus_points() -> void:
	var pts := float(DB.balance.get_value("helpers.trial_points", 0))
	var r := _odds(&"executioner")
	assert_almost_eq(r[0], (50.0 - pts) / 100.0, 0.0001)
	assert_almost_eq(r[1], r[0], TOL)


func test_trial_points_override_ab() -> void:
	DB.balance.override("helpers.trial_points", 15)
	var r := _odds(&"confessor")
	assert_almost_eq(r[0], 0.65, 0.0001, "A/B Analityka: --override=helpers.trial_points=15")
