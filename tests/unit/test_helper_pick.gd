extends GutTest
# Wybor ofiary przez pomocnika (D205 – Z03, mechaniki/07 §2.4): DOWOLNA zwykla (nie rzadka), waluta zgodna z rodzina
# Maszyny, bez wyboru „najlepszej” (najstarsza, potem nizszy pierscien), idle+no_match gdy brak; fetch_s 0 (Q50,
# ROBOCZE) – ofiara wchodzi w tym samym ticku, Maszyna rusza bez przestoju; fetch_s > 0 (--override) – droga,
# pierwszenstwo gracza, rezerwacja; ta sama sciezka co gracz (by: helper). Test 10 min: Maszyna z pomocnikiem nie
# stoi pusta, gdy przy pierscieniu jest zwykla ofiara.

const Recorder := preload("res://tests/fixtures/event_recorder.gd")

var rec: RefCounted = null
var cage: MachineSystem.MachineInst = null
var kat: HelperSystem.HelperInst = null


func before_each() -> void:
	DB.balance.override("levels.waves.1.1", 0)  # poziom bez konca: bez Kajdan od fal i bez wygranej
	EventBus.disable_log()
	GameAPI.max_ticks = 0
	GameAPI.sim_mode = true
	Meta.reset()
	GameAPI.start_life({"seed": 65})
	rec = Recorder.new(["victim_placed", "helper_fetching", "helper_fetch_failed", "helper_state_changed"])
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


func _ring(k: int, weight: StringName, arrived: int = 0) -> VictimSystem.VictimInst:
	var v := Run.victims.make_victim(weight, &"plain")
	v.arrived_tick = arrived
	Run.chute.rings[k] = v
	return v


func _fetch_ticks() -> int:
	return DB.balance.s_to_ticks(float(DB.balance.get_value("helpers.fetch_s", 0)))


func test_fetch_s_zero_by_default() -> void:
	assert_eq(float(DB.balance.get_value("helpers.fetch_s", -1)), 0.0, "Q50 ROBOCZE: pomocnik stoi przy Maszynie")


func test_any_common_weight() -> void:
	var v := _ring(0, &"light")
	_ring(1, &"heavy")
	assert_eq(Run.helpers.pick_victim(kat, cage), v, "Kat bierze tez lekkich – bez filtra Ciezaru (D205)")


func test_no_best_pick_oldest_first() -> void:
	_ring(0, &"hardened", 50)
	var v := _ring(1, &"light", 10)
	assert_eq(Run.helpers.pick_victim(kat, cage), v, "najstarsza, nie najcenniejsza")


func test_same_age_lower_ring() -> void:
	var v := _ring(1, &"medium", 5)
	_ring(3, &"hardened", 5)
	assert_eq(Run.helpers.pick_victim(kat, cage), v)


func test_currency_must_fit_family() -> void:
	_ring(0, &"contrite")
	assert_null(Run.helpers.pick_victim(kat, cage), "Wyrok nie bierze ofiary tylko-Dusze (dalaby nic)")
	var v := _ring(1, &"hardened")
	assert_eq(Run.helpers.pick_victim(kat, cage), v)


func test_never_rare() -> void:
	_ring(0, &"innocent")
	assert_null(Run.helpers.pick_victim(kat, cage))


func test_waits_when_none() -> void:
	_ring(0, &"innocent")
	GameAPI.advance(1)
	assert_eq(kat.state, HelperSystem.IDLE, "autor 19.12.2026: bez stanu waiting – idle + reason")
	assert_eq(kat.reason, HelperSystem.REASON_NO_MATCH)
	var ch: Array = rec.call(&"of", "helper_state_changed")
	assert_eq(ch[ch.size() - 1]["reason"], "no_match")


func test_immediate_place_same_tick() -> void:
	var v := _ring(0, &"light")
	GameAPI.advance(1)
	var p: Array = rec.call(&"of", "victim_placed")
	assert_eq(p.size(), 1, "fetch_s 0 – ofiara w Maszynie w pierwszym ticku")
	assert_eq(int(p[0]["victim"]), v.id)
	assert_eq(p[0]["by"], "helper")
	assert_eq(p[0]["placed_by"], "helper")
	assert_eq(int(p[0]["helper"]), kat.id)
	assert_false(p[0].has("sin_match"), "Z09: brak dopasowania grzechu")
	assert_almost_eq(float(rec.call(&"of", "helper_fetching")[0]["fetch_s"]), 0.0, 0.0001)
	assert_eq(cage.state, MachineSystem.ACTIVE)
	assert_eq(kat.state, HelperSystem.IDLE)
	assert_eq(int(Run.profile.counts[&"automation"]), 1)


