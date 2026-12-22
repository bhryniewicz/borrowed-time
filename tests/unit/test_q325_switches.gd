extends GutTest
# Q-325 (P-103, zlecenie Analityka 20.11.2026): przelaczniki do pomiaru, domyslnie gra bez zmian.
# (a) utrzymanie Spowiednika w Duszach: --override-def=helpers/confessor.upkeep_currency=souls
#     + upkeep_amount=helpers.confessor_upkeep_souls; brak Dusz = UNPAID jak Kat bez Krwi.
# (b) Lata Naznaczonego w Chorze – usuniete razem z Chorem 21.12.2026.

const Recorder := preload("res://tests/fixtures/event_recorder.gd")

var rec: RefCounted = null


func before_each() -> void:
	DB.balance.override("years.enabled", true)  # 21.12.2026: Lata wylaczone w danych – test starej mechaniki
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
