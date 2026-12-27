# Stwory i boss na drodze (WallView, Damned, BossFigure, FloorView): miejsce z `x, y`, płynny marsz między krokami
# logiki, odwracanie, kolejność rysowania wg stóp, śmierć na miejscu, taśmy z manifestu albo ruch proceduralny.
extends GutTest

const FLOW := preload("res://tests/fixtures/phase_flow.gd")
const CELLAR := preload("res://scenes/cellar/cellar.tscn")
const TRACK := preload("res://scripts/ui/walk_track.gd")
const ID := 900

var _wall: WallView
var _floor: FloorView


func before_each() -> void:
	Settings.persist = false
	var cellar: Control = CELLAR.instantiate()
	add_child_autofree(cellar)
	cellar.set_process(false)
	_wall = cellar.find_child("Wall", true, false) as WallView
	_floor = cellar.find_child("Floor", true, false) as FloorView
	FLOW.start({"phase.paths.enabled": true})


func after_each() -> void:
	FLOW.stop()
	Settings.reduce_motion = false


func _entry(x: float, y: float, more := {}) -> Dictionary:
	return {"id": ID, "weight": "light", "path_id": "n", "x": x, "y": y, "state": "walk", "hp": 60, "hp_max": 60}\
		.merged(more, true)


func _sync(entries: Array, delta := 0.0) -> void:
	Run.life_time_ticks += 1
	_wall.sync({"rings": entries}, delta)


func test_track_glides_between_ticks_and_turns() -> void:
	var t := TRACK.new()
	t.step(Vector2(100, 50), true, 0.0, 0.016)
	t.step(Vector2(104, 50), true, 0.0, 0.016)
	assert_eq(t.at, Vector2(100, 50))
	t.step(Vector2(104, 50), false, 0.5, 0.016)
	assert_eq(t.at, Vector2(102, 50))
	assert_almost_eq(t.moved, 2.0, 0.01)
	assert_eq(t.face, 1.0)
	t.step(Vector2(100, 50), true, 0.0, 0.016)
	assert_eq(t.face, -1.0)
	t.step(Vector2(100, 54), true, 1.0, 0.016)
	assert_eq(t.face, -1.0, "na pionowym odcinku zostaje")
	t.step(Vector2(100, 54), false, 1.0, 0.016)
	assert_eq(t.moved, 0.0, "pauza = stoi")


func test_push_slides_instead_of_jumping() -> void:
	var t := TRACK.new()
	t.step(Vector2(300, 50), true, 1.0, 0.016)
	t.step(Vector2(200, 50), true, 0.0, 0.016)
	assert_gt(t.at.x, 280.0, "rusza z dawnego miejsca")
	assert_eq(t.face, 1.0, "cofa się twarzą do przodu")
	t.step(Vector2(200, 50), false, 1.0, TRACK.SLIDE_S)
	assert_eq(t.at, Vector2(200, 50))


func test_creature_stands_at_its_point_and_hides_behind_the_entry() -> void:
	_sync([_entry(703, 343, {"state": "enter"})])
	assert_false(_wall.figure(ID).visible)
	assert_false(_wall.victim_box(ID).has_area(), "za wejściem nie ma celu")
	_sync([_entry(703, 350)])
	_sync([_entry(703, 350)])
	assert_true(_wall.figure(ID).visible)
	assert_eq(_wall.figure(ID).position, Vector2(703, 350) + WallView.side_of(ID))
	assert_eq(_wall.figure(ID).get_parent(), _floor.figure_layer())


func test_nearer_feet_are_drawn_later() -> void:
	_floor.sync(Run.snapshot()["floor"], Run.snapshot()["machines"], 0.0)
	var trap := _floor.view(Run.machines.instances[0].id)
	var base := trap.position.y + MachineView.SIZE.y
	_sync([_entry(700, base - 60.0)])
	assert_lt(_wall.figure(ID).get_index(), trap.get_index(), "za pułapką")
	for i in 2:
		_sync([_entry(700, base + 60.0)], TRACK.SLIDE_S)
	assert_gt(_wall.figure(ID).get_index(), trap.get_index(), "przed pułapką")


func test_killed_creature_falls_where_it_stood() -> void:
	_sync([_entry(703, 400)])
	var d := _wall.figure(ID)
	EventBus.emit(&"enemy_killed", {"victim": ID, "ring": 0, "weight": "light", "bounty": 0, "x": 703, "y": 400})
	_sync([null])
	assert_null(_wall.figure(ID))
	assert_true(d.dying)
	assert_eq(d.position, Vector2(703, 400) + WallView.side_of(ID))
	for i in 30:
		d._process(0.05)
	assert_true(d.is_queued_for_deletion())


func test_taken_creature_disappears_at_once() -> void:
	_sync([_entry(703, 400)])
	var d := _wall.figure(ID)
	_sync([null])
	assert_true(d.is_queued_for_deletion())


func test_walk_tape_from_the_manifest_replaces_the_sway() -> void:
	var tape := UiAssets.entry(&"victim_light_walk")
	UiAssets._by_id.erase("victim_light_walk")
	_sync([_entry(600, 479)])
	var d := _wall.figure(ID)
	d.walk(17.0, -1.0)
	d._process(0.05)
	assert_ne(d._figure.rotation_degrees, 0.0, "bez taśmy kołysze się krokiem")
	assert_eq(d._figure.scale.x, -1.0)
	UiAssets._by_id["victim_light_walk"] = tape
	d._tape.setup(d._sprite, &"victim_light")
	d.walk(17.0, 1.0)
	d._process(0.05)
	assert_eq(d._tape.state, &"walk")
	assert_eq(d._figure.rotation_degrees, 0.0)
	assert_almost_eq(d._sprite.position.y + d._sprite.size.y, 0.0, 1.0, "stopy taśmy w punkcie drogi")


func test_boss_walks_on_the_road() -> void:
	var boss := _wall.find_child("BossFigure", true, false) as BossFigure
	if boss == null:
		boss = _floor.figure_layer().get_node("BossFigure") as BossFigure
	for x: float in [500.0, 502.0, 502.0]:
		_sync([_entry(x, 479, {"boss": "mini"})], 0.05)
	assert_eq(boss.position, Vector2(502, 479))
	boss._process(0.0)
	assert_true(boss.visible)
	assert_true(_wall.victim_box(ID).has_point(Vector2(502, 440)))


func test_reduced_motion_moves_without_frames() -> void:
	Settings.reduce_motion = true
	_sync([_entry(600, 479)])
	_sync([_entry(604, 479)])
	var d := _wall.figure(ID)
	d._process(0.1)
	assert_eq(d.modulate.a, 1.0)
	assert_eq(d._figure.rotation_degrees, 0.0)
	assert_eq(d._figure.position, Vector2.ZERO)
