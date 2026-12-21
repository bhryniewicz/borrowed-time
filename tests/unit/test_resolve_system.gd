extends GutTest
# ResolveSystem (M2 §12): Wyrok/Pokuta/Proba, ×2, clamp 5–95, zla waluta = nic (+1 s zostaje), Grzech, Passa przed
# podniesieniem, min 5, Trofeum/Ocalony na strumieniu loot, Chor-zaslepka, profil runu.

const Recorder := preload("res://tests/fixtures/event_recorder.gd")

var rec: RefCounted = null


func before_each() -> void:
	EventBus.disable_log()
	GameAPI.max_ticks = 0
	DB.balance.override("survivors.choir_enabled", true)  # 21.12.2026: Chor wylaczony w danych
	Meta.reset()
	GameAPI.start_life({"seed": 41})
	rec = Recorder.new(["victim_died", "victim_spared", "trial_resolved", "trophy_dropped", "survivor_appeared",
		"currency_changed", "sand_added"])


func after_each() -> void:
	rec.call(&"stop")
	GameAPI.end_life(&"test")
	DB.reset_overrides()


func _machine(def_id: StringName) -> MachineSystem.MachineInst:
	return Run.machines.build(def_id, true)


func _run_cycle(m: MachineSystem.MachineInst, weight: StringName) -> Array:
	m.victims.append(Run.victims.make_victim(weight, &"plain"))
	var out := Run.resolve.resolve(m)
	m.victims.clear()
	return out


func _bonus_fixture(family: StringName) -> MachineDef:
	var d := MachineDef.new()
	d.id = StringName("fixture_bonus_%s" % family)
	d.name_key = "MACHINE_SAND_CAGE_NAME"
	d.family = family
	d.tier = 2
	d.slot_size = 1
	d.work_time_s = 6.0
	d.loot_bonus_pct = 0.5
	d.trial_base_survive = 50 if family == &"trial" else 0
	(DB.defs[&"machines"] as Dictionary)[d.id] = d
	return d


func test_verdict_always_kills() -> void:
	var m := _machine(&"sand_cage")
	for i in 20:
		var o: Dictionary = _run_cycle(m, &"heavy")[0]
		assert_eq(o["outcome"], "died")
	assert_eq(Run.kills, 20)
	assert_eq(Run.spared, 0)
	assert_eq(rec.call(&"count", "trial_resolved"), 0)


func test_verdict_blood_and_kill_bonus() -> void:
	var m := _machine(&"sand_cage")
	var s := Run.sand_ticks
	var o: Dictionary = _run_cycle(m, &"heavy")[0]
	assert_eq(o["blood"], 15)
	assert_eq(Run.blood, 15)
	assert_eq(Run.sand_ticks - s, DB.balance.s_to_ticks(1.0), "+1 s za zabojstwo")
	assert_eq(m.last_loot, {"blood": 15, "souls": 0})


func test_penance_always_spares() -> void:
	var m := _machine(&"glass_walk")
	for i in 20:
		var o: Dictionary = _run_cycle(m, &"light")[0]
		assert_eq(o["outcome"], "spared")
		assert_eq(o["souls"], 15)
	assert_eq(Run.souls, 300)
	assert_eq(Run.kills, 0)


func test_trial_uses_trials_stream() -> void:
	var m: MachineSystem.MachineInst = Run.machines.instances[0]
	var loot_before: Dictionary = Rng.state()["streams"]["loot"]
	var victims_before: Dictionary = Rng.state()["streams"]["victims"]
	var trials_before: Dictionary = Rng.state()["streams"]["trials"]
	_run_cycle(m, &"medium")
	var st: Dictionary = Rng.state()["streams"]
	assert_ne(st["trials"], trials_before, "Proba losuje na strumieniu trials")
	assert_eq(st["victims"], victims_before)
	assert_ne(st["loot"], loot_before, "Trofeum/Ocalony (30%) na strumieniu loot")
	assert_eq(rec.call(&"count", "trial_resolved"), 1)
	var p: Dictionary = rec.call(&"of", "trial_resolved")[0]
	assert_almost_eq(float(p["p_survive"]), 0.5, 0.0001, "50% jak w popupie")


