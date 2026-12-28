extends GutTest
# Alembik (M6 §12, P3, D6): kociol 180 s, wynik z tabeli rodzaju (strumien alembic), odbior: zawsze
# krysztal (24.12.2026), kotly 150/300, gotowy czeka na odbior, Blizna z Onyksu/Opalu (life.scar_sources).

const Recorder := preload("res://tests/fixtures/event_recorder.gd")

var rec: RefCounted = null


func before_each() -> void:
	EventBus.disable_log()
	GameAPI.max_ticks = 0
	GameAPI.sim_mode = true
	Meta.reset()
	DB.balance.override("hourglass.start_sand", 900)
	DB.balance.override("phase.clock.runs_in_prep", true)  # zegar leci przed fala (stojacy zegar: test_play_wait)
	GameAPI.start_life({"seed": 63})
	rec = Recorder.new(["alembic_started", "alembic_ready", "alembic_collected", "cauldron_bought", "scar_found"])


func after_each() -> void:
	rec.call(&"stop")
	GameAPI.end_life(&"test")
	DB.reset_overrides()


func _b(path: String) -> Variant:
	return DB.balance.get_value(path, null)


func _put(souls_value: int = 10) -> SurvivorSystem.SurvivorInst:
	var s := Run.survivors.spawn(souls_value)
	Run.survivors.brew(s)
	return s


## Pewny wynik: cala waga tabeli common na jednym krysztale (nadpisanie scala sie z tabela, wiec reszta = 0).
func _only(crystal: String) -> void:
	var w := {}
	for r: Variant in DB.alembic_weights(&"common"):
		w[r] = 0
	w[crystal] = 100
	DB.balance.override("survivors.alembic_weights.common", w)


func _cook() -> void:
	GameAPI.advance(DB.balance.s_to_ticks(float(_b("survivors.alembic_time_s"))))


func test_cauldron_180s() -> void:
	_put()
	GameAPI.advance(DB.balance.s_to_ticks(float(_b("survivors.alembic_time_s"))) - 1)
	assert_eq(rec.call(&"count", "alembic_ready"), 0)
	GameAPI.advance(1)
	assert_eq(rec.call(&"count", "alembic_ready"), 1)


func test_alembic_time_mult() -> void:
	Run.effects.add_mod(&"alembic_time_mult", &"mult", 0.5, &"perk:test")
	_put()
	GameAPI.advance(DB.balance.s_to_ticks(float(_b("survivors.alembic_time_s")) * 0.5))
	assert_eq(rec.call(&"count", "alembic_ready"), 1)


func test_result_from_table_kind() -> void:
	_only("opal")
	_put()
	_cook()
	assert_eq(rec.call(&"of", "alembic_ready")[0]["result"], "opal", "tabela rodzaju")
	assert_eq(rec.call(&"of", "alembic_ready")[0]["kind"], "common")


func test_tables_only_crystals() -> void:
	for kind in DB.ALEMBIC_KINDS:
		for r: Variant in DB.alembic_weights(kind):
			assert_not_null(DB.crystal(StringName(str(r))), "%s: %s – zawsze krysztal" % [kind, r])


func test_validate_rejects_souls() -> void:
	DB.balance.override("survivors.alembic_weights.common", {"souls_x3": 45})
	assert_true(DB.validate().any(func(e: String) -> bool: return e.contains("souls_x3")), "Dusze zakazane w tabeli")


func test_zero_weights_still_give_crystal() -> void:
	var zero := {}
	for r: Variant in DB.alembic_weights(&"common"):
		zero[r] = 0
	DB.balance.override("survivors.alembic_weights.common", zero)
	_put()
	_cook()
	assert_not_null(DB.crystal(StringName(str(rec.call(&"of", "alembic_ready")[0]["result"]))))


func test_collect_never_gives_souls() -> void:
	_put()
	_cook()
	var souls := Run.souls
	assert_true(bool(GameAPI.decide({"id": "alembic_collect", "params": {"cauldron": 0}})["ok"]))
	assert_eq(Run.souls, souls, "Alembik nie daje Dusz")
	var ev: Dictionary = rec.call(&"of", "alembic_collected")[0]
	assert_eq(int(ev["souls"]), 0)
	assert_eq(Run.crystal_count(StringName(str(ev["crystal"]))), 1, "+1 krysztal")
	assert_eq(Run.survivors.free_cauldron(), 0, "kociol wolny po odbiorze")


