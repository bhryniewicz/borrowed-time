extends GutTest
# Rzadcy (M7 §12, O5, P2, P5, K1): Szczegolni 30/30, −15 pkt w Probie, ×2 czasu pracy, Niewinny ×1,5,
# zabity Szczegolny = zawsze specjalne Trofeum, Szczegolny nie do rekrutacji, pomocnik pomija rzadkich,

const Recorder := preload("res://tests/fixtures/event_recorder.gd")
const SPECIALS := {
	&"special_clockmaker": &"clock", &"special_smith": &"hammer", &"special_usurer": &"purse",
	&"special_gambler": &"deck", &"special_priest": &"rosary",
}

var rec: RefCounted = null


func before_each() -> void:
	EventBus.disable_log()
	GameAPI.max_ticks = 0
	GameAPI.sim_mode = true
	Meta.reset()
	GameAPI.start_life({"seed": 74})
	rec = Recorder.new(["victim_died", "trophy_added", "trophy_dropped", "survivor_appeared"])


func after_each() -> void:
	rec.call(&"stop")
	GameAPI.end_life(&"test")
	DB.reset_overrides()


func _v(weight: StringName) -> VictimSystem.VictimInst:
	return Run.victims.make_victim(weight, &"plain")


func test_special_valuation_30_30() -> void:
	for id: StringName in SPECIALS:
		var v := _v(id)
		assert_eq(v.blood, 30, String(id))
		assert_eq(v.souls, 30, String(id))
		assert_true(v.is_rare)
		assert_eq(v.rare_kind(), &"special")
		assert_eq(v.to_json()["rare_kind"], "special")


func test_special_trial_minus_15() -> void:
	var m := Run.machines.build(&"key_chest", true)
	var base := Run.resolve.trial_chance(m, _v(&"medium"))
	var sp := Run.resolve.trial_chance(m, _v(&"special_gambler"))
	assert_almost_eq(base - sp, 0.15, 0.0001)
	var a: Array = GameAPI.available_actions().filter(func(x: Dictionary) -> bool: return x["id"] == &"place_victim")
	assert_false(a.is_empty())


func test_special_work_x2() -> void:
	var m := Run.machines.build(&"sand_cage", true)
	var v := _v(&"special_smith")
	Run.chute.rings[0] = v
	Run.machines.place_from_ring(m, v.id, MachineSystem.PLACED_BY_PLAYER)
	var def := DB.machine(&"sand_cage") as MachineDef
	assert_eq(m.work_total_ticks, DB.balance.s_to_ticks(def.work_time_s * 2.0))


func test_innocent_x1_5() -> void:
	var v := _v(&"innocent")
	assert_almost_eq(v.work_time_mult, 1.5, 0.0001)
	assert_eq(v.rare_kind(), &"innocent")


func test_special_always_special_trophy() -> void:
	var m := Run.machines.build(&"sand_cage", true)
	for id: StringName in SPECIALS:
		m.victims.append(_v(id))
		Run.resolve.resolve(m)
		m.victims.clear()
	var kinds: Array = rec.call(&"of", "trophy_added").map(func(p: Dictionary) -> String: return str(p["kind"]))
	assert_eq(kinds, SPECIALS.values().map(func(k: StringName) -> String: return String(k)))
	for p: Dictionary in rec.call(&"of", "trophy_added"):
		assert_true(bool(p["special"]))
	assert_eq(Run.trophies_pending, SPECIALS.size())


func test_special_trial_death_special_trophy() -> void:
	DB.override_def("machines/key_chest", "trial_base_survive", 0)
	DB.balance.override("resolve.trial_survive_min", 0.0)
	var m := Run.machines.build(&"key_chest", true)
	m.victims.append(_v(&"special_usurer"))
	var o: Dictionary = Run.resolve.resolve(m)[0]
	assert_eq(o["outcome"], "died")
	assert_eq(o["trophy_kind"], "purse")


func test_special_not_recruitable() -> void:
	var m := Run.machines.build(&"glass_walk", true)
	m.victims.append(_v(&"special_priest"))
	Run.resolve.resolve(m)
	var s := Run.survivors.cards[0]
	assert_eq(s.kind, SurvivorSystem.KIND_SPECIAL)
	for a in GameAPI.available_actions():
		if a["id"] == &"survivor_recruit" and int(a["params"]["survivor"]) == s.id:
			assert_false(bool(a["enabled"]))
			assert_eq(a["why_disabled"], SurvivorSystem.WHY_CANT_RECRUIT)


func test_helpers_skip_rare() -> void:
	var m := Run.machines.instances[0]
	var h := Run.helpers.add(&"executioner", HelperSystem.ORIGIN_RECRUIT)
	Run.helpers.assign(h, m.id, false)
	for k in Run.chute.rings.size():
		Run.chute.rings[k] = null
	Run.chute.rings[0] = _v(&"special_smith")
	Run.chute.rings[1] = _v(&"innocent")
	assert_null(Run.helpers.pick_victim(h, m), "pomocnik nie bierze rzadkich (O5)")
	Run.chute.rings[2] = _v(&"heavy")
	assert_eq(Run.helpers.pick_victim(h, m).weight_id, &"heavy")


func _advance_s(s: float) -> void:
	GameAPI.advance(DB.balance.s_to_ticks(s))
