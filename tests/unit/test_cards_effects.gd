extends GutTest
# M8 §12: typy efektow Kart Losu (effects_catalog.json → implemented): ladunki (charges/on/where), set, zegary,
# delayed, akcje systemow (postoj Maszyn, przyzwania, Przetasuj, Chor, Rozbiorka, Klucz), Lata ujemne, Passa.

const Recorder := preload("res://tests/fixtures/event_recorder.gd")
const Fx := preload("res://tests/fixtures/envelope_fixtures.gd")

var rec: Recorder = null
var env: EnvelopeSystem


func before_each() -> void:
	EventBus.disable_log()
	GameAPI.max_ticks = 0
	Meta.reset()
	Fx.install()
	GameAPI.start_life({"seed": 5})
	Run.tutorial.skip_all()
	Run.demon.clear()
	env = Run.envelopes
	Hourglass.add_sand(DB.balance.s_to_ticks(600.0), &"debug")


func after_each() -> void:
	if rec != null:
		rec.stop()
		rec = null
	GameAPI.end_life(&"test")
	DB.reset_overrides()
	Meta.reset()


func _card(id: StringName) -> bool:
	return env.apply_card(EnvelopeSystem.card_def(id))


func _victim(weight: StringName = &"medium") -> VictimSystem.VictimInst:
	return Run.victims.make_victim(weight, &"", &"plain")


func _build(id: StringName) -> MachineSystem.MachineInst:
	Run.slots_total = 15
	Run.schematics.grant(id, SchematicSystem.SOURCE_DEBUG)
	return Run.machines.build(id, true)


func _resolve(m: MachineSystem.MachineInst, v: VictimSystem.VictimInst) -> Dictionary:
	m.victims = [v]
	return Run.resolve.resolve(m)[0]


func _first_of(family: StringName) -> MachineSystem.MachineInst:
	for m in Run.machines.instances:
		if m.family == family:
			return m
	return null


func test_all_m8_types_implemented() -> void:
	for t: StringName in EffectSystem.M8_TYPES:
		assert_true(EffectSystem.is_implemented(t), "%s implemented" % t)
	for t2: StringName in [&"sand_rate_mult_timed", &"machine_speed_timed", &"verdict_speed_timed"]:
		assert_true(EffectSystem.is_implemented(t2))


func test_fixture_cards_validate() -> void:
	for res: Resource in DB.all(&"fate_cards"):
		var errs: Array = Array((res as FateCardDef)._validate()).filter(func(m: String) -> bool:
			return not m.begins_with("UWAGA"))
		assert_eq(errs, [], "fate_cards/%s" % res.get(&"id"))
	# Fixture nie ma tekstow CARD_*/ENV_* (Projektant) – poza kluczami walidacja czysta.
	assert_eq(DB._validate_m8().filter(func(m: String) -> bool:
		return not m.begins_with("UWAGA") and not m.contains("strings.csv")), [] as Array[String])


func test_balance_paths_resolved() -> void:
	DB.balance.override("cards.grains_s", 25)
	var s0 := Run.sand_ticks
	_card(&"a_few_grains")
	assert_eq(Run.sand_ticks - s0, DB.balance.s_to_ticks(25.0), "--override cards.* działa")


func test_stilled_glass_machines_run() -> void:
	_card(&"stilled_glass")
	assert_true(Hourglass.is_stopped())
	assert_false(Hourglass.is_paused(), "to nie pauza")


func test_haste_and_stilled_tempo_zero() -> void:
	_card(&"haste")
	assert_almost_eq(Run.effects.stat(&"sand_rate_mult"), 2.0, 0.001)
	_card(&"stilled_glass")
	var s0 := Run.sand_ticks
	GameAPI.advance(20)
	assert_eq(Run.sand_ticks, s0, "Zatrzymana + Pośpiech = 0")


func test_full_hands_5_charges() -> void:
	var m := _first_of(&"verdict")
	if m == null:
		m = _build(&"iron_maiden")
	_card(&"full_hands")
	var v := _victim()
	var base := v.blood
	var o := _resolve(m, v)
	assert_gt(int(o["blood"]), base, "+25%")
	for i in 4:
		_resolve(m, _victim())
	assert_eq(Run.effects.stat(&"card_loot_mult"), 1.0, "5 ładunków zużytych")
	assert_eq(Run.effects.active_chips().filter(func(c: Dictionary) -> bool: return c["id"] == "full_hands").size(), 0)


func test_butchers_hook_verdict_only() -> void:
	_card(&"butchers_hook")
	assert_eq(Run.effects.stat_ctx(&"card_loot_mult", {"currency": "blood", "family": "trial"}), 1.0, "nie Próba")
	assert_almost_eq(Run.effects.stat_ctx(&"card_loot_mult", {"currency": "blood", "family": "verdict"}), 1.5, 0.001)
	var n := Run.effects.consume(EffectSystem.ON_LOOT, {"currency": "souls", "family": "penance"})
	assert_eq(n, 0, "Pokuta nie zużywa")
	for i in 5:
		Run.effects.consume(EffectSystem.ON_LOOT, {"currency": "blood", "family": "verdict"})
	assert_eq(Run.effects.stat_ctx(&"card_loot_mult", {"currency": "blood", "family": "verdict"}), 1.0)


