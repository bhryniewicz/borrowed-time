extends GutTest
# Wybor ofiary przez pomocnika (M6 §12, P6, mechaniki/07 §2.4): tylko pasujace Ciezary, nigdy rzadcy, najpierw
# grzech, potem wycena, potem najstarsza, WAITING gdy brak, pierwszenstwo gracza, ta sama sciezka (by: helper).

const Recorder := preload("res://tests/fixtures/event_recorder.gd")

var rec: RefCounted = null
var cage: MachineSystem.MachineInst = null
var kat: HelperSystem.HelperInst = null


func before_each() -> void:
	EventBus.disable_log()
	GameAPI.max_ticks = 0
	GameAPI.sim_mode = true
	Meta.reset()
	GameAPI.start_life({"seed": 65})
	rec = Recorder.new(["victim_placed", "helper_fetching", "helper_fetch_failed", "helper_waiting"])
	Run.machines.dismantle(Run.machines.instances[0].id)
	cage = Run.machines.build(&"sand_cage", true)
	kat = Run.helpers.add(&"executioner", HelperSystem.ORIGIN_HIRE)
	Run.helpers.assign(kat, cage.id, false)
	_clear_rings()


func after_each() -> void:
	rec.call(&"stop")
	GameAPI.end_life(&"test")
	DB.reset_overrides()


func _clear_rings() -> void:
	for k in Run.chute.rings.size():
		Run.chute.rings[k] = null
	Run.chute.gutter.clear()


func _ring(k: int, weight: StringName, sin_id: StringName = &"greed", arrived: int = 0) -> VictimSystem.VictimInst:
	var v := Run.victims.make_victim(weight, sin_id, &"plain")
	v.arrived_tick = arrived
	Run.chute.rings[k] = v
	return v


func _fetch_ticks() -> int:
	return DB.balance.s_to_ticks(float(DB.balance.get_value("helpers.fetch_s", 0)))


func test_picks_matching_weight_only() -> void:
	_ring(0, &"light")
	var v := _ring(1, &"heavy")
	assert_eq(Run.helpers.pick_victim(kat, cage), v)


func test_picks_hardened_not_contrite() -> void:
	_ring(0, &"contrite")
	var v := _ring(1, &"hardened")
	assert_eq(Run.helpers.pick_victim(kat, cage), v, "Kat bierze Zatwardzialych (ROBOCZE), nie Skruszonych")


func test_never_rare() -> void:
	_ring(0, &"innocent")
	assert_null(Run.helpers.pick_victim(kat, cage))


func test_prefers_sin_match() -> void:
	var def := DB.machine(&"sand_cage") as MachineDef
	def.tags = [&"sin"] as Array[StringName]
	def.sin_id = &"wrath"
	_ring(0, &"heavy", &"greed")
	var v := _ring(1, &"medium", &"wrath")
	assert_eq(Run.helpers.pick_victim(kat, cage), v, "najpierw pasujacy grzech (nawet nizsza wycena)")


func test_then_highest_valuation() -> void:
	_ring(0, &"medium")
	var v := _ring(1, &"hardened")
	assert_eq(Run.helpers.pick_victim(kat, cage), v, "Zatwardzialy 20 Krwi > Sredni 10")


func test_then_oldest() -> void:
	_ring(0, &"heavy", &"greed", 50)
	var v := _ring(1, &"heavy", &"greed", 10)
	assert_eq(Run.helpers.pick_victim(kat, cage), v)


func test_waits_when_none() -> void:
	_ring(0, &"light")
	GameAPI.advance(1)
	assert_eq(kat.state, HelperSystem.WAITING)
	assert_eq(kat.reason, HelperSystem.REASON_NO_MATCH)
	assert_eq(rec.call(&"of", "helper_waiting")[0]["reason"], "no_match")


func test_fetch_then_place_same_path() -> void:
	var v := _ring(0, &"heavy")
	GameAPI.advance(1)
	assert_eq(kat.state, HelperSystem.FETCHING)
	assert_eq(Run.chute.ring_of(v.id), 0, "ofiara czeka przy pierscieniu w trakcie drogi")
	GameAPI.advance(_fetch_ticks())
	var p: Array = rec.call(&"of", "victim_placed")
	assert_eq(p.size(), 1)
	assert_eq(p[0]["by"], "helper")
	assert_eq(p[0]["placed_by"], "helper")
	assert_eq(int(p[0]["helper"]), kat.id)
	assert_eq(cage.state, MachineSystem.ACTIVE)
	assert_eq(int(Run.profile.counts[&"automation"]), 1)


func test_player_priority_victim_taken_mid_fetch() -> void:
	var v := _ring(0, &"heavy")
	GameAPI.advance(1)
	assert_eq(kat.fetch_victim, v.id)
	var key_chest := Run.machines.build(&"key_chest", true)
	assert_true(bool(GameAPI.decide({"id": "place_victim", "params": {"victim": v.id, "machine": key_chest.id}})["ok"]),
		"gracz zabiera ofiare w trakcie drogi pomocnika")
	GameAPI.advance(_fetch_ticks())
	assert_eq(rec.call(&"of", "helper_fetch_failed")[0]["reason"], "taken")
	assert_eq(rec.call(&"count", "victim_placed"), 1, "tylko gracz polozyl")


func test_two_helpers_do_not_share_victim() -> void:
	var cage2 := Run.machines.build(&"sand_cage", true)
	var kat2 := Run.helpers.add(&"executioner", HelperSystem.ORIGIN_HIRE)
	Run.helpers.assign(kat2, cage2.id, false)
	_ring(0, &"heavy")
	GameAPI.advance(1)
	assert_eq(rec.call(&"count", "helper_fetching"), 1, "rezerwacja – drugi czeka")
	assert_eq(kat2.state, HelperSystem.WAITING)


func test_helper_bonus_blood_in_own_machine() -> void:
	var v := Run.victims.make_victim(&"hardened", &"greed", &"plain")
	var with := int(Run.resolve.preview(cage, v)["blood"])
	Run.helpers.unassign(kat, &"player")
	var without := int(Run.resolve.preview(cage, v)["blood"])
	assert_gt(with, without, "Kat +15% Krwi w swojej Maszynie")
