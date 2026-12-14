extends GutTest
# Q-325 (P-103, zlecenie Analityka 20.11.2026): przelaczniki do pomiaru, domyslnie gra bez zmian.
# (a) utrzymanie Spowiednika w Duszach: --override-def=helpers/confessor.upkeep_currency=souls
#     + upkeep_amount=helpers.confessor_upkeep_souls; brak Dusz = UNPAID jak Kat bez Krwi.
# (b) P-099 D2: victims.marked_choir_years_every_s > 0 – Ocalony Naznaczony w Chorze daje
#     +victims.marked_choir_years co x s (zrodlo marked_choir) ZAMIAST rat; 0 = kanon (raty).

const Recorder := preload("res://tests/fixtures/event_recorder.gd")

var rec: RefCounted = null


func before_each() -> void:
	EventBus.disable_log()
	GameAPI.max_ticks = 0
	GameAPI.sim_mode = true
	Meta.reset()
	DB.balance.override("years.time_rates", [[0, 0.0]])


func after_each() -> void:
	if rec != null:
		rec.call(&"stop")
	GameAPI.end_life(&"test")
	DB.reset_overrides()
	Meta.reset()


func _b(path: String) -> Variant:
	return DB.balance.get_value(path, null)


func _start() -> void:
	GameAPI.start_life({"seed": 325})
	rec = Recorder.new(["helper_upkeep", "years_changed", "years_stream_started", "marked_resolved"])


## Spowiednik bez pracy (nieprzypisany) – sam pomiar utrzymania.
func _confessor() -> HelperSystem.HelperInst:
	return Run.helpers.add(&"confessor", HelperSystem.ORIGIN_PERK)


func _souls_mode() -> void:
	# Te same wartosci co z CLI (parse_cli_value -> String).
	assert_eq(DB.try_override_def("helpers/confessor", "upkeep_currency", Balance.parse_cli_value("souls")), "")
	assert_eq(DB.try_override_def("helpers/confessor", "upkeep_amount",
		Balance.parse_cli_value("helpers.confessor_upkeep_souls")), "")


# --- (a) --------------------------------------------------------------------------------------------------------

func test_defaults_unchanged() -> void:
	assert_eq(HelperSystem.def_of(&"confessor").upkeep_currency, &"sand")
	assert_eq(float(_b("victims.marked_choir_years_every_s")), 0.0)
	assert_false(SurvivorSystem.marked_choir_on())


func test_souls_currency_validates() -> void:
	_souls_mode()
	var d := HelperSystem.def_of(&"confessor")
	assert_eq(d.upkeep_currency, &"souls")
	assert_eq(d._validate().size(), 0, str(d._validate()))


func test_upkeep_souls_paid() -> void:
	_souls_mode()
	_start()
	var h := _confessor()
	Run.souls = 100
	var sand := Run.sand_ticks
	var every := DB.balance.s_to_ticks(float(_b("helpers.upkeep_every_s")))
	GameAPI.advance(every)
	var cost := int(_b("helpers.confessor_upkeep_souls"))
	assert_eq(Run.souls, 100 - cost)
	assert_eq(sand - Run.sand_ticks, every, "piasek tylko odplyw – bez utrzymania")
	var ev: Dictionary = rec.call(&"of", "helper_upkeep")[0]
	assert_eq(ev["currency"], "souls")
	assert_true(bool(ev["paid"]))
	assert_false(h.unpaid)
	assert_eq(Run.helpers.helper_json(h)["upkeep"]["currency"], "souls", "podglad w snapshot")
	assert_almost_eq(float(Run.helpers.helper_json(h)["upkeep"]["amount"]), float(cost), 0.0001)


func test_upkeep_souls_unpaid() -> void:
	_souls_mode()
	_start()
	var h := _confessor()
	Run.souls = 0
	GameAPI.advance(DB.balance.s_to_ticks(float(_b("helpers.upkeep_every_s"))))
	assert_true(h.unpaid, "brak Dusz = UNPAID")
	assert_false(bool(rec.call(&"of", "helper_upkeep")[0]["paid"]))
	Run.souls = 100
	GameAPI.advance(DB.balance.s_to_ticks(float(_b("helpers.upkeep_every_s"))))
	assert_false(h.unpaid, "zdjete przy nastepnym udanym pobraniu")
	var s := {}
	Run.helpers.settle(s)
	assert_eq(int(s["upkeep_souls"]), int(_b("helpers.confessor_upkeep_souls")))