func test_collect_crystal() -> void:
	_only("garnet")
	_put()
	_cook()
	GameAPI.decide({"id": "alembic_collect", "params": {"cauldron": 0}})
	assert_eq(Run.crystal_count(&"garnet"), 1)
	assert_eq(rec.call(&"of", "alembic_collected")[0]["crystal"], "garnet")


func test_amethyst_from_table_to_stock_and_save() -> void:
	assert_gt(float(DB.alembic_weights(&"common").get("amethyst", 0)), 0.0, "Ametyst w tabeli")
	_only("amethyst")
	_put()
	_cook()
	GameAPI.decide({"id": "alembic_collect", "params": {"cauldron": 0}})
	assert_eq(int(Run.snapshot()["crystals"].get("amethyst", 0)), 1, "snapshot")
	var d: Dictionary = JSON.parse_string(JSON.stringify(Save.run_to_dict()))
	assert_eq(Save.apply_run_dict(d), "")
	assert_eq(Run.crystal_count(&"amethyst"), 1, "zapis")


func test_buy_cauldron_150_300() -> void:
	Run.souls = 1000
	var costs: Array = _b("survivors.alembic_cauldron_costs")
	for c: Variant in costs:
		var a: Dictionary = GameAPI.available_actions().filter(func(x: Dictionary) -> bool:
			return x["id"] == &"alembic_buy_cauldron")[0]
		assert_eq(int(a["cost"]["souls"]), int(c))
		assert_true(bool(GameAPI.decide({"id": "alembic_buy_cauldron", "params": {}})["ok"]))
	assert_eq(Run.survivors.cauldrons.size(), Run.survivors.cauldrons_max())
	assert_eq(Run.souls, 1000 - 450)
	var last: Dictionary = GameAPI.available_actions().filter(func(x: Dictionary) -> bool:
		return x["id"] == &"alembic_buy_cauldron")[0]
	assert_eq(last["why_disabled"], SurvivorSystem.WHY_MAX_CAULDRONS)


func test_ready_waits_for_collect() -> void:
	_put()
	var c0: Dictionary = _act(&"alembic_collect")
	assert_eq(c0["why_disabled"], SurvivorSystem.WHY_NOT_READY)
	_cook()
	GameAPI.advance(DB.balance.s_to_ticks(600.0))
	assert_eq(Run.survivors.cauldrons[0].state(), SurvivorSystem.CAULDRON_READY, "czeka bez limitu")
	assert_eq(Run.survivors.free_cauldron(), -1, "zajety do odbioru")
	assert_eq(rec.call(&"count", "alembic_ready"), 1)


func test_onyx_scar_chance() -> void:
	_only("onyx")
	DB.balance.override("life.scar_sources", [{"id": "alembic_onyx", "amount": 1, "event": "alembic_collected",
		"where": {"result": "onyx"}, "chance": 1.0}])
	GameAPI.end_life(&"test")
	GameAPI.start_life({"seed": 63})
	rec.call(&"clear")
	_put()
	_cook()
	GameAPI.decide({"id": "alembic_collect", "params": {"cauldron": 0}})
	assert_eq(rec.call(&"of", "scar_found")[0]["source"], "alembic_onyx", "D6: +1 Blizna z Onyksu")
	assert_eq(Run.life.scars_found, 1)


func test_snapshot_alembic() -> void:
	_put()
	var a: Dictionary = Run.snapshot()["alembic"]
	assert_eq(a["cauldrons"][0]["state"], "working")
	assert_false(a["cauldrons"][0].has("result"), "wynik dopiero po READY (F9: szanse, nie wynik)")
	assert_eq(a["tables"]["common"], DB.alembic_weights(&"common"))
	assert_false(a["tables"]["common"].has("souls_x3"), "bez Dusz")


func _act(id: StringName) -> Dictionary:
	return GameAPI.available_actions().filter(func(x: Dictionary) -> bool: return x["id"] == id)[0]