func test_trial_clamp_5_95() -> void:
	var m: MachineSystem.MachineInst = Run.machines.instances[0]
	Run.effects.add_mod(&"trial_survive_add", &"add", 30.0, &"test:plus")
	(DB.machine(&"key_chest") as MachineDef).trial_base_survive = 90
	assert_almost_eq(Run.resolve.trial_chance(m, null), 0.95, 0.0001, "sufit 95% (trial_survive_cap)")
	(DB.machine(&"key_chest") as MachineDef).trial_base_survive = 1
	Run.effects.remove_source(&"test:plus")
	Run.effects.add_mod(&"trial_survive_add", &"add", -30.0, &"test:minus")
	assert_almost_eq(Run.resolve.trial_chance(m, null), 0.05, 0.0001, "podloga 5%")


func test_trial_cap_not_modifiable() -> void:
	Run.effects.add_mod(&"trial_survive_cap", &"add", 0.05, &"test:cheat")
	assert_almost_eq(Run.effects.stat(&"trial_survive_cap"), 0.95, 0.0001)


## Proba: lup × trial_loot_mult (baza z danych: resolve.trial_mult, D60), jedna waluta na rozstrzygniecie.
func _check_trial_loot(expected: int, label: String) -> void:
	var m: MachineSystem.MachineInst = Run.machines.instances[0]
	var died := 0
	var spared := 0
	for i in 40:
		Run.streak.reset()
		var o: Dictionary = _run_cycle(m, &"medium")[0]
		if o["outcome"] == "died":
			died += 1
			assert_eq(o["blood"], expected, label)
			assert_eq(int(o.get("souls", 0)), 0, "jedna waluta")
		else:
			spared += 1
			assert_eq(o["souls"], expected, label)
			assert_eq(int(o.get("blood", 0)), 0, "jedna waluta")
	assert_gt(died, 0, "wynik raz tak")
	assert_gt(spared, 0, "raz nie")


func test_trial_loot_mult_from_data() -> void:
	var tm := float(DB.balance.get_value("resolve.trial_mult", 0.0))
	assert_almost_eq(Run.effects.stat(&"trial_loot_mult"), tm, 0.0001, "stat = balance.json")
	_check_trial_loot(ResolveSystem.round_currency(10.0 * tm), "Sredni 10 × trial_mult")


func test_trial_loot_mult_override() -> void:
	GameAPI.end_life(&"test")
	DB.balance.override("resolve.trial_mult", 2.0)
	GameAPI.start_life({"seed": 41})
	_check_trial_loot(20, "Sredni 10 × 2 (--override)")


func test_wrong_currency_gives_nothing_but_kill_bonus() -> void:
	var m := _machine(&"sand_cage")
	var s := Run.sand_ticks
	var o: Dictionary = _run_cycle(m, &"contrite")[0]
	assert_eq(o["blood"], 0)
	assert_eq(o["reason"], "wrong_currency")
	assert_false(o["trophy"])
	assert_eq(Run.blood, 0)
	assert_eq(Run.kills, 1)
	assert_eq(Run.sand_ticks - s, DB.balance.s_to_ticks(1.0), "+1 s zostaje")
	var pen := _machine(&"glass_walk")
	var o2: Dictionary = _run_cycle(pen, &"hardened")[0]
	assert_eq(o2["souls"], 0)
	assert_eq(o2["reason"], "wrong_currency")
	assert_false(o2["survivor"])
	assert_eq(Run.souls, 0)
	assert_eq(rec.call(&"count", "currency_changed"), 0, "nic nie wplynelo")


