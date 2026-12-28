# Wygląd umiejętności bossa 8 (scripts/ui/boss_fx/turned_back.gd): każdy stan snapshotu na miejscu, także od razu po
# wczytaniu gry i z „Ogranicz ruch”; po walce posadzka czysta.
extends GutTest

const HUB := preload("res://scripts/ui/boss_fx/_hub.gd")
const FX := preload("res://scripts/ui/boss_fx/turned_back.gd")


class FakeHub extends Control:
	var hud := PhaseHud.new()
	var under := Control.new()
	var figures := Control.new()

	func _init() -> void:
		for c: Control in [hud, under, figures]:
			add_child(c)

	func boss() -> BossFigure:
		return null


var _hub: FakeHub
var _fx: FX


func before_each() -> void:
	Settings.persist = false
	Settings.reduce_motion = false
	GameAPI.start_life({"seed": 3})
	_hub = FakeHub.new()
	add_child_autofree(_hub)
	_fx = FX.new()
	_hub.add_child(_fx)
	_fx.setup(_hub)


func after_each() -> void:
	Settings.reduce_motion = false


func _snap(state: String, phase: String, machine := -1) -> Dictionary:
	return {"phase": {"phase": "horde" if phase != "idle" else "prep_start", "boss": {"id": "turned_back", "hp": 900,
		"hp_max": 1000, "ability": {"id": "turned_back", "announced": {}, "state": {"phase": phase, "next_in_s": 2.0,
		"spikes": int(state == "spiked"), "spikes_max": 3, "armor_pct": 0.0, "targets": [{"n": 1, "nest": 0,
		"machine": machine, "state": state, "hp_pct": 0.5}]}}}}}


func test_states() -> void:
	_fx.update(_snap("marked", "idle"))
	var m: Dictionary = _fx._marks[1]
	assert_false((m["spike"] as Control).visible, "przed PLAY sam znak")
	_fx.update(_snap("aimed", "aim"))
	assert_true((m["spike"] as Control).visible)
	assert_almost_eq(float((m["mat"] as ShaderMaterial).get_shader_parameter(&"fill")), 0.5, 0.01, "odliczanie")
	_fx.update(_snap("spiked", "wait"))
	assert_true((m["crack"] as Control).visible, "puste miejsce: pęknięta posadzka")
	assert_eq(_fx._order, [1] as Array[int])
	_fx.update(_snap("marked", "wait"))
	assert_eq((m["spike"]).state(), "ripped")
	assert_true(_fx._order.is_empty())


func test_loaded_game_and_reduce_motion() -> void:
	Settings.reduce_motion = true
	_fx.update(_snap("spiked", "full", 5))
	assert_true((_fx._marks[1]["spike"] as Control).visible)
	assert_false((_fx._marks[1]["crack"] as Control).visible, "w pułapce bez pęknięć posadzki")
	assert_true(_fx._parts.is_empty(), "bez odłamków")


func test_floor_is_clean_after_fight() -> void:
	_fx.update(_snap("spiked", "wait"))
	var done := _snap("marked", "idle")
	done["phase"]["phase"] = "reward"
	_fx.update(done)
	await wait_process_frames(2)
	assert_true(_fx._marks.is_empty())
	assert_eq(_hub.figures.get_child_count(), 0)


func test_hub_finds_script_by_boss_id() -> void:
	assert_true(ResourceLoader.exists(HUB.DIR % "turned_back"))
