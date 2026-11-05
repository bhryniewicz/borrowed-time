extends GutTest
# Model premii (M7 §12, mechaniki/02 §2.3, ROBOCZE): premie procentowe (Passa, Haki, Kat, Grzech) w JEDNEJ sumie –
# Passa +50%, Haki +10% (2 × 5%), Kat +15%, Grzech +50% -> ×2,25; loot_mult Maszyny mnozy. Granat (+50%) wchodzi
# do tej samej sumy (mechaniki/02 §2.3 – rozjazd z kamieniem M7 §2 zgloszony w KOLEJKA). multiplicative – A/B.

var m: MachineSystem.MachineInst = null


func before_each() -> void:
	EventBus.disable_log()
	GameAPI.max_ticks = 0
	GameAPI.sim_mode = true
	Meta.reset()
	GameAPI.start_life({"seed": 93})


func after_each() -> void:
	GameAPI.end_life(&"test")
	DB.reset_overrides()


func _fixture(loot_mult: float) -> MachineDef:
	var d := MachineDef.new()
	d.id = &"fixture_bonus"
	d.name_key = "MACHINE_SAND_CAGE_NAME"
	d.family = &"verdict"
	d.tier = 2
	d.slot_size = 1
	d.work_time_s = 6.0
	d.tags = [&"sin"] as Array[StringName]
	d.sin_id = &"pride"
	d.loot_mult = loot_mult
	(DB.defs[&"machines"] as Dictionary)[d.id] = d
	return d


func _setup(loot_mult: float) -> MachineDef:
	var d := _fixture(loot_mult)
	m = Run.machines.build(d.id, true)
	# Passa +50% (stopien 10 × 0,05)
	Run.streak.level = roundi(0.5 / float(DB.balance.get_value("streak.step", 0.05)))
	Run.streak.last_kill_tick = Run.life_time_ticks
	# Haki +10%
	for i in 2:
		var t := Run.trophies.add(&"common", null, -1)
		Run.trophies.hang(t.id)
	# Kat +15%
	var h := Run.helpers.add(&"executioner", HelperSystem.ORIGIN_RECRUIT)
	Run.helpers.assign(h, m.id, false)
	return d


func test_additive_percent_bonuses() -> void:
	var d := _setup(1.0)
	var v := Run.victims.make_victim(&"hardened", &"pride", &"plain")
	assert_true(ResolveSystem.sin_match(d, v))
	var pct: float = Run.streak.bonus() + Run.trophies.hooks_bonus() + Run.resolve._helper_blood_pct(m) \
		+ Run.effects.stat(&"sin_match_bonus_pct")
	assert_almost_eq(pct, 1.25, 0.0001, "0,5 + 0,1 + 0,15 + 0,5")
	var blood := Run.resolve._blood(m, d, v, 1.0, true)
	# 20 × 2,25 = 45
	assert_eq(blood, ResolveSystem.round_currency(20 * 2.25))
	assert_eq(blood, 45)


func test_machine_and_garnet_multiply() -> void:
	var d := _setup(1.6)
	var v := Run.victims.make_victim(&"hardened", &"pride", &"plain")
	# loot_mult Maszyny mnozy: 20 × 1,6 × 2,25 = 72 -> 70
	assert_eq(Run.resolve._blood(m, d, v, 1.0, true), ResolveSystem.round_currency(20 * 1.6 * 2.25))
	# Granat (+0,5) – do tej samej sumy (mechaniki/02 §2.3): × (2,25 + 0,5)
	m.crystal = &"garnet"
	var garnet := Run.resolve._crystal(m, &"loot_bonus_pct")
	assert_gt(garnet, 0.0)
	assert_eq(Run.resolve._blood(m, d, v, 1.0, true), ResolveSystem.round_currency(20 * 1.6 * (2.25 + garnet)))


func test_multiplicative_model_ab() -> void:
	var d := _setup(1.0)
	DB.balance.override("resolve.bonus_model", "multiplicative")
	var v := Run.victims.make_victim(&"hardened", &"pride", &"plain")
	var exp := 20 * 1.5 * 1.1 * 1.15 * 1.5
	assert_eq(Run.resolve._blood(m, d, v, 1.0, true), ResolveSystem.round_currency(exp))


func test_hooks_only_blood() -> void:
	var d := _fixture(1.0)
	d.family = &"penance"
	m = Run.machines.build(d.id, true)
	for i in 2:
		Run.trophies.hang(Run.trophies.add(&"common", null, -1).id)
	var v := Run.victims.make_victim(&"light", &"greed", &"plain")
	assert_eq(Run.resolve._souls(m, d, v, 1.0, false), 15, "Haki nie ruszaja Dusz")
