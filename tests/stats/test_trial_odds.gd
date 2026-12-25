extends "res://tests/fixtures/legacy_test.gd"
# Szansa pokazywana graczowi = szansa w kodzie (F9, M2 §12): 10 000 Prob przez ResolveSystem dla p ∈ {5, 30, 50,
# 70, 95} -> czestosc przezycia w ±1 pp od p z trial_resolved.p_survive (ta sama liczba co w preview akcji).

const N := 10000
const TOL := 0.01


func before_each() -> void:
	EventBus.disable_log()
	GameAPI.max_ticks = 0
	Meta.reset()
	GameAPI.start_life({"seed": 42})


func after_each() -> void:
	GameAPI.end_life(&"test")
	DB.reset_overrides()


func _odds(base_pts: int) -> Array:
	var def := DB.machine(&"key_chest") as MachineDef
	def.trial_base_survive = base_pts
	var m: MachineSystem.MachineInst = Run.machines.instances[0]
	var pv := Run.resolve.preview(m, Run.victims.make_victim(&"medium", &"plain"))
	var shown: float = float(pv["p_survive"])
	var survived := 0
	for i in N:
		m.victims.append(Run.victims.make_victim(&"medium", &"plain"))
		var o: Dictionary = Run.resolve.resolve(m)[0]
		m.victims.clear()
		if o["outcome"] == "spared":
			survived += 1
	return [shown, float(survived) / N]


func test_trial_odds_match_shown() -> void:
	for pts: int in [5, 30, 50, 70, 95]:
		var r: Array = _odds(pts)
		assert_almost_eq(r[0], pts / 100.0, 0.0001, "UI pokazuje %d%%" % pts)
		assert_almost_eq(r[1], r[0], TOL, "p=%d%%: czestosc %.4f" % [pts, r[1]])
