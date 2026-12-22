extends GutTest
# Naznaczeni (M7 §12, O6, L2; M9 P-058 H): Wyrok +1 rok, Proba-przezycie +1 rok co 30 s × 2 (strumien przepada przy
# smierci), Proba-smierc +1 (ROBOCZE), Pokuta – te same raty (P-062 A; victims.marked_penance_spare false = nic),
# Klepsydra tylko z Wyroku tier II+ (zamiast zwyklego), pity rosnie i zeruje sie,
# rzadcy nie bywaja Naznaczeni, osobny strumien Rng "marked".

const Recorder := preload("res://tests/fixtures/event_recorder.gd")

var rec: RefCounted = null


func before_each() -> void:
	EventBus.disable_log()
	GameAPI.max_ticks = 0
	GameAPI.sim_mode = true
	Meta.reset()
	GameAPI.start_life({"seed": 81})
	rec = Recorder.new(["marked_resolved", "trophy_added"])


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


func test_marked_resolved_outcomes() -> void:
	_resolve(&"sand_cage", _marked())
	_resolve(&"glass_walk", _marked(&"light"))
	DB.override_def("machines/key_chest", "trial_base_survive", 0)
	DB.balance.override("resolve.trial_survive_min", 0.0)
	var o := _resolve(&"key_chest", _marked())
	assert_eq(o["outcome"], "died")
	assert_ne(o["trophy_kind"], "marked_hourglass", "Proba-smierc bez Klepsydry")
	var got: Array = rec.call(&"of", "marked_resolved").map(func(p: Dictionary) -> Array:
		return [p["outcome"], p["family"]])
	assert_eq(got, [["kill", "verdict"], ["spare", "penance"], ["kill", "trial"]])


func test_marked_glass_only_verdict_tier2() -> void:
	_resolve(&"sand_cage", _marked())
	assert_eq(rec.call(&"count", "trophy_added"), 0, "tier I – bez Klepsydry (trophy_chance 0)")
	var o := _resolve(&"iron_maiden", _marked())
	assert_eq(o["trophy_kind"], "marked_hourglass")
	assert_eq(rec.call(&"of", "trophy_added")[0]["kind"], "marked_hourglass")


func test_marked_wrong_currency_no_trophy() -> void:
	var o := _resolve(&"iron_maiden", _marked(&"contrite"))
	assert_eq(o["reason"], "wrong_currency")
	assert_eq(rec.call(&"count", "trophy_added"), 0)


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