func test_stroke_of_luck_next_trial() -> void:
	_card(&"stroke_of_luck")
	assert_eq(Run.effects.stat(&"trial_survive_add"), 20.0, "w szansie (F9)")
	Run.effects.consume(EffectSystem.ON_TRIAL, {"family": "trial"})
	assert_eq(Run.effects.stat(&"trial_survive_add"), 0.0)


func test_hardened_3_trials() -> void:
	_card(&"hardened_hearts")
	for i in 3:
		assert_eq(Run.effects.stat(&"trial_survive_add"), -20.0)
		Run.effects.consume(EffectSystem.ON_TRIAL, {"family": "trial"})
	assert_eq(Run.effects.stat(&"trial_survive_add"), 0.0)


func test_two_faced_coin_p50_x2_3_trials() -> void:
	var m := _build(&"glass_walk") if _first_of(&"trial") == null else _first_of(&"trial")
	if m == null:
		pending("brak Maszyny Próby w danych")
		return
	Run.effects.add_mod(&"trial_survive_add", &"add", 30, &"test")
	_card(&"two_faced_coin")
	assert_eq(Run.resolve.trial_chance(m, null), 0.5, "dokładnie 50% – Łaski nie działają")
	for i in 3:
		_resolve(m, _victim())
	assert_ne(Run.resolve.trial_chance(m, null), 0.5, "po 3 Próbach koniec Paktu")
	assert_eq(Run.effects.stat(&"trial_fixed_chance"), -1.0)


func test_last_trial_force_die_x3() -> void:
	var m := _first_of(&"trial")
	if m == null:
		m = _build(&"glass_walk")
	if m == null:
		pending("brak Maszyny Próby")
		return
	_card(&"last_trial")
	var v := _victim()
	var o := _resolve(m, v)
	assert_eq(str(o["outcome"]), "died")
	assert_false(bool(o.get("survivor", false)))
	assert_eq(Run.effects.stat(&"trial_fixed_chance"), -1.0, "jedna Próba")


func test_blood_bond_penance_stall() -> void:
	var b := Run.blood
	_card(&"blood_bond")
	assert_eq(Run.blood - b, 120)
	var m := _first_of(&"penance")
	if m == null:
		m = _build(&"glass_walk")
	assert_true(Run.machines.is_stalled(m) or m.family != &"penance")
	assert_almost_eq(float(Run.machines.family_stall_until[&"penance"]), float(DB.balance.s_to_ticks(45.0)), 2.0)


func test_jammed_random_active() -> void:
	rec = Recorder.new(["machine_stalled"])
	assert_false(_card(&"jammed"), "bez pracującej – nic")
	var m := Run.machines.instances[0]
	Run.machines.place_victim(m, _victim())
	assert_true(_card(&"jammed"))
	assert_eq(int(rec.of("machine_stalled")[0]["machine"]), m.id)
	var left := m.work_left_ticks
	GameAPI.advance(10)
	assert_eq(m.work_left_ticks, left, "stoi")
	GameAPI.advance(DB.balance.s_to_ticks(21.0))
	assert_lt(m.work_left_ticks, left, "po 0:20 rusza")


func test_demons_loan_floor_5s() -> void:
	DB.balance.override("levels.shackle_wave_pcts", [])  # bez pauzy na wybor Kajdan od numeru fali
	var s0 := Run.sand_ticks
	_card(&"demons_loan")
	assert_eq(Run.sand_ticks - s0, DB.balance.s_to_ticks(120.0), "+2:00")
	var chip := Run.effects.active_chips().filter(func(c: Dictionary) -> bool: return c["id"] == "demons_loan")
	assert_eq(chip.size(), 1)
	assert_eq(float(chip[0]["debt_s"]), 150.0, "dług −2:30")
	Run.sand_ticks = DB.balance.s_to_ticks(400.0)
	GameAPI.advance(DB.balance.s_to_ticks(179.0))
	Run.sand_ticks = DB.balance.s_to_ticks(60.0)
	GameAPI.advance(DB.balance.s_to_ticks(2.0))
	assert_almost_eq(Hourglass.sand_s(), 5.0, 1.0, "spłata do floor 0:05")


func test_loan_paused_timer_stops() -> void:
	_card(&"demons_loan")
	Hourglass.push_pause(&"debug")
	GameAPI.advance(DB.balance.s_to_ticks(200.0))
	assert_eq(Run.effects.timers.size(), 1, "w pauzie licznik stoi")
	Hourglass.pop_pause(&"debug")


