extends GutTest
# HelperSystem (M6 §12, P4–P7, D16, Z5, Z6): miejsca 2 (+Third Hand, −Dlon), rekrutacja 0:15 × mult, najem 100 ×1,5
# (licznik wspolny), przypisanie tylko do pasujacej rodziny, jeden pomocnik na Maszyne, utrzymanie Kata 5 Krwi /
# 30 s, UNPAID stoi, utrzymanie Spowiednika (piasek), dismiss, One Stays, Pact of the Flock, Steady Hand.

const Recorder := preload("res://tests/fixtures/event_recorder.gd")

var rec: RefCounted = null


func before_each() -> void:
	EventBus.disable_log()
	GameAPI.max_ticks = 0
	GameAPI.sim_mode = true
	Meta.reset()
	GameAPI.start_life({"seed": 64})
	rec = Recorder.new(["helper_added", "helper_assigned", "helper_upkeep", "helper_hired",
		"helper_state_changed"])


func after_each() -> void:
	rec.call(&"stop")
	GameAPI.end_life(&"test")
	DB.reset_overrides()
	Meta.reset()


func _b(path: String) -> Variant:
	return DB.balance.get_value(path, null)


## Dawny limit miejsc M6 (feedback 14.11.2026: domyslnie bez limitu – test_feedback_14_11).
func _legacy_slots() -> void:
	DB.balance.override("helpers.slots_block", true)
	DB.balance.override("helpers.require_free_machine", false)


func _sand_cage() -> MachineSystem.MachineInst:
	return Run.machines.build(&"sand_cage", true)


func _recruit(cls: String) -> HelperSystem.HelperInst:
	var s := Run.survivors.on_survivor(Run.machines.instances[0], Run.victims.make_victim(&"medium", &"plain"))
	GameAPI.decide({"id": "survivor_recruit", "params": {"survivor": s.id, "class": cls}})
	return Run.helpers.list.back()


func test_slots_2_plus_third_hand_minus_hand() -> void:
	assert_eq(Run.helpers.slots(), int(_b("helpers.slots_start")))
	Run.effects.add_mod(&"helper_slots_start", &"add", 1, &"perk:third_hand")
	assert_eq(Run.helpers.slots(), 3)
	Run.effects.add_mod(&"helper_slots_start", &"add", -1, &"sacrifice:hand")
	assert_eq(Run.helpers.slots(), 2)


func test_hand_blocks_only_new() -> void:
	_legacy_slots()
	_recruit("confessor")
	_recruit("executioner")
	Run.effects.add_mod(&"helper_slots_start", &"add", -1, &"sacrifice:hand")
	GameAPI.advance(10)
	assert_eq(Run.helpers.list.size(), 2, "Dlon: nikt nie znika")
	assert_eq(Run.helpers.can_recruit()["why"], HelperSystem.WHY_HELPERS_FULL)


func test_recruit_cost_15s_times_mult() -> void:
	assert_almost_eq(Run.helpers.recruit_cost_s(), float(_b("helpers.recruit_cost_s")), 0.001)
	Run.effects.add_mod(&"recruit_cost_mult", &"mult", 0.8, &"perk:quick_recruit")
	assert_almost_eq(Run.helpers.recruit_cost_s(), 12.0, 0.001, "Quick Recruit 0:12")
	Run.effects.add_mod(&"recruit_cost_mult", &"mult", 0.0, &"choir:priest")
	assert_eq(Run.helpers.recruit_cost_s(), 0.0, "Kaplan – FREE (D89)")
	Run.sand_ticks = 0
	assert_true(bool(Run.helpers.can_recruit()["ok"]), "0 piasku przy darmowej rekrutacji")


func test_recruit_no_sand() -> void:
	Run.sand_ticks = DB.balance.s_to_ticks(10.0)
	assert_eq(Run.helpers.can_recruit()["why"], HelperSystem.WHY_NO_SAND)


