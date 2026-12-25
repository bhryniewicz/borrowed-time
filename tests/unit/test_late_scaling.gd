extends GutTest
# Kolejna Maszyna tego samego tieru × machines.same_tier_growth (piasek, waluta, Zlom).

const Calm := preload("res://tests/fixtures/calm.gd")


func before_each() -> void:
	Calm.apply()
	EventBus.disable_log()
	GameAPI.max_ticks = 0
	GameAPI.sim_mode = true
	Meta.reset()
	GameAPI.start_life({"seed": 12})


func after_each() -> void:
	GameAPI.end_life(&"test")
	DB.reset_overrides()
	Meta.reset()


func test_same_tier_machine_x13() -> void:
	var def := DB.machine(&"exorcism_bell") as MachineDef
	var c0 := Run.machines.build_cost(def)
	Run.machines.build(&"exorcism_bell", true)
	var c1 := Run.machines.build_cost(def)
	var g := float(DB.balance.get_value("machines.same_tier_growth", 1.0))
	assert_almost_eq(float(c1["sand_s"]), float(c0["sand_s"]) * g, 0.01)
	assert_eq(int(c1["blood"]), ResolveSystem.round_currency(def.cost_blood * Run.effects.stat(&"price_mult_all") * g))
	assert_eq(int(c1.get("scrap", 0)), roundi(def.cost_scrap * g))
	# tier I nie liczy Maszyn tier II
	var t1 := DB.machine(Run.machines.instances[0].def_id) as MachineDef
	assert_eq(t1.tier, 1)
	assert_almost_eq(Run.machines.same_tier_mult(1), g, 0.0001, "Maszyna startowa (tier I) liczy sie do tieru I")
