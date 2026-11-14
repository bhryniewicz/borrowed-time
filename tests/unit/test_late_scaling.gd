extends GutTest
# Z25 (D226): +1 ofiara w fali co chute.years_wave_every lat (max years_wave_max), kolejna Maszyna tego samego tieru
# × machines.same_tier_growth (piasek, waluta, Zlom), cena Drzewa Blizn round((base + n) × price_growth^n).


func before_each() -> void:
	EventBus.disable_log()
	GameAPI.max_ticks = 0
	GameAPI.sim_mode = true
	Meta.reset()
	GameAPI.start_life({"seed": 12})


func after_each() -> void:
	GameAPI.end_life(&"test")
	DB.reset_overrides()
	Meta.reset()


func test_wave_plus_one_per_25_years_max_3() -> void:
	var w0 := Run.chute.wave_size()
	Run.years_peak = 24.0
	assert_eq(Run.chute.wave_size(), w0)
	Run.years_peak = 25.0
	assert_eq(Run.chute.wave_size(), w0 + 1)
	Run.years_peak = 74.0
	assert_eq(Run.chute.wave_size(), w0 + 2)
	Run.years_peak = 1000.0
	assert_eq(Run.chute.wave_size(), w0 + int(DB.balance.get_value("chute.years_wave_max", 0)), "max +3")


func test_same_tier_machine_x13() -> void:
	var def := DB.machine(&"iron_maiden") as MachineDef
	var c0 := Run.machines.build_cost(def)
	Run.machines.build(&"iron_maiden", true)
	var c1 := Run.machines.build_cost(def)
	var g := float(DB.balance.get_value("machines.same_tier_growth", 1.0))
	assert_almost_eq(float(c1["sand_s"]), float(c0["sand_s"]) * g, 0.01)
	assert_eq(int(c1["blood"]), ResolveSystem.round_currency(def.cost_blood * Run.effects.stat(&"build_cost_mult_verdict")
		* Run.effects.stat(&"price_mult_all") * g))
	assert_eq(int(c1["scrap"]), roundi(def.cost_scrap * g))
	# tier I nie liczy Maszyn tier II
	var t1 := DB.machine(Run.machines.instances[0].def_id) as MachineDef
	assert_eq(t1.tier, 1)
	assert_almost_eq(Run.machines.same_tier_mult(1), g, 0.0001, "Maszyna startowa (tier I) liczy sie do tieru I")


func test_scar_price_formula() -> void:
	assert_eq(ScarTreeSystem.price_for(10, 0), 10)
	# (10 + 5) × 1,03^5 = 17,39 -> 17
	assert_eq(ScarTreeSystem.price_for(10, 5), roundi(15.0 * pow(1.03, 5)))
	assert_eq(ScarTreeSystem.price_for(40, 20), roundi(60.0 * pow(1.03, 20)))