func test_hire_growth_1_5_shared() -> void:
	_legacy_slots()
	Run.blood = 10000
	Run.souls = 10000
	Run.effects.add_mod(&"helper_slots_start", &"add", 2, &"perk:test")
	var prices: Array = []
	for item: String in ["hire_executioner", "hire_confessor", "hire_executioner"]:
		prices.append(Run.counter.price(StringName(item)))
		assert_true(bool(GameAPI.decide({"id": "buy_counter", "params": {"item": item}})["ok"]), item)
	assert_eq(prices, [100, 150, 225], "100 → 150 → 225 (licznik wspolny – ROBOCZE)")
	assert_eq(Run.helpers.hires, 3)
	assert_eq(rec.call(&"of", "helper_hired")[1]["class"], "confessor")


func test_hire_needs_slot() -> void:
	_legacy_slots()
	Run.blood = 10000
	_recruit("confessor")
	_recruit("executioner")
	var a: Dictionary = GameAPI.available_actions().filter(func(x: Dictionary) -> bool:
		return x["id"] == &"buy_counter" and x["params"]["item"] == "hire_executioner")[0]
	assert_eq(a["why_disabled"], CounterSystem.WHY_HELPERS_FULL)


func test_auto_assign_single_matching() -> void:
	var h := _recruit("confessor")
	assert_eq(h.machine, Run.machines.instances[0].id, "jedna pasujaca (Proba) → auto-assign")
	assert_true(bool(rec.call(&"of", "helper_assigned")[0]["auto"]))


func test_assign_only_matching_family() -> void:
	var cage := _sand_cage()
	var h := _recruit("confessor")
	var a: Dictionary = GameAPI.available_actions().filter(func(x: Dictionary) -> bool:
		return x["id"] == &"helper_assign" and int(x["params"]["machine"]) == cage.id)[0]
	assert_eq(a["why_disabled"], HelperSystem.WHY_WRONG_FAMILY, "Spowiednik przy Wyroku – niemozliwe")
	assert_eq(h.machine, Run.machines.instances[0].id)


func test_one_helper_per_machine() -> void:
	var cage := _sand_cage()
	var e := _recruit("executioner")
	assert_eq(e.machine, -1, "dwie pasujace Maszyny – bez auto-assign")
	assert_true(bool(GameAPI.decide({"id": "helper_assign", "params": {"helper": e.id, "machine": cage.id}})["ok"]))
	var e2 := _recruit("executioner")
	assert_eq(e2.machine, Run.machines.instances[0].id, "jedyna wolna pasujaca")
	assert_eq(Run.helpers.can_assign(e2, cage.id)["why"], HelperSystem.WHY_MACHINE_TAKEN)


func test_recruit_with_machine_param() -> void:
	var cage := _sand_cage()
	var s := Run.survivors.on_survivor(Run.machines.instances[0], Run.victims.make_victim(&"medium", &"plain"))
	GameAPI.decide({"id": "survivor_recruit", "params": {"survivor": s.id, "class": "executioner", "machine": cage.id}})
	assert_eq(Run.helpers.list[0].machine, cage.id, "wskazana Maszyna")


func test_upkeep_blood_5_per_30s() -> void:
	_sand_cage()
	var e := _recruit("executioner")
	assert_eq(e.machine, -1, "nieprzypisany tez placi (07 §2.5)")
	Run.blood = 100
	GameAPI.advance(DB.balance.s_to_ticks(float(_b("helpers.upkeep_every_s"))))
	assert_eq(Run.blood, 100 - int(_b("helpers.executioner_upkeep_blood")))
	assert_true(bool(rec.call(&"of", "helper_upkeep")[0]["paid"]))


## M9 (P-059 A): stat helper_upkeep_mult_<klasa> – Kajdany Gluchy Kat / Slepy Spowiednik ×2 utrzymania.
func test_upkeep_mult_stat_per_class() -> void:
	_sand_cage()
	var e := _recruit("executioner")
	Run.effects.add_mod(&"helper_upkeep_mult_executioner", &"mult", 2.0, &"shackle:deaf_executioner")
	Run.blood = 100
	GameAPI.advance(DB.balance.s_to_ticks(float(_b("helpers.upkeep_every_s"))))
	var each := int(_b("helpers.executioner_upkeep_blood"))
	assert_eq(Run.blood, 100 - 2 * each)
	assert_almost_eq(float(rec.call(&"of", "helper_upkeep")[0]["amount"]), 2.0 * each, 0.0001)
	assert_almost_eq(float(Run.helpers.helper_json(e)["upkeep"]["amount"]), 2.0 * each, 0.0001,
		"snapshot = to, co zaplaci")
	var c := HelperSystem.def_of(&"confessor")
	Run.effects.add_mod(&"helper_upkeep_mult_confessor", &"mult", 2.0, &"shackle:blind_confessor")
	assert_almost_eq(Run.helpers.upkeep_amount(c), 2.0 * float(_b("helpers.confessor_upkeep_sand_s")), 0.0001)
	Run.effects.remove_source(&"shackle:blind_confessor")
	assert_almost_eq(Run.helpers.upkeep_amount(c), float(_b("helpers.confessor_upkeep_sand_s")), 0.0001)


