extends GutTest
# Chor (M6 §12, P2, D10): +5 Dusz / 20 s, Niewinny +15, miejsca 3 → 7 (50/100/150/200), rekrutacja z Choru
# (piasek i miejsce), osobne miejsce Szczegolnego (efekty z data/choir_specials.json).

const Recorder := preload("res://tests/fixtures/event_recorder.gd")

var rec: RefCounted = null


func before_each() -> void:
	EventBus.disable_log()
	GameAPI.max_ticks = 0
	GameAPI.sim_mode = true
	DB.balance.override("survivors.choir_enabled", true)  # 21.12.2026: Chor wylaczony w danych
	Meta.reset()
	GameAPI.start_life({"seed": 62})
	rec = Recorder.new(["choir_income", "choir_seat_bought", "choir_left"])


func after_each() -> void:
	rec.call(&"stop")
	GameAPI.end_life(&"test")
	DB.reset_overrides()


func _b(path: String) -> Variant:
	return DB.balance.get_value(path, null)


func _join(weight: StringName = &"medium") -> SurvivorSystem.SurvivorInst:
	var s := Run.survivors.on_survivor(Run.machines.instances[0], Run.victims.make_victim(weight, &"plain"))
	Run.survivors.decide(s.id, SurvivorSystem.CHOICE_CHOIR)
	return s


func _pay_once() -> int:
	var souls := Run.souls
	Run.survivors.choir_ticks = DB.balance.s_to_ticks(float(_b("survivors.choir_every_s"))) - 1
	GameAPI.advance(1)
	return Run.souls - souls


func test_income_5_per_20s() -> void:
	_join()
	_join()
	assert_eq(_pay_once(), 2 * int(_b("survivors.choir_income")))
	GameAPI.advance(DB.balance.s_to_ticks(float(_b("survivors.choir_every_s"))) - 1)
	assert_eq(rec.call(&"count", "choir_income"), 1, "nastepna wyplata dopiero po 20 s")


func test_innocent_15() -> void:
	_join(&"innocent")
	assert_eq(_pay_once(), int(_b("survivors.choir_income_innocent")), "D10: +15 / 20 s")


func test_empty_choir_pays_nothing() -> void:
	assert_eq(_pay_once(), 0)
	assert_eq(rec.call(&"count", "choir_income"), 0)


func test_seats_start_3_buy_to_7() -> void:
	assert_eq(Run.survivors.seats(), int(_b("survivors.choir_slots_start")))
	Run.souls = 100000
	var costs: Array = _b("survivors.choir_seat_costs")
	for c: Variant in costs:
		var a: Dictionary = _act(&"choir_buy_seat")
		assert_eq(int(a["cost"]["souls"]), int(c), "SEAT %d SOULS" % int(c))
		assert_true(bool(GameAPI.decide({"id": "choir_buy_seat", "params": {}})["ok"]))
	assert_eq(Run.survivors.seats(), int(_b("survivors.choir_slots_max")))
	var last: Dictionary = _act(&"choir_buy_seat")
	assert_eq(last["why_disabled"], SurvivorSystem.WHY_MAX_SEATS)


func test_seat_costs_need_souls() -> void:
	Run.souls = 0
	var a: Dictionary = _act(&"choir_buy_seat")
	assert_eq(a["why_disabled"], SurvivorSystem.WHY_NO_SOULS)


func test_choir_slots_add_stat() -> void:
	Run.effects.add_mod(&"choir_slots_add", &"add", 1, &"card:warm_choir")
	assert_eq(Run.survivors.seats(), int(_b("survivors.choir_slots_start")) + 1, "Cieply Chor +1 (M8)")


func test_recruit_from_choir_costs_sand_and_slot() -> void:
	var s := _join()
	var sand := Run.sand_ticks
	var r := GameAPI.decide({"id": "choir_recruit", "params": {"member": s.id, "class": "executioner"}})
	assert_true(bool(r["ok"]))
	assert_eq(Run.sand_ticks, sand - DB.balance.s_to_ticks(Run.helpers.recruit_cost_s()))
	assert_eq(Run.survivors.choir.size(), 0, "przestaje dawac Dusze")
	assert_eq(rec.call(&"of", "choir_left")[0]["reason"], "recruited")
	assert_eq(Run.helpers.list.size(), 1)
	# Feedback 14.11.2026: bez limitu miejsc – jedyna Maszyna zajeta → no_free_machine (Kat).
	var t := _join()
	var a: Dictionary = GameAPI.available_actions().filter(func(x: Dictionary) -> bool:
		return x["id"] == &"choir_recruit" and int(x["params"]["member"]) == t.id \
			and str(x["params"]["class"]) == "executioner")[0]
	assert_eq(a["why_disabled"], HelperSystem.WHY_NO_FREE_MACHINE)
	# Dawny limit (helpers.slots_block) → helpers_full.
	DB.balance.override("helpers.slots_block", true)
	Run.effects.add_mod(&"helper_slots_start", &"add", -1, &"sacrifice:hand")
	a = GameAPI.available_actions().filter(func(x: Dictionary) -> bool:
		return x["id"] == &"choir_recruit" and int(x["params"]["member"]) == t.id)[0]
	assert_eq(a["why_disabled"], HelperSystem.WHY_HELPERS_FULL)


func test_special_seat_separate() -> void:
	for i in Run.survivors.seats():
		_join()
	var s := Run.survivors.on_survivor(Run.machines.instances[0], Run.victims.make_victim(&"medium", &"plain"))
	s.kind = SurvivorSystem.KIND_SPECIAL
	s.special = &"gambler"
	assert_true(bool(Run.survivors.can_choir(s)["ok"]), "miejsce Szczegolnego osobno od pelnych law")
	var before := Run.effects.stat(&"trial_survive_add")
	Run.survivors.decide(s.id, SurvivorSystem.CHOICE_CHOIR)
	assert_eq(Run.survivors.special_member, s)
	assert_eq(Run.effects.stat(&"trial_survive_add"), before + 5.0, "Hazardzista +5 pkt (dane M7)")
	assert_eq(_pay_once(), Run.survivors.seats() * int(_b("survivors.choir_income")), "Szczegolny nie daje Dusz")
	var s2 := Run.survivors.on_survivor(Run.machines.instances[0], Run.victims.make_victim(&"medium", &"plain"))
	s2.kind = SurvivorSystem.KIND_SPECIAL
	assert_eq(Run.survivors.can_choir(s2)["why"], SurvivorSystem.WHY_SPECIAL_FULL)


func test_special_periodic_effect() -> void:
	var s := Run.survivors.on_survivor(Run.machines.instances[0], Run.victims.make_victim(&"medium", &"plain"))
	s.kind = SurvivorSystem.KIND_SPECIAL
	s.special = &"smith"
	Run.survivors.decide(s.id, SurvivorSystem.CHOICE_CHOIR)
	var scrap := Run.scrap
	GameAPI.advance(DB.balance.s_to_ticks(120.0))
	assert_eq(Run.scrap - scrap, 5, "Kowal: 5 Zlomu co 2 min")


func test_income_not_in_pause() -> void:
	_join()
	Hourglass.push_pause(&"debug")
	var souls := Run.souls
	GameAPI.advance(DB.balance.s_to_ticks(60.0))
	assert_eq(Run.souls, souls, "C1: Chor nie placi w pauzie")
	Hourglass.pop_pause(&"debug")


func _act(id: StringName) -> Dictionary:
	return GameAPI.available_actions().filter(func(x: Dictionary) -> bool: return x["id"] == id)[0]