func test_wrong_currency_does_not_touch_streak() -> void:
	# Decyzja autora 2026-11-02 (Q20 = B): zla waluta ani nie podnosi, ani nie resetuje, ani nie odswieza okna Passy.
	var m := _machine(&"sand_cage")
	_run_cycle(m, &"hardened")
	_run_cycle(m, &"hardened")
	assert_eq(Run.streak.level, 1)
	var last := Run.streak.last_kill_tick
	var changes: int = rec.call(&"count", "streak_changed")
	GameAPI.advance(DB.balance.s_to_ticks(1.0))
	for i in 3:
		var o: Dictionary = _run_cycle(m, &"contrite")[0]
		assert_eq(o["reason"], "wrong_currency")
	assert_eq(Run.streak.level, 1, "nie podnosi")
	assert_eq(Run.streak.last_kill_tick, last, "nie odswieza okna")
	assert_eq(rec.call(&"count", "streak_changed"), changes, "bez streak_changed")
	assert_eq(Run.kills, 5, "zabojstwo sie liczy")
	GameAPI.advance(Run.streak.window_ticks())
	assert_eq(Run.streak.level, 0, "okno wygasa liczone od ostatniego zabojstwa z Krwia")


func test_wrong_currency_first_kill_does_not_open_window() -> void:
	var m := _machine(&"sand_cage")
	_run_cycle(m, &"contrite")
	assert_eq(Run.streak.last_kill_tick, -1)
	_run_cycle(m, &"hardened")
	assert_eq(Run.streak.level, 0, "pierwsze zabojstwo z Krwia otwiera serie")


func test_round_mode_nearest_is_base() -> void:
	# Decyzja autora 2026-11-02 (Q19 = A): lup do najblizszej wielokrotnosci 5, polowki w gore.
	assert_eq(str(DB.balance.get_value("resolve.round_mode", "")), "nearest")
	assert_eq(ResolveSystem.round_currency(5.25), 5, "Lekki ×1.05 -> 5 (w gore byloby 10)")
	assert_eq(ResolveSystem.round_currency(7.4), 5)
	assert_eq(ResolveSystem.round_currency(7.5), 10, "polowka w gore")
	assert_eq(ResolveSystem.round_currency(22.0), 20)
	assert_eq(ResolveSystem.round_currency(23.0), 25)
	assert_eq(ResolveSystem.round_currency(0.0), 0)


func test_wrong_currency_preview_nothing() -> void:
	var m := _machine(&"sand_cage")
	var v := Run.victims.make_victim(&"contrite", &"plain")
	var pv := Run.resolve.preview(m, v)
	assert_true(pv["nothing"])
	assert_eq(pv["blood"], 0)


## Z09 (D218): stala premia Maszyny (loot_bonus_pct) zamiast SIN MATCH – zawsze, bez zaleznosci od ofiary.
func test_machine_loot_bonus_always() -> void:
	var d := _bonus_fixture(&"verdict")
	var m := _machine(d.id)
	var o: Dictionary = _run_cycle(m, &"medium")[0]
	assert_eq(o["blood"], 15, "10 × (1 + 0.5)")
	assert_false(o.has("sin_match"), "brak sladu grzechu w payloadzie")
	assert_false(o.has("sin"))
	assert_almost_eq(float(o["machine_bonus_pct"]), 0.5, 0.0001)


func test_no_sin_in_trial_chance() -> void:
	var d := _bonus_fixture(&"trial")
	var m := _machine(d.id)
	var v := Run.victims.make_victim(&"medium", &"plain")
	assert_almost_eq(Run.resolve.trial_chance(m, v), 0.50, 0.0001, "szansa = baza (bez +20 pkt Grzechu)")
	assert_false(Run.resolve.preview(m, v).has("sin_match"))