func test_unpaid_blocks() -> void:
	var cage := _sand_cage()
	var e := _recruit("executioner")
	Run.helpers.assign(e, cage.id, false)
	DB.balance.override("helpers.executioner_upkeep_blood", 1000000)
	GameAPI.advance(DB.balance.s_to_ticks(float(_b("helpers.upkeep_every_s"))))
	assert_true(e.unpaid)
	assert_eq(e.state, HelperSystem.IDLE)
	assert_eq(e.reason, HelperSystem.REASON_UNPAID)
	var unpaid_ev: Array = rec.call(&"of", "helper_state_changed").filter(func(p: Dictionary) -> bool:
		return p["reason"] == "unpaid")
	assert_eq(unpaid_ev.size(), 1, "samouczek FIRST_UNPAID: helper_state_changed {reason: unpaid}")
	assert_eq(Run.resolve.helper_pts(cage), 0.0, "UNPAID – premie nie dzialaja")
	DB.balance.override("helpers.executioner_upkeep_blood", 5)
	Run.blood = 50
	GameAPI.advance(DB.balance.s_to_ticks(float(_b("helpers.upkeep_every_s"))))
	assert_false(e.unpaid, "zdjete przy nastepnym udanym pobraniu")


func test_confessor_upkeep_sand() -> void:
	var h := _recruit("confessor")
	if h.machine >= 0:
		Run.helpers.unassign(h, &"player")  # bez pracy (zabojstwa w Probie dodaja piasek) – sam pomiar utrzymania
	var sand := Run.sand_ticks
	var every := DB.balance.s_to_ticks(float(_b("helpers.upkeep_every_s")))
	GameAPI.advance(every)
	var drain := sand - Run.sand_ticks
	assert_almost_eq(DB.balance.ticks_to_s(drain), float(every) * DB.balance.tick_seconds
		+ float(_b("helpers.confessor_upkeep_sand_s")), 0.2, "odplyw + 3 s utrzymania")


func test_dismiss_frees_slot() -> void:
	_legacy_slots()
	var h := _recruit("confessor")
	_recruit("executioner")
	assert_false(Run.helpers.can_add())
	assert_true(bool(GameAPI.decide({"id": "helper_dismiss", "params": {"helper": h.id}})["ok"]))
	assert_true(Run.helpers.can_add())


func test_unassign() -> void:
	var h := _recruit("confessor")
	assert_true(bool(GameAPI.decide({"id": "helper_unassign", "params": {"helper": h.id}})["ok"]))
	assert_eq(h.machine, -1)
	GameAPI.advance(1)
	assert_eq(h.state, HelperSystem.UNASSIGNED)


## HELPER SPEED dziala na fetch_s > 0 (od D205/Q50 baza 0 – tylko --override); test na 2 s.
func test_steady_hand_fetch() -> void:
	DB.balance.override("helpers.fetch_s", 2)
	Run.effects.add_mod(&"helper_speed_mult", &"mult", 1.1, &"perk:steady_hand")
	assert_almost_eq(DB.balance.ticks_to_s(Run.helpers.fetch_ticks(&"confessor")), 2.0 / 1.1, 0.05,
		"Steady Hand: 2 s / 1,1 ≈ 1,8 s")
	DB.balance.override("helpers.fetch_s", 0)
	assert_eq(Run.helpers.fetch_ticks(&"confessor"), 0, "D205: fetch_s 0 – od razu, mnoznik bez znaczenia")


