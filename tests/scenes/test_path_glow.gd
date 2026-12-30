# Świetlna trasa stworów (scripts/ui/roads/path_glow.gd): świeci, gdy horda stoi, gaśnie w walce (zostaje szara linia),
# w oczyszczonej sali jeszcze jej nie ma (wejścia losuje dopiero następna sala), wraca przed następną falą;
# barwa wg piętra; łamane te same, po których idą stwory.
extends GutTest

const FLOW := preload("res://tests/fixtures/phase_flow.gd")
const CELLAR := preload("res://scenes/cellar/cellar.tscn")
const GLOW := preload("res://scripts/ui/roads/path_glow.gd")
const LAYOUT := preload("res://scripts/systems/room_layout.gd")
const PLANS := [[{"kind": "wave", "count": 2}, {"kind": "horde", "count": 1}]]
const LONG := 5.0  # dłużej niż zapalanie i gaśnięcie

var _roads: Node
var _glow: GLOW


func before_each() -> void:
	Settings.persist = false
	FLOW.start({"phase.paths.enabled": true}, PLANS)
	var cellar: Control = CELLAR.instantiate()
	add_child_autofree(cellar)
	cellar.set_process(false)
	_roads = cellar.get_node(^"Roads")
	_glow = cellar.find_child("PathGlow", true, false) as GLOW


func after_each() -> void:
	FLOW.stop()
	Settings.reduce_motion = false


func _sync(delta := LONG) -> void:
	_roads.sync(Run.snapshot(), delta)


func _active() -> Array:
	return Run.snapshot()["phase"]["incoming"]["paths"].map(func(p: Dictionary) -> String: return str(p["path_id"]))


func test_shown_while_the_horde_waits_hidden_in_a_fight_and_back() -> void:
	_sync()
	assert_true(_glow.lit(GLOW.LOOP_ID))
	var on := _active()
	assert_gt(on.size(), 0)
	for p: Dictionary in Run.snapshot()["room"]["paths"]:
		assert_eq(_glow.lit(str(p["path_id"])), on.has(str(p["path_id"])), str(p["path_id"]))
	assert_true(FLOW.until(PhaseSystem.WAVE))
	_sync(0.05)
	assert_true(_glow.lit(GLOW.LOOP_ID), "gaśnie łagodnie")
	_sync()
	for id: String in on + [GLOW.LOOP_ID]:
		assert_false(_glow.lit(id), id)
		assert_true(_glow.lined(id), "szara linia: " + id)
	var gone := {}
	for i in 4000:
		if Run.phase.phase != PhaseSystem.WAVE:
			break
		_sync()
		for id: String in on:
			if not _glow.lined(id):
				gone[id] = true
		GameAPI.decide({"id": PhaseSystem.ACTION_DEBUG_SKIP})
		GameAPI.advance(1)
	assert_eq(gone, {}, "linia trwa, także gdy wszyscy już weszli")
	assert_eq(Run.phase.phase, PhaseSystem.CLEARED)
	_sync()
	assert_false(_glow.lined(GLOW.LOOP_ID), "po fali linia znika")
	assert_false(_glow.lit(GLOW.LOOP_ID), "oczyszczona sala: wejścia następnej jeszcze nieznane")
	assert_true(FLOW.until(PhaseSystem.HORDE_READY), "przez przystanki trasy do sali hordy")
	_sync()
	assert_true(_glow.lit(GLOW.LOOP_ID), "wraca przed następną falą")
	assert_false(_glow.lined(GLOW.LOOP_ID))
	on = _active()
	assert_gt(on.size(), 0)
	for id: String in on:
		assert_true(_glow.lit(id), id)


func test_planning_in_a_fight_brings_the_neon_back() -> void:
	assert_true(FLOW.until(PhaseSystem.WAVE))
	_sync()
	_roads.planning = true
	_sync()
	assert_true(_glow.lit(GLOW.LOOP_ID))
	assert_false(_glow.lined(GLOW.LOOP_ID))
	_roads.planning = false
	_sync()
	assert_false(_glow.lit(GLOW.LOOP_ID))
	assert_true(_glow.lined(GLOW.LOOP_ID))


func test_reduced_motion_swaps_at_once() -> void:
	Settings.reduce_motion = true
	_sync(0.01)
	assert_true(FLOW.until(PhaseSystem.WAVE))
	_sync(0.01)
	assert_false(_glow.lit(GLOW.LOOP_ID))
	assert_eq((_glow._lines[GLOW.LOOP_ID] as Line2D).modulate.a, 1.0)


func test_tint_goes_by_floor() -> void:
	var row: Array = DB.balance.get_value("ui.path_glow.floors")
	for name: String in row:
		assert_true(GLOW.TINTS.has(name), name)
	for i in row.size() + 1:
		Run.phase.depth = i + 1
		_sync()
		assert_eq(_glow.tint(), GLOW.TINTS[row[i % row.size()]], "piętro %d" % (i + 1))


func test_line_lies_on_the_road_the_creatures_walk() -> void:
	_sync()
	var room: Dictionary = Run.snapshot()["room"]
	for p: Dictionary in room["paths"]:
		var id := StringName(str(p["path_id"]))
		var strip := _glow._strips[str(id)] as ColorRect
		var mat := strip.material as ShaderMaterial
		var pts: PackedVector2Array = mat.get_shader_parameter(&"pts")
		var at: PackedFloat32Array = mat.get_shader_parameter(&"at")
		for i in int(mat.get_shader_parameter(&"count")):
			var walked := LAYOUT.point_at(id, at[i] - at[0])
			assert_almost_eq(strip.position + pts[i], walked, Vector2(0.5, 0.5))


func test_reduced_motion_stops_the_flow() -> void:
	_sync(0.1)
	var before := _glow._flow
	assert_gt(before, 0.0)
	assert_gt(_shimmer(), 0.0)
	Settings.reduce_motion = true
	_sync(0.1)
	assert_eq(_glow._flow, before)
	assert_eq(_shimmer(), 0.0, "świeci równo")
	assert_true(_glow.lit(GLOW.LOOP_ID), "świeci bez płynięcia")


func _shimmer() -> float:
	return (_glow._strips[GLOW.LOOP_ID].material as ShaderMaterial).get_shader_parameter(&"shimmer")
