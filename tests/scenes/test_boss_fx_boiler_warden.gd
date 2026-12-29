# Widok umiejętności bossa 1 (scripts/ui/boss_fx/boiler_warden.gd): teksty obok paska, krąg i koła zaworów ze stanu.
extends GutTest

const FX := preload("res://scripts/ui/boss_fx/boiler_warden.gd")

var _fx: FX


class Hud:
	extends Control
	var boss := Control.new()

	func _init() -> void:
		add_child(boss)


class Hub:
	extends Control
	var under := Control.new()
	var hud := Hud.new()
	var floor_view: FloorView = null

	func _init() -> void:
		add_child(under)
		add_child(hud)

	func boss() -> BossFigure:
		return null


func before_each() -> void:
	Settings.persist = false
	TranslationServer.set_locale("pl")
	var hub := Hub.new()
	add_child_autofree(hub)
	_fx = FX.new()
	hub.add_child(_fx)
	_fx.setup(hub)


func after_each() -> void:
	TranslationServer.set_locale("en")
	Settings.reduce_motion = false


func _state(phase: String, more := {}) -> Dictionary:
	var s := {"phase": phase, "radius_px": 200.0, "flame_left_s": 0.0, "next_in_s": 11.2, "targets": [],
		"valves": [{"index": 7, "n": 1}, {"index": 3, "n": 2}],
		"burst": {"lost": 40.0, "need": 108.0, "steady_left_s": 0.0}}
	return s.merged(more, true)


func _show(state: Dictionary) -> void:
	_fx.update({"phase": {"phase": "horde", "boss": {"ability": {"state": state}}}})


func test_lantern_row() -> void:
	_show(_state("lighting", {"flame_left_s": 2.3}))
	assert_eq(_fx.light_text(), "Zapali się za 3 s")
	_show(_state("lit"))
	assert_eq(_fx.light_text(), "Zgaś: 40 / 108")
	_show(_state("lit", {"burst": {"lost": 0.0, "need": 108.0, "steady_left_s": 6.5}}))
	assert_eq(_fx.light_text(), "Nie zgasisz: 7 s")
	_show(_state("out", {"flame_left_s": 7.0}))
	assert_eq(_fx.light_text(), "Zapali się za 7 s")


func test_valve_row() -> void:
	_show(_state("lit"))
	assert_eq(_fx.valve_text(), "Zawór za 12 s")
	_show(_state("lit", {"targets": [{"index": 3, "why": "valve_next", "left_s": 3.4}]}))
	assert_eq(_fx.valve_text(), "Zawór 2 za 4 s")
	_show(_state("lit", {"targets": [{"index": 7, "why": "valve_closed", "left_s": 4.0}]}))
	assert_eq(_fx.valve_text(), "Zawór 1 zamknięty")
	_show(_state("out", {"flame_left_s": 7.0}))
	assert_eq(_fx.valve_text(), "Zawory stoją")


func test_wheels_grow_only_when_shutting_and_reduced_motion_is_instant() -> void:
	Settings.reduce_motion = true
	_show(_state("lit", {"targets": [{"index": 3, "why": "valve_next", "left_s": 3.4}]}))
	assert_eq(_fx._wheels[3]["k"], 1.0)
	assert_eq(_fx._wheels[3]["turn"], 0.0, "bez obrotu")
	assert_eq(_fx._wheels[7]["k"], 0.0)
	_show(_state("idle"))
	assert_true(_fx._wheels.is_empty(), "po walce znika")


func test_lantern_has_a_spot_on_every_frame() -> void:
	for s: String in ["idle", "walk", "attack", "hit"]:
		assert_eq((_fx._spots["lantern"][s] as Array).size(),
			int(UiAssets.entry(StringName("boss_fig_boiler_warden_%s" % s))["frames"]), s)
	assert_true(UiAssets.has_file(FX.LANTERN_DARK), "zgaszona latarnia")