func test_one_stays_carries() -> void:
	GameAPI.end_life(&"test")
	Meta.perks_owned = [&"one_stays"]
	GameAPI.start_life({"seed": 64})
	_recruit("executioner")
	var s := GameAPI.end_life(&"test")
	preload("res://tests/fixtures/flow.gd").skip_unlocks()
	assert_true(bool(s["carry_choice_needed"]))
	assert_eq(s["carry_options"], ["executioner"])
	assert_eq(Meta.carried_helper, &"executioner", "domyslnie najstarszy pomocnik")
	var carry := GameAPI.available_actions().filter(func(x: Dictionary) -> bool: return x["id"] == &"carry_helper")
	assert_eq(carry.size(), 1)
	assert_eq(carry[0]["why_disabled"], GameAPI.WHY_CHOSEN)
	GameAPI.start_life({"seed": 65})
	assert_eq(Run.helpers.list.size(), 1, "start nastepnego zycia z pomocnikiem")
	assert_eq(Run.helpers.list[0].def_id, &"executioner")
	assert_eq(Run.helpers.list[0].machine, -1, "bez Maszyny (UNASSIGNED)")
	assert_eq(Meta.carried_helper, &"", "zuzyty")


func test_no_carry_without_perk() -> void:
	_recruit("executioner")
	var s := GameAPI.end_life(&"test")
	assert_false(bool(s["carry_choice_needed"]))
	assert_eq(Meta.carried_helper, &"")


func test_flock_starts_with_helper() -> void:
	GameAPI.end_life(&"test")
	Meta.perks_owned = [&"pact_of_the_flock"]
	GameAPI.start_life({"seed": 64})
	assert_eq(Run.helpers.list.size(), 1)
	var h: HelperSystem.HelperInst = Run.helpers.list[0]
	assert_eq(h.def_id, &"confessor", "Maszyna startowa Proba → Spowiednik (ROBOCZE)")
	assert_eq(h.machine, Run.machines.instances[0].id)
	assert_eq(h.origin, HelperSystem.ORIGIN_PERK)
	assert_almost_eq(Run.effects.stat(&"survivor_chance_mult"), 1.5, 0.001, "Ocalony ×1,5")
	GameAPI.end_life(&"test")
	Meta.perk_choices["pact_of_the_flock"] = "executioner"
	GameAPI.start_life({"seed": 64})
	assert_eq(Run.helpers.list[0].def_id, &"executioner", "wybor klasy (choose_perk_option)")


func test_flock_option_actions() -> void:
	GameAPI.end_life(&"test")
	Meta.perks_owned = [&"pact_of_the_flock"]
	var opts := GameAPI.available_actions().filter(func(x: Dictionary) -> bool:
		return x["id"] == &"choose_perk_option" and x["params"]["perk"] == "pact_of_the_flock")
	assert_eq(opts.map(func(x: Dictionary) -> String: return x["params"]["option"]), ["executioner", "confessor"])


func test_actions_disabled_not_available() -> void:
	var r := GameAPI.decide({"id": "helper_dismiss", "params": {"helper": 999}})
	assert_eq(r["reason"], "not_available")
	var r2 := GameAPI.decide({"id": "survivor_choir", "params": {"survivor": 999}})
	assert_eq(r2["reason"], "not_available")