## 22.12.2026: karty po Latach i Chorze przerobione – dzialaja same (bez fallback_card).
func test_reworked_cards_work() -> void:
	rec = Recorder.new(["card_fallback"])
	var souls_mult := Run.effects.stat(&"souls_mult")
	_card(&"snuffed_candle")
	assert_lt(Run.effects.stat(&"souls_mult"), souls_mult)
	_card(&"warm_choir")
	assert_almost_eq(Run.effects.stat(&"alembic_time_mult"), 0.75, 0.0001)
	var blood := Run.blood
	_card(&"decade_returned")
	assert_eq(Run.blood - blood, int(DB.balance.get_value("cards.tide_blood")))
	_card(&"year_reclaimed")
	assert_eq(Run.crystal_count(&"quartz"), 1)
	var s0 := Run.sand_ticks
	_card(&"lost_year")
	assert_lt(Run.sand_ticks, s0)
	assert_eq(rec.count("card_fallback"), 0)


func test_brittle_next_crystal() -> void:
	_card(&"brittle_crystal")
	var m := _build(&"iron_maiden")
	if m == null or Run.machines.crystal_slots(m) <= 0:
		pending("brak Maszyny ze slotem")
		return
	Run.add_crystal(&"quartz", 2, &"test")
	var r := Run.machines.insert_crystal(m.id, &"quartz")
	assert_true(bool(r.get("brittle", false)), "pęka")
	assert_eq(m.crystal, &"")
	Run.machines.insert_crystal(m.id, &"quartz")
	assert_eq(m.crystal, &"quartz", "następny już nie")


func test_torn_down_no_refund_or_hunger() -> void:
	rec = Recorder.new(["card_fallback", "machine_dismantled"])
	_card(&"torn_down")
	assert_eq(rec.count("card_fallback"), 1, "bez tier II+ → Głód Demona")
	var m := _build(&"iron_maiden")
	if m == null:
		pending("brak Maszyny tier II")
		return
	var scrap := Run.scrap
	_card(&"torn_down")
	assert_eq(Run.machines.get_inst(m.id), null, "rozebrana")
	assert_eq(Run.scrap, scrap, "zero zwrotu")
	assert_eq(rec.of("machine_dismantled").back()["cause"], "curse")


func test_demon_remembers_all_prices() -> void:
	var g := int(env.price(&"grey")["blood"])
	_card(&"demon_remembers")
	assert_gt(int(env.price(&"grey")["blood"]), g, "Koperty")
	assert_almost_eq(Run.effects.stat(&"price_mult_all"), 1.25, 0.001)
	GameAPI.advance(DB.balance.s_to_ticks(61.0))
	assert_eq(Run.effects.stat(&"price_mult_all"), 1.0, "1:00")


func test_summon_wicked_next_victim() -> void:
	rec = Recorder.new(["victim_summoned"])
	_card(&"call_the_wicked")
	assert_eq(rec.count("victim_summoned"), 1)
	Run.chute.spawn_wave()
	var found := false
	for v: VictimSystem.VictimInst in Run.chute.rings:
		if v != null and v.summoned:
			found = true
			assert_eq(v.weight_id, &"heavy")
			assert_almost_eq(v.value_mult, 1.5, 0.001)
	assert_true(found)


func test_shuffle_rings_new_wave() -> void:
	rec = Recorder.new(["rings_shuffled"])
	var before := Run.chute.waiting().map(func(v: VictimSystem.VictimInst) -> int: return v.id)
	_card(&"shuffle_the_line")
	var after := Run.chute.waiting().map(func(v: VictimSystem.VictimInst) -> int: return v.id)
	for id: int in after:
		assert_false(before.has(id), "na pierścieniach nowa fala")
	assert_eq(rec.count("rings_shuffled"), 1)
	assert_eq(after.size(), Run.chute.rings.size(), "nowa fala na wszystkie pierscienie")
	assert_false("gutter" in Run.chute, "D204: zwroceni nie czekaja w rynnie")


func test_hot_streak_and_clotting() -> void:
	Run.streak.level = 3
	Run.streak.last_kill_tick = Run.life_time_ticks
	_card(&"hot_streak")
	GameAPI.advance(DB.balance.s_to_ticks(20.0))
	assert_eq(Run.streak.level, 3, "Passa nie wygasa 0:30")
	_card(&"clotting")
	assert_eq(Run.streak.level, 0, "Krzepnięcie")


func test_same_card_refreshes() -> void:
	_card(&"oiled_gears")
	GameAPI.advance(DB.balance.s_to_ticks(10.0))
	_card(&"oiled_gears")
	assert_almost_eq(Run.effects.stat(&"machine_cycle_mult"), 0.8, 0.001, "odświeża, nie sumuje (E6)")
	var c := Run.effects.active_chips().filter(func(x: Dictionary) -> bool: return x["id"] == "oiled_gears")
	assert_almost_eq(float(c[0]["remaining_s"]), 20.0, 0.1)


func test_atonement_hook() -> void:
	_card(&"atonement")
	var s0 := Run.sand_ticks
	EventBus.emit(&"survivor_appeared", {"survivor": 1})
	assert_eq(Run.sand_ticks - s0, DB.balance.s_to_ticks(3.0), "+0:03 za Ocalonego")