func test_next_victim_right_after_cycle() -> void:
	_ring(0, &"light")
	var second := _ring(1, &"medium", 1)
	GameAPI.advance(1)
	assert_eq(cage.state, MachineSystem.ACTIVE)
	# do konca pracy + przerwy Maszyny: w ticku powrotu do idle pomocnik od razu kladzie nastepna
	var guard := 0
	while cage.state != MachineSystem.IDLE and guard < DB.balance.s_to_ticks(120.0):
		GameAPI.advance(1)
		guard += 1
		if cage.victims.has(second):
			break
	assert_true(cage.victims.has(second), "Maszyna ruszyla z kolejna ofiara bez przestoju")
	assert_eq(cage.state, MachineSystem.ACTIVE)


func test_fetch_override_then_place_same_path() -> void:
	DB.balance.override("helpers.fetch_s", 2)
	var v := _ring(0, &"heavy")
	GameAPI.advance(1)
	assert_eq(kat.state, HelperSystem.FETCHING)
	assert_eq(Run.chute.ring_of(v.id), 0, "ofiara czeka przy pierscieniu w trakcie drogi")
	GameAPI.advance(_fetch_ticks())
	var p: Array = rec.call(&"of", "victim_placed")
	assert_eq(p.size(), 1)
	assert_eq(p[0]["by"], "helper")
	assert_eq(cage.state, MachineSystem.ACTIVE)


func test_player_priority_victim_taken_mid_fetch() -> void:
	DB.balance.override("helpers.fetch_s", 2)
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
	DB.balance.override("helpers.fetch_s", 2)
	var cage2 := Run.machines.build(&"sand_cage", true)
	var kat2 := Run.helpers.add(&"executioner", HelperSystem.ORIGIN_HIRE)
	Run.helpers.assign(kat2, cage2.id, false)
	_ring(0, &"heavy")
	GameAPI.advance(1)
	assert_eq(rec.call(&"count", "helper_fetching"), 1, "rezerwacja – drugi czeka")
	assert_eq(kat2.state, HelperSystem.IDLE)


func test_two_helpers_immediate_take_different_victims() -> void:
	var cage2 := Run.machines.build(&"sand_cage", true)
	var kat2 := Run.helpers.add(&"executioner", HelperSystem.ORIGIN_HIRE)
	Run.helpers.assign(kat2, cage2.id, false)
	_ring(0, &"heavy")
	_ring(1, &"light")
	GameAPI.advance(1)
	assert_eq(rec.call(&"count", "victim_placed"), 2)
	assert_eq(cage.state, MachineSystem.ACTIVE)
	assert_eq(cage2.state, MachineSystem.ACTIVE)


func test_helper_bonus_blood_in_own_machine() -> void:
	var v := Run.victims.make_victim(&"hardened", &"plain")
	var with := int(Run.resolve.preview(cage, v)["blood"])
	Run.helpers.unassign(kat, &"player")
	var without := int(Run.resolve.preview(cage, v)["blood"])
	assert_gt(with, without, "Kat +15% Krwi w swojej Maszynie")


## Z03 „Gotowe, gdy”: przez 10 minut gry Maszyna z pomocnikiem nie stoi pusta (idle), gdy przy pierscieniu jest
## zwykla ofiara pasujaca waluta. Fale z Zsypu (prawdziwe losowanie), Kat oplacany (Krew), piasek dosypywany.
func test_ten_minutes_no_idle_with_common_victim() -> void:
	var spowiednik := Run.helpers.add(&"confessor", HelperSystem.ORIGIN_HIRE)
	var chair := Run.machines.build(&"key_chest", true)
	Run.helpers.assign(spowiednik, chair.id, false)
	var machines: Array = [cage, chair]
	var total := DB.balance.s_to_ticks(600.0)
	var violations := 0
	var placed_before := Run.helpers.placed_total
	for t in total:
		if Run.sand_ticks < DB.balance.s_to_ticks(60.0):
			Hourglass.add_sand(DB.balance.s_to_ticks(120.0), &"debug")
		if Run.blood < 50:
			Run.earn(&"blood", 50, &"test")
		GameAPI.advance(1)
		assert_true(Run.is_alive)
		for m: MachineSystem.MachineInst in machines:
			if m.state != MachineSystem.IDLE:
				continue
			for x: Variant in Run.chute.waiting():
				var v := x as VictimSystem.VictimInst
				if v.is_rare:
					continue
				if (m.family == &"verdict" and v.only == &"souls") or (m.family == &"penance" and v.only == &"blood"):
					continue
				violations += 1
				break
	assert_eq(violations, 0, "Maszyna z pomocnikiem stala pusta przy zwyklej ofierze (ticki)")
	assert_gt(Run.helpers.placed_total - placed_before, 40, "pomocnicy pracowali przez 10 min")
