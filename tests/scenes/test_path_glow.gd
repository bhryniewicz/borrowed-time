# Świetlna trasa stworów (scripts/ui/roads/path_glow.gd): świeci, gdy horda stoi, gaśnie w walce (zostaje szara linia),
# w oczyszczonej sali jeszcze jej nie ma (wejścia losuje dopiero następna sala), wraca przed następną falą;
# barwa wg piętra; linia leży na łukach, po których idą figury (road_curve.gd).
extends GutTest

const FLOW := preload("res://tests/fixtures/phase_flow.gd")
const CELLAR := preload("res://scenes/cellar/cellar.tscn")
const GLOW := preload("res://scripts/ui/roads/path_glow.gd")
const CURVE := preload("res://scripts/ui/roads/road_curve.gd")
const LAYOUT := preload("res://scripts/systems/room_layout.gd")
const PLANS := [[{"kind": "wave", "count": 2}, {"kind": "horde", "count": 1}]]
const MAX_OFF := 75.0  # px, przy nawrocie wejścia
const MAX_TURN := 15.0  # stopni na 10 px drogi (łamana: 45–90)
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
	assert_eq(_glow._line_levels[GLOW.LOOP_ID], 1.0)


func test_tint_goes_by_floor() -> void:
	var row: Array = DB.balance.get_value("ui.path_glow.floors")
	for name: String in row:
		assert_true(GLOW.TINTS.has(name), name)
	for i in row.size() + 1:
		Run.phase.depth = i + 1
		_sync()
		assert_eq(_glow.tint(), GLOW.TINTS[row[i % row.size()]], "piętro %d" % (i + 1))


func test_line_lies_on_the_road_the_figures_walk() -> void:
	for l: Dictionary in DB.rooms["layouts"]:
		_use_layout(str(l["id"]))
		for p: Dictionary in Run.snapshot()["room"]["paths"]:
			var id := StringName(str(p["path_id"]))
			for strip: GLOW.STRIP in [_glow._strips[str(id)], _glow._lines[str(id)]]:
				var pts: PackedVector4Array = strip.mat.get_shader_parameter(&"pts")
				var n := int(strip.mat.get_shader_parameter(&"count"))
				var from := Vector2(strip.offset_left, strip.offset_top)  # `position` ukrytej jest nieaktualne
				assert_lt(n, GLOW.STRIP.MAX_POINTS)
				assert_gt(minf(from.x, from.y), 0.0, "początek układu na ekranie, inaczej silnik pomija wstęgę")
				var drawn := pts[n - 1].z - pts[0].z
				assert_gt(drawn, LAYOUT.entry_len(id) * 0.5, "%s %s urwane" % [l["id"], id])
				for i in n:
					var walked := CURVE.point_at(id, pts[i].z - pts[0].z)
					assert_almost_eq(from + Vector2(pts[i].x, pts[i].y), walked, Vector2(0.5, 0.5))
		assert_lt(int(_glow._strips[GLOW.LOOP_ID].mat.get_shader_parameter(&"count")), GLOW.STRIP.MAX_POINTS)


## Każdy układ i każde wejście: łuk zaczyna się w wylocie, nie skacze ani się nie załamuje, a od logiki (łamanej)
## odchodzi najwyżej o kawałek naroża; kolejne okrążenia idą po tym samym.
func test_curve_is_smooth_and_stays_by_the_logic_road() -> void:
	for l: Dictionary in DB.rooms["layouts"]:
		_use_layout(str(l["id"]))
		for name: String in l["entries"]:
			var id := StringName(name)
			assert_almost_eq(CURVE.point_at(id, -5.0), LAYOUT.point_at(id, 0.0), Vector2(0.01, 0.01), name)
			var last := CURVE.point_at(id, 0.0)
			var end := LAYOUT.entry_len(id) + LAYOUT.loop_len()
			var far := 0.0
			var jump := 0.0
			for s in range(5, int(end) + 400, 5):
				var at := CURVE.point_at(id, s)
				far = maxf(far, at.distance_to(LAYOUT.point_at(id, s)))
				jump = maxf(jump, at.distance_to(last))
				last = at
			assert_lt(far, MAX_OFF, "%s %s: daleko od łamanej" % [l["id"], name])
			assert_lt(jump, 5.5, "%s %s: skok" % [l["id"], name])
			assert_almost_eq(CURVE.point_at(id, end + 300.0), CURVE.point_at(id, end + 300.0 + LAYOUT.loop_len()),
				Vector2(0.1, 0.1))
		var turn := 0.0
		for s in range(0, int(LAYOUT.loop_len()), 10):
			var a := CURVE.loop_at(s - 10.0)
			var b := CURVE.loop_at(s)
			turn = maxf(turn, absf((b - a).angle_to(CURVE.loop_at(s + 10.0) - b)))
		assert_lt(rad_to_deg(turn), MAX_TURN, "%s: załamanie" % l["id"])


func _use_layout(id: String) -> void:
	Run.phase.layout = id
	_sync()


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
	return _glow._strips[GLOW.LOOP_ID].mat.get_shader_parameter(&"shimmer")
