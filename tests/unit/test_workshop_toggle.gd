# Przelacznik Warsztatu (M6, decyzja autora 2026-10-24): intencja, licznik stoi, zapis w Meta.
extends GutTest

const W6 := preload("res://tests/fixtures/m6_world.gd")

var au: Node


func before_each() -> void:
	W6.reset()
	var a := W6.automation()
	au = a[0]
	if a[1]:
		autofree(au)
	au.reset()
	W6.unlock_workshop()  # M8: Klucz do Warsztatu
	watch_signals(Events)


func after_each() -> void:
	W6.restore()


func test_default_enabled() -> void:
	assert_true(au.is_workshop_enabled())
	Meta.reset()
	assert_true(Meta.workshop_enabled, "czysta Meta = wlaczony")


func test_toggle_emits_only_on_change() -> void:
	au.set_workshop_enabled(true)
	assert_signal_not_emitted(Events, "workshop_toggled")
	au.set_workshop_enabled(false)
	assert_false(au.is_workshop_enabled())
	assert_signal_emitted_with_parameters(Events, "workshop_toggled", [false])
	au.set_workshop_enabled(false)
	assert_signal_emit_count(Events, "workshop_toggled", 1)
	au.set_workshop_enabled(true)
	assert_signal_emitted_with_parameters(Events, "workshop_toggled", [true])
	assert_signal_emit_count(Events, "workshop_toggled", 2)


func test_disabled_workshop_does_not_craft_and_timer_stands() -> void:
	Run.blood = 100
	Run.parts = {&"chain": 5, &"rusty_spring": 5, &"wire": 0, &"clockwork": 5, &"vial": 5}  # M7: nowe czesci z zapasem
	var interval := Run.stat(&"workshop_craft_s")
	au.tick(interval * 0.5)
	var left: float = au.time_to_craft()
	au.set_workshop_enabled(false)
	au.tick(interval * 3.0)
	assert_signal_not_emitted(Events, "part_crafted")
	assert_eq(Run.blood, 100, "Krew nietknieta")
	assert_almost_eq(au.time_to_craft(), left, 0.0001, "licznik stoi")
	au.set_workshop_enabled(true)
	au.tick(interval * 0.5)
	assert_signal_emitted_with_parameters(Events, "part_crafted", [&"wire"])


func test_manual_craft_works_when_disabled() -> void:
	Run.blood = 100
	au.set_workshop_enabled(false)
	assert_true(au.craft_part(&"chain"), "reczny wyrob to decyzja gracza")


func test_state_survives_save_and_new_life() -> void:
	au.set_workshop_enabled(false)
	var d := Meta.to_dict()
	assert_eq(d.get("workshop_enabled"), false)
	Meta.reset()
	assert_true(Meta.workshop_enabled)
	Meta.from_dict(JSON.parse_string(JSON.stringify(d)))
	assert_false(au.is_workshop_enabled(), "po wczytaniu zapisu")
	au.reset()
	assert_false(au.is_workshop_enabled(), "przezywa nowe zycie")


func test_old_save_without_key_defaults_enabled() -> void:
	Meta.workshop_enabled = false
	Meta.from_dict({"scars": 3})
	assert_true(Meta.workshop_enabled)
