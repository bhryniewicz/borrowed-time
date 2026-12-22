extends GutTest
# Naznaczeni (M7 §12, O6, L2; M9 P-058 H): Wyrok +1 rok, Proba-przezycie +1 rok co 30 s × 2 (strumien przepada przy
# smierci), Proba-smierc +1 (ROBOCZE), Pokuta – te same raty (P-062 A; victims.marked_penance_spare false = nic),
# Klepsydra tylko z Wyroku tier II+ (zamiast zwyklego), pity rosnie i zeruje sie,
# rzadcy nie bywaja Naznaczeni, osobny strumien Rng "marked".

const Recorder := preload("res://tests/fixtures/event_recorder.gd")

var rec: RefCounted = null


func before_each() -> void:
	DB.balance.override("years.enabled", true)  # 21.12.2026: Lata wylaczone w danych – test starej mechaniki
	EventBus.disable_log()
	GameAPI.max_ticks = 0
	GameAPI.sim_mode = true
	Meta.reset()
	# M9: bez lat z czasu – licznik Run.years tylko z Naznaczonych.
	DB.balance.override("years.time_rates", [[0, 0.0]])
	GameAPI.start_life({"seed": 81})
	rec = Recorder.new(["years_changed", "years_stream_started", "years_stream_ended", "marked_resolved",
		"trophy_added"])


func after_each() -> void:
	rec.call(&"stop")
	GameAPI.end_life(&"test")
	DB.reset_overrides()


func _b(path: String) -> Variant:
	return DB.balance.get_value(path, null)


func _marked(weight: StringName = &"heavy") -> VictimSystem.VictimInst:
	var v := Run.victims.make_victim(weight, &"plain")
	v.marked = true
	return v


func _resolve(def_id: StringName, v: VictimSystem.VictimInst) -> Dictionary:
	var m := Run.machines.build(def_id, true)
	m.victims.append(v)
	var o: Dictionary = Run.resolve.resolve(m)[0]
	m.victims.clear()
	return o


func test_marked_kill_years() -> void:
	_resolve(&"sand_cage", _marked())
	assert_almost_eq(Run.years, float(_b("victims.marked_kill_years")), 0.0001)
	var p: Dictionary = rec.call(&"of", "marked_resolved")[0]
	assert_eq(p["outcome"], "kill")
	assert_eq(rec.call(&"of", "years_changed")[0]["source"], "marked_kill")
	assert_eq(Run.snapshot()["years"], Run.years)


func test_marked_spare_stream() -> void:
	DB.override_def("machines/key_chest", "trial_base_survive", 100)
	var o := {}
	var m := Run.machines.build(&"key_chest", true)
	for i in 20:
		m.victims.append(_marked(&"medium"))
		o = Run.resolve.resolve(m)[0]
		m.victims.clear()
		if o["outcome"] == "spared":
			break
		Run.years = 0.0
		rec.call(&"clear")
	assert_eq(o["outcome"], "spared", "cap 95% – do skutku")
	assert_eq(Run.years, 0.0, "nic od razu")
	assert_eq(rec.call(&"count", "years_stream_started"), 1)
	var every := float(_b("victims.marked_spare_every_s"))
	var count := int(_b("victims.marked_spare_count"))
	var each := float(_b("victims.marked_spare_years_each"))
	GameAPI.advance(DB.balance.s_to_ticks(every) - 1)
	assert_eq(Run.years, 0.0)
	GameAPI.advance(1)
	assert_almost_eq(Run.years, each, 0.0001)
	Hourglass.push_pause(&"debug")
	GameAPI.advance(DB.balance.s_to_ticks(every) * 3)
	assert_almost_eq(Run.years, each, 0.0001, "pauza zatrzymuje strumien")
	Hourglass.pop_pause(&"debug")
	Run.sand_ticks += DB.balance.s_to_ticks(every * count)
	GameAPI.advance(DB.balance.s_to_ticks(every) * (count - 1))
	assert_almost_eq(Run.years, each * count, 0.0001)
	assert_eq(rec.call(&"of", "years_stream_ended")[0]["reason"], "done")
	GameAPI.advance(DB.balance.s_to_ticks(every) * 2)
	assert_almost_eq(Run.years, each * count, 0.0001, "bez wyplat po ostatniej racie")


func test_marked_trial_death_years_no_glass() -> void:
	DB.override_def("machines/key_chest", "trial_base_survive", 0)
	DB.balance.override("resolve.trial_survive_min", 0.0)
	var o := _resolve(&"key_chest", _marked())
	assert_eq(o["outcome"], "died")
	assert_almost_eq(Run.years, float(_b("victims.marked_trial_death_years")), 0.0001)
	assert_ne(o["trophy_kind"], "marked_hourglass")


