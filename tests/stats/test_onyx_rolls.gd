extends "res://tests/fixtures/legacy_test.gd"
# Onyks (M4 §12, statystyka): 10 000 Wyrokow – ×3 w 15% ± 1 pp, odbicie 5% ± 0,5 pp; 10 000 Prob przy p = 40% →
# przezycie ≈ 64% ± 1 pp i rowne liczbie pokazanej w UI (F9).

const N := 10000


func before_each() -> void:
	EventBus.disable_log()
	GameAPI.max_ticks = 0
	Meta.reset()
	GameAPI.start_life({"seed": 61})


func after_each() -> void:
	GameAPI.end_life(&"test")
	DB.reset_overrides()


func _onyx(def_id: StringName) -> MachineSystem.MachineInst:
	var m: MachineSystem.MachineInst = Run.machines.instances[0]
	if def_id != &"key_chest":
		Run.slots_total += 1
		m = Run.machines.build(def_id, true)
	Run.add_crystal(&"onyx", 1, &"test")
	Run.machines.insert_crystal(m.id, &"onyx")
	return m


func test_onyx_verdict_rolls() -> void:
	var m := _onyx(&"sand_cage")
	var def := DB.machine(&"sand_cage") as MachineDef
	Rng.set_seed(4242)
	var x3 := 0
	var back := 0
	for i in N:
		Run.sand_ticks = DB.balance.s_to_ticks(1000.0)
		var o := Run.resolve._kill(m, def, Run.victims.make_victim(&"medium", &"plain"), 1.0, false)
		if bool(o["onyx_x3"]):
			x3 += 1
		if float(o["backfire_s"]) > 0.0:
			back += 1
	assert_almost_eq(x3 / float(N), float(DB.balance.get_value("crystals.onyx_verdict_x3")), 0.01)
	assert_almost_eq(back / float(N), float(DB.balance.get_value("crystals.onyx_verdict_backfire")), 0.005)


func test_onyx_trial_two_rolls_64pct() -> void:
	var m := _onyx(&"key_chest")
	Run.effects.add_mod(&"trial_survive_add", &"add", -10, &"test:p40")
	var p := Run.resolve.trial_chance(m)
	assert_almost_eq(p, 1.0 - 0.6 * 0.6, 0.0001, "UI: 64%")
	Rng.set_seed(4343)
	var hits := 0
	for i in N:
		if Rng.roll(ResolveSystem.TRIALS, Run.resolve.trial_chance(m)):
			hits += 1
	assert_almost_eq(hits / float(N), 0.64, 0.01)
