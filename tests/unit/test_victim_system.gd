extends GutTest
# VictimSystem (M2 §12): wycena z definicji, postep zycia ×1,25 co 5 min, zaokraglanie do 5, ofiary jednej waluty.


func before_each() -> void:
	EventBus.disable_log()
	GameAPI.max_ticks = 0
	Meta.reset()
	GameAPI.start_life({"seed": 31})


func after_each() -> void:
	GameAPI.end_life(&"test")
	DB.reload()


func test_valuation_from_def() -> void:
	var expected := {
		&"contrite": [0, 20], &"light": [5, 15], &"medium": [10, 10], &"heavy": [15, 5], &"hardened": [20, 0],
		&"innocent": [60, 60],
	}
	for w: StringName in expected:
		var v := Run.victims.make_victim(w, &"greed", &"plain")
		assert_eq([v.blood, v.souls], expected[w], "wycena %s (O3)" % w)


func test_only_currency_flags() -> void:
	assert_eq(Run.victims.make_victim(&"contrite", &"greed", &"plain").only, &"souls")
	assert_eq(Run.victims.make_victim(&"hardened", &"greed", &"plain").only, &"blood")
	assert_eq(Run.victims.make_victim(&"medium", &"greed", &"plain").only, &"")
	assert_true(Run.victims.make_victim(&"innocent", &"greed", &"plain").is_rare)


func test_round_to_5() -> void:
	assert_eq(ResolveSystem.round_currency(0.0), 0)
	assert_eq(ResolveSystem.round_currency(5.25), 5)
	assert_eq(ResolveSystem.round_currency(7.5), 10, "polowki w gore")
	assert_eq(ResolveSystem.round_currency(12.4), 10)
	assert_eq(ResolveSystem.round_currency(23.4375), 25)
	DB.balance.override("resolve.round_mode", "up")
	assert_eq(ResolveSystem.round_currency(5.25), 10)
	DB.balance.override("resolve.round_mode", "down")
	assert_eq(ResolveSystem.round_currency(9.9), 5)


func test_progress_mult_every_5min() -> void:
	assert_almost_eq(Run.victims.progress_mult(), 1.0, 0.0001)
	Run.life_time_ticks = DB.balance.s_to_ticks(300.0)
	assert_almost_eq(Run.victims.progress_mult(), 1.25, 0.0001)
	Run.life_time_ticks = DB.balance.s_to_ticks(600.0)
	assert_almost_eq(Run.victims.progress_mult(), 1.5625, 0.0001)
	var v := Run.victims.make_victim(&"heavy", &"greed", &"plain")
	assert_eq(v.blood, 25, "15 × 1.5625 = 23.4 -> 25")
	assert_eq(v.souls, 10, "5 × 1.5625 = 7.8 -> 10")


func test_revalued_on_progress_step() -> void:
	var v: VictimSystem.VictimInst = Run.chute.rings[0]
	var def := DB.victim(v.weight_id)
	Run.life_time_ticks = DB.balance.s_to_ticks(300.0) - 1
	GameAPI.advance(1)
	assert_eq(Run.victims.progress_step, 1)
	assert_eq(v.blood, ResolveSystem.round_currency(float(def.get(&"blood")) * 1.25))


func test_masked_valuation_stat() -> void:
	Run.effects.add_mod(&"valuation_mult_masked", &"mult", 1.2, &"perk:richer_damned")
	assert_eq(Run.victims.make_victim(&"hardened", &"greed", &"mask").blood, 25, "20 × 1.2 = 24 -> 25")
	assert_eq(Run.victims.make_victim(&"hardened", &"greed", &"plain").blood, 20, "plain bez premii")


func test_roll_uses_victims_stream_only() -> void:
	Rng.set_seed(5)
	var trials_before: Dictionary = Rng.state()["streams"]["trials"]
	for i in 50:
		Run.victims.roll_victim()
	assert_eq(Rng.state()["streams"]["trials"], trials_before, "losowanie ofiar nie rusza strumienia trials")