## P-062 A (D83): Naznaczony w Pokucie = raty jak ocalenie w Probie (zrodlo marked_penance).
func test_marked_penance_stream_like_trial() -> void:
	var o := _resolve(&"glass_walk", _marked(&"light"))
	assert_eq(o["outcome"], "spared")
	assert_eq(Run.years, 0.0, "nic od razu")
	assert_eq(rec.call(&"count", "years_stream_started"), 1)
	var st: Dictionary = rec.call(&"of", "years_stream_started")[0]
	assert_eq(st["source"], "marked_penance")
	var every := float(_b("victims.marked_spare_every_s"))
	var count := int(_b("victims.marked_spare_count"))
	var each := float(_b("victims.marked_spare_years_each"))
	assert_eq(int(st["count"]), count)
	assert_almost_eq(float(st["amount"]), each, 0.0001)
	var mr: Dictionary = rec.call(&"of", "marked_resolved")[0]
	assert_eq(mr["outcome"], "spare")
	assert_eq(mr["family"], "penance")
	assert_true(bool(mr["stream"]))
	assert_almost_eq(float(mr["stream_years"]), each * count, 0.0001)
	Run.sand_ticks += DB.balance.s_to_ticks(every * (count + 2))
	GameAPI.advance(DB.balance.s_to_ticks(every) * count)
	assert_almost_eq(Run.years, each * count, 0.0001)
	assert_eq(rec.call(&"of", "years_changed")[0]["source"], "marked_penance")
	assert_almost_eq(float(_marked(&"light").to_json()["marked_years"]["penance"]), each * count, 0.0001,
		"tooltip: raty Pokuty")


## Dzwignia A/B: victims.marked_penance_spare false = dawne „Pokuta nic” (outcome lost).
func test_marked_penance_lever_off() -> void:
	DB.balance.override("victims.marked_penance_spare", false)
	var v := _marked(&"light")
	assert_almost_eq(float(v.to_json()["marked_years"]["penance"]), 0.0, 0.0001)
	var o := _resolve(&"glass_walk", v)
	assert_eq(o["outcome"], "spared")
	assert_eq(Run.years, 0.0)
	assert_eq(rec.call(&"count", "years_stream_started"), 0)
	assert_eq(rec.call(&"of", "marked_resolved")[0]["outcome"], "lost")


func test_marked_glass_only_verdict_tier2() -> void:
	_resolve(&"sand_cage", _marked())
	assert_eq(rec.call(&"count", "trophy_added"), 0, "tier I – bez Klepsydry (trophy_chance 0)")
	var o := _resolve(&"iron_maiden", _marked())
	assert_eq(o["trophy_kind"], "marked_hourglass")
	assert_eq(rec.call(&"of", "trophy_added")[0]["kind"], "marked_hourglass")
	assert_almost_eq(Run.years, 2.0 * float(_b("victims.marked_kill_years")), 0.0001, "lata za zabicie takze tu")


func test_marked_wrong_currency_years_no_trophy() -> void:
	var o := _resolve(&"iron_maiden", _marked(&"contrite"))
	assert_eq(o["reason"], "wrong_currency")
	assert_almost_eq(Run.years, float(_b("victims.marked_kill_years")), 0.0001)
	assert_eq(rec.call(&"count", "trophy_added"), 0)


func test_stream_lost_on_death() -> void:
	Run.years_sys.add_stream(1.0, 30.0, 6, &"marked_spare", 7)
	GameAPI.advance(DB.balance.s_to_ticks(30.0))
	assert_almost_eq(Run.years, 1.0, 0.0001)
	var summary := GameAPI.end_life(&"test")
	var p: Dictionary = rec.call(&"of", "years_stream_ended")[0]
	assert_eq(p["reason"], "death")
	assert_almost_eq(float(p["lost"]), 5.0, 0.0001)
	assert_almost_eq(float(summary["years_lost_streams"]), 5.0, 0.0001)
	assert_almost_eq(float(summary["years_collected"]), 1.0, 0.0001)
	GameAPI.start_life({"seed": 82})
	assert_eq(Run.years, 0.0)
	assert_true(Run.years_sys.streams.is_empty())


func test_pity_increments_and_resets() -> void:
	var vs := Run.victims
	vs.marked_since = 0
	var base := float(_b("victims.marked_base_pct")) / 100.0
	assert_almost_eq(vs.marked_chance(), base, 0.0001)
	DB.balance.override("victims.marked_base_pct", 0)
	DB.balance.override("victims.marked_pity_pp", 0)
	var v := Run.victims.make_victim(&"heavy", &"plain")
	vs.roll_marked(v)
	assert_false(v.marked)
	assert_eq(vs.marked_since, 1)
	DB.balance.override("victims.marked_pity_pp", 1)
	assert_almost_eq(vs.marked_chance(), 0.01, 0.0001, "+1 pp za ofiare bez")
	DB.balance.override("victims.marked_base_pct", 100)
	vs.roll_marked(v)
	assert_true(v.marked)
	assert_eq(vs.marked_since, 0)
	assert_almost_eq(Run.chute.to_json()["marked_pct"], 100.0, 0.001)


func test_rare_never_marked_and_no_pity() -> void:
	DB.balance.override("victims.marked_base_pct", 100)
	var v := Run.victims.make_victim(&"special_smith", &"plain")
	var since := Run.victims.marked_since
	Run.victims.roll_marked(v)
	assert_false(v.marked)
	assert_eq(Run.victims.marked_since, since)


func test_marked_stream_independent() -> void:
	# strumien marked nie przesuwa victims: te same Ciezary z innym marked_base_pct
	var a: Array = []
	for i in 50:
		a.append(Run.victims.roll_victim().weight_id)
	GameAPI.start_life({"seed": 81})
	DB.balance.override("victims.marked_base_pct", 50)
	var b: Array = []
	for i in 50:
		b.append(Run.victims.roll_victim().weight_id)
	assert_eq(a, b)
