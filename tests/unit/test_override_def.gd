extends GutTest
# Q-019a: nadpisania definicji .tres z CLI runnera (--override-def, klucze z "/" w --overrides).

const FixtureDef := preload("res://tests/fixtures/fixture_def.gd")
const SESSION := preload("res://scripts/sim/sim_session.gd")

var fixture: Resource


func before_each() -> void:
	fixture = FixtureDef.new()
	fixture.set(&"id", &"fixture_cage")
	(DB.defs[&"machines"] as Dictionary)[&"fixture_cage"] = fixture


func after_each() -> void:
	DB.reset_overrides()


func test_try_override_def_ok() -> void:
	assert_eq(DB.try_override_def("machines/fixture_cage", "work_time_s", 4.0), "")
	assert_almost_eq(float(fixture.get(&"work_time_s")), 4.0, 0.0001)
	assert_eq(DB.def_overrides(), {"machines/fixture_cage": {"work_time_s": 4.0}})


func test_try_override_def_errors() -> void:
	assert_ne(DB.try_override_def("no_such_category/fixture_cage", "work_time_s", 4.0), "")
	assert_ne(DB.try_override_def("machines/no_such_machine", "work_time_s", 4.0), "")
	assert_ne(DB.try_override_def("machines/fixture_cage", "no_such_field", 4.0), "")
	assert_ne(DB.try_override_def("machines", "work_time_s", 4.0), "")
	assert_almost_eq(float(fixture.get(&"work_time_s")), 3.0, 0.0001, "blad = brak zmian")
	assert_eq(DB.def_overrides(), {})


func test_session_routes_slash_keys_to_defs() -> void:
	var before := FileAccess.get_md5(Balance.PATH)
	var session: RefCounted = SESSION.new()
	assert_eq(session.call(&"apply_override", "machines/fixture_cage.work_time_s", 5.0), "")
	assert_almost_eq(float(fixture.get(&"work_time_s")), 5.0, 0.0001)
	assert_false(DB.balance.overrides.has("machines/fixture_cage.work_time_s"), "nie trafia po cichu do balance")
	assert_eq(session.call(&"apply_override", "hourglass.start_sand", 200), "")
	assert_eq(DB.balance.get_value("hourglass.start_sand"), 200)
	assert_ne(session.call(&"apply_override", "machines/fixture_cage", 5.0), "", "brak pola = blad")
	assert_ne(session.call(&"apply_override", "machines/ghost.work_time_s", 5.0), "")
	assert_eq(FileAccess.get_md5(Balance.PATH), before)


# Q-078: listy typowane (Array[Dictionary]) i sciezki do wnetrza pola; data/ bez zmian.
func test_override_perk_effects_json_and_path() -> void:
	var path := "res://data/perks/turned_glass.tres"
	var before := FileAccess.get_md5(path)
	var session: RefCounted = SESSION.new()
	var v: Variant = Balance.parse_cli_value(
		'[{"type":"event_hook","event":"victim_died","effect":{"type":"add_sand_instant","value":3}}]')
	assert_eq(session.call(&"apply_override", "perks/turned_glass.effects", v), "")
	var fx: Array = (DB.perk(&"turned_glass") as PerkDef).effects
	assert_eq(fx.size(), 1)
	assert_almost_eq(float(fx[0]["effect"]["value"]), 3.0, 0.0001)
	assert_eq(session.call(&"apply_override", "perks/turned_glass.effects.0.effect.value", 2), "")
	assert_eq((DB.perk(&"turned_glass") as PerkDef).effects[0]["effect"]["value"], 2)
	assert_eq(FileAccess.get_md5(path), before, "plik bez zmian")
	DB.reset_overrides()
	assert_eq((DB.perk(&"turned_glass") as PerkDef).effects[0]["effect"]["value"], 5, "reset przywraca dane")


func test_override_def_rejects_bad_values() -> void:
	assert_ne(DB.try_override_def("perks/turned_glass", "effects", "nie-json"), "", "lista wymaga JSON")
	assert_ne(DB.try_override_def("perks/turned_glass", "effects", [1, 2]), "", "element nie-slownik")
	assert_ne(DB.try_override_def("perks/turned_glass", "effects.5.value", 1), "", "indeks poza lista")
	assert_ne(DB.try_override_def("perks/turned_glass", "effects.0.vaule", 1), "", "literowka klucza")
	assert_ne(DB.try_override_def("perks/turned_glass", "base_cost.x", 1), "", "skalar bez wnetrza")
	assert_eq(DB.def_overrides(), {})
	assert_eq((DB.perk(&"turned_glass") as PerkDef).effects[0]["effect"]["value"], 5)


func test_override_valuation_stat_via_balance() -> void:
	DB.balance.override("victims.valuation_mult", 1.5)
	assert_almost_eq(EffectSystem.base_value(&"valuation_mult"), 1.5, 0.0001)
	DB.load_balance()