## D240 (perki specjalne): Quick Recruit = FIRST HIRE FREE – stat hire_free_first +N z danych perka. Pierwsza
## rekrutacja w zyciu za 0:00 (koszt w akcji = koszt w kodzie, F9), kolejna – pelna cena helpers.recruit_cost_s.
func test_quick_recruit_perk_cost_from_data() -> void:
	GameAPI.end_life(&"test")
	Meta.perks_owned.assign([&"quick_recruit"])
	GameAPI.start_life({"seed": 64})
	var perk: PerkDef = DB.perk(&"quick_recruit")
	var n := 0
	for e: Dictionary in perk.effects:
		if String(e.get("stat", "")) == "hire_free_first":
			n += int(e["value"])
	assert_gt(n, 0, "perk daje darmowe najmy")
	assert_eq(Run.helpers.free_hires_left(), n)
	assert_almost_eq(Run.helpers.recruit_cost_s(), 0.0, 0.001, "pierwsza rekrutacja za 0")
	var full := float(_b("helpers.recruit_cost_s")) * Run.effects.stat(&"recruit_cost_mult")
	for k in n:
		var s := Run.survivors.on_survivor(Run.machines.instances[0], Run.victims.make_victim(&"medium", &"plain"))
		var act := GameAPI.available_actions().filter(func(a: Dictionary) -> bool:
			return a["id"] == &"survivor_recruit" and int(a["params"]["survivor"]) == s.id)
		assert_false(act.is_empty())
		assert_almost_eq(float(act[0]["cost"].get("sand_s", -1.0)), 0.0, 0.001, "koszt w akcji = koszt w kodzie (F9)")
		var sand := Run.sand_ticks
		assert_true(bool(GameAPI.decide({"id": "survivor_recruit", "params": act[0]["params"]})["ok"]))
		assert_eq(Run.sand_ticks, sand, "darmowa rekrutacja nie zabiera piasku")
	assert_almost_eq(Run.helpers.recruit_cost_s(), full, 0.001, "po darmowych – pelna cena z danych")
	var s2 := Run.survivors.on_survivor(Run.machines.instances[0], Run.victims.make_victim(&"medium", &"plain"))
	var act2 := GameAPI.available_actions().filter(func(a: Dictionary) -> bool:
		return a["id"] == &"survivor_recruit" and int(a["params"]["survivor"]) == s2.id)
	if not act2.is_empty():
		assert_almost_eq(float(act2[0]["cost"].get("sand_s", -1.0)), full, 0.001, "pelna cena w akcji")
	assert_eq(Run.helpers.free_hires_left(), 0)


## D240: Third Hand – start_with_helper z jawna klasa confessor (nie choice) → Spowiednik na start zycia,
## niezaleznie od rodziny Maszyny startowej i Meta.perk_choices.
func test_third_hand_starts_with_confessor() -> void:
	GameAPI.end_life(&"test")
	var perk: PerkDef = DB.perk(&"third_hand")
	assert_eq(str(perk.effects[0].get("class", "")), "confessor")
	Meta.perks_owned.assign([&"third_hand"])
	Meta.perk_choices = {"third_hand": "executioner"}
	GameAPI.start_life({"seed": 65})
	var classes: Array = []
	for h in Run.helpers.list:
		classes.append(String(h.def_id))
	assert_eq(classes, ["confessor"], "jawna klasa wygrywa z perk_choices")
	assert_true(GameAPI.perk_options(perk).is_empty(), "jawna klasa – bez wyboru klasy")


## D224 (Q50): helper_machine_speed_mult – Maszyna z aktywnym pomocnikiem pracuje szybciej (work_acc, jak Szal);
## bez pomocnika albo przy UNPAID – bez premii; snapshot machines[].speed.
func test_helper_machine_speed_mult() -> void:
	var cage := _sand_cage()
	assert_almost_eq(Run.machines.speed(cage), 1.0, 0.0001)
	Run.effects.add_mod(&"helper_machine_speed_mult", &"mult", 1.5, &"perk:steady_hand")
	assert_almost_eq(Run.machines.speed(cage), 1.0, 0.0001, "bez pomocnika – bez premii")
	var kat := Run.helpers.add(&"executioner", HelperSystem.ORIGIN_HIRE)
	Run.helpers.assign(kat, cage.id, false)
	assert_almost_eq(Run.machines.speed(cage), 1.5, 0.0001)
	var snap: Array = Run.machines.to_json()
	for d: Dictionary in snap:
		if int(d["id"]) == cage.id:
			assert_almost_eq(float(d["speed"]), 1.5, 0.0001, "machines[].speed")
	cage.victims.clear()
	Run.machines.place_victim(cage, Run.victims.make_victim(&"heavy", &"plain"), MachineSystem.PLACED_BY_PLAYER)
	var total := cage.work_total_ticks
	var n := 0
	var c0 := cage.cycles
	# 19.12.2026: bez przerwy po cyklu pomocnik od razu kladzie nastepna ofiare – koniec = licznik cykli.
	while cage.cycles == c0 and n < total * 2:
		GameAPI.advance(1)
		n += 1
	assert_almost_eq(float(n), ceilf(total / 1.5), 2.0, "cykl ×1/1,5")
	kat.unpaid = true
	assert_almost_eq(Run.machines.speed(cage), 1.0, 0.0001, "UNPAID – premia nie dziala")