# --- (b) --------------------------------------------------------------------------------------------------------

func _marked_choir_member() -> SurvivorSystem.SurvivorInst:
	var v := Run.victims.make_victim(&"medium", &"plain")
	v.marked = true
	var s := Run.survivors.on_survivor(Run.machines.instances[0], v)
	assert_true(s.marked)
	Run.survivors.decide(s.id, SurvivorSystem.CHOICE_CHOIR)
	return s


func _resolve_penance(v: VictimSystem.VictimInst) -> Dictionary:
	var m := Run.machines.build(&"needle_chair", true)
	m.victims.append(v)
	var o: Dictionary = Run.resolve.resolve(m)[0]
	m.victims.clear()
	return o


func test_choir_years_off_no_years() -> void:
	_start()
	_marked_choir_member()
	GameAPI.advance(DB.balance.s_to_ticks(120.0))
	assert_eq(Run.years, 0.0, "przelacznik 0 – Chor nie daje Lat")


func test_choir_years_on_every_x() -> void:
	var every_s := 20.0
	DB.balance.override("victims.marked_choir_years_every_s", every_s)
	_start()
	_marked_choir_member()
	var plain := Run.survivors.on_survivor(Run.machines.instances[0], Run.victims.make_victim(&"medium", &"plain"))
	Run.survivors.decide(plain.id, SurvivorSystem.CHOICE_CHOIR)
	GameAPI.advance(DB.balance.s_to_ticks(every_s) - 1)
	assert_eq(Run.years, 0.0, "pierwsza wyplata po every_s")
	GameAPI.advance(1)
	var each := float(_b("victims.marked_choir_years"))
	assert_almost_eq(Run.years, each, 0.0001, "tylko Naznaczony")
	GameAPI.advance(DB.balance.s_to_ticks(every_s) * 2)
	assert_almost_eq(Run.years, 3.0 * each, 0.0001, "do konca zycia – bez limitu rat")
	var yc: Array = rec.call(&"of", "years_changed")
	assert_eq(yc.back()["source"], "marked_choir")
	assert_false(bool(yc.back()["over_cap"]))


func test_choir_years_stop_when_left() -> void:
	var every_s := 20.0
	DB.balance.override("victims.marked_choir_years_every_s", every_s)
	_start()
	var s := _marked_choir_member()
	Run.survivors.take_for_recruit(s.id, true, &"confessor")
	GameAPI.advance(DB.balance.s_to_ticks(every_s) * 2)
	assert_eq(Run.years, 0.0, "poza Chorem – bez Lat")


func test_choir_years_capped_l2() -> void:
	DB.balance.override("victims.marked_choir_years_every_s", 10.0)
	DB.balance.override("victims.marked_choir_years", 1000.0)
	_start()
	var cap := float(_b("years.source_cap_pct")) * Run.years_sys.threshold
	assert_almost_eq(SurvivorSystem.marked_choir_amount(), cap, 0.0001, "L2: max 10% Progu naraz")


func test_spare_instead_of_streams_when_on() -> void:
	DB.balance.override("victims.marked_choir_years_every_s", 20.0)
	_start()
	var v := Run.victims.make_victim(&"medium", &"plain")
	v.marked = true
	assert_eq(float(v.to_json()["marked_years"]["spare"]), 0.0, "podglad: bez rat")
	assert_true((v.to_json()["marked_years"] as Dictionary).has("choir"))
	var o := _resolve_penance(v)
	assert_eq(o["outcome"], "spared")
	assert_eq(rec.call(&"count", "years_stream_started"), 0, "zamiast rat")
	var mr: Dictionary = rec.call(&"of", "marked_resolved").back()
	assert_eq(mr["outcome"], "spare")
	assert_false(bool(mr["stream"]))
	assert_eq(mr["spare_block"], "choir")


func test_spare_streams_when_off() -> void:
	_start()
	var v := Run.victims.make_victim(&"medium", &"plain")
	v.marked = true
	assert_false((v.to_json()["marked_years"] as Dictionary).has("choir"))
	_resolve_penance(v)
	assert_eq(rec.call(&"count", "years_stream_started"), 1, "kanon: raty")
	assert_false((rec.call(&"of", "marked_resolved").back() as Dictionary).has("spare_block"))