func test_streak_applied_before_increment() -> void:
	var m := _machine(&"sand_cage")
	var blood: Array = []
	for i in 3:
		blood.append(_run_cycle(m, &"hardened")[0]["blood"])
	assert_eq(blood, [20, 20, 20], "stopnie 0, 0, 1 -> 20, 20, 21 -> 20")
	assert_eq(Run.streak.level, 2)
	assert_almost_eq(Run.streak.mult(), 1.10, 0.0001, "STREAK ×1.10 po 3 zabojstwach")
	var o: Dictionary = _run_cycle(m, &"hardened")[0]
	assert_eq(o["streak_level"], 2)
	assert_eq(o["blood"], 20, "20 × 1.10 = 22 -> 20")
	for i in 6:
		_run_cycle(m, &"hardened")
	assert_eq(Run.streak.level, 9)
	assert_eq(_run_cycle(m, &"hardened")[0]["blood"], 30, "20 × 1.45 = 29 -> 30")


func test_min_loot_5() -> void:
	DB.balance.override("resolve.round_mode", "down")
	var m := _machine(&"sand_cage")
	Run.effects.add_mod(&"blood_mult", &"mult", 0.5, &"test:half")
	assert_eq(_run_cycle(m, &"light")[0]["blood"], 5, "5 × 0.5 = 2.5 -> 0 -> min 5")


func test_trophy_roll_on_loot_stream() -> void:
	var m: MachineSystem.MachineInst = Run.machines.instances[0]
	var trophies := 0
	for i in 200:
		var o: Dictionary = _run_cycle(m, &"medium")[0]
		if o["outcome"] == "died" and o["trophy"]:
			trophies += 1
	var drops: int = rec.call(&"count", "trophy_dropped")
	assert_eq(drops, trophies)
	assert_gt(drops, 0)
	assert_eq(Run.trophies_pending, drops)
	var sand_cage := _machine(&"sand_cage")
	var before: Dictionary = Rng.state()["streams"]["loot"]
	_run_cycle(sand_cage, &"medium")
	assert_eq(Rng.state()["streams"]["loot"], before, "Wyrok tier I: szansa 0 – bez losowania")


func test_survivor_card_then_choir() -> void:
	var m: MachineSystem.MachineInst = Run.machines.instances[0]
	for i in 100:
		_run_cycle(m, &"medium")
	var appeared: Array = rec.call(&"of", "survivor_appeared")
	assert_gt(appeared.size(), 0)
	assert_eq(appeared[0]["to"], "card", "M6: karta przy Maszynie")
	GameAPI.advance(DB.balance.s_to_ticks(float(DB.balance.get_value("survivors.decide_s", 0))) + 1)
	assert_eq(Run.choir_count, mini(appeared.size(), 3), "Chor: max 3 miejsca (P2)")
	var souls := Run.souls
	Run.survivors.choir_ticks = DB.balance.s_to_ticks(20.0) - 1
	GameAPI.advance(1)
	assert_eq(Run.souls - souls, 5 * Run.choir_count, "+5 Dusz / 20 s za czlonka")


func test_profile_counts() -> void:
	var v := _machine(&"sand_cage")
	var p := _machine(&"glass_walk")
	for i in 10:
		_run_cycle(v, &"heavy")
	assert_eq(Run.profile.scales_state(), &"bloody")
	assert_eq(Run.profile.mood(), &"hungry")
	assert_eq(Run.demon.mood(), &"hungry", "tablica: HUNGRY")
	assert_eq(int(Run.profile.counts[&"kill"]), 10)
	for i in 30:
		_run_cycle(p, &"contrite")
	assert_eq(Run.profile.scales_state(), &"soulful")
	assert_eq(Run.profile.mood(), &"intrigued")
	assert_eq(int(Run.profile.counts[&"spare"]), 30)
	var m: MachineSystem.MachineInst = Run.machines.instances[0]
	_run_cycle(m, &"medium")
	assert_eq(int(Run.profile.counts[&"gamble"]), 1)
