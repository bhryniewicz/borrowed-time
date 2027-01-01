# Świetlna trasa stworów (autor 29.12.2026): gdy horda stoi, na posadzce świeci neonowa nić od wylotów po obchodzie –
# dokładnie po drodze, po której idą figury stworów (road_curve.gd; kanciasta, decyzja autora 01.01.2027). Rysuje
# shaders/path_glow.gdshader, jedna wstęga (road_strip.gd) na wejście i jedna na obchód. Kierunek marszu pokazuje
# płynące mienienie. W fali (autor 30.12.2026) neon gaśnie, a na drodze zostaje cienka szara linia bez poświaty i ruchu.
# Barwa wg piętra, reszta liczb: balance.json `ui.path_glow`.
# „Ogranicz ruch”: świeci równo, bez mienienia, i zapala się od razu.
extends Control

const GATE := preload("res://scripts/ui/route/route_gate.gd")
const CURVE := preload("res://scripts/ui/roads/road_curve.gd")
const LAYOUT := preload("res://scripts/systems/room_layout.gd")
const DOOR := preload("res://scripts/ui/roads/road_door.gd")
const STRIP := preload("res://scripts/ui/roads/road_strip.gd")
const SHADER := preload("res://shaders/path_glow.gdshader")
const CONFIG := "ui.path_glow"
const TINTS := {"green": Pal.GRACE, "blue": Pal.VOLT, "violet": GATE.VIOLET, "gold": Pal.GOLD}
const LOOP_ID := "loop"
const CELL := 64.0  # kratki neonu i szarej linii, px
const LINE_CELL := 32.0
const EDGE := 2.0
const MERGED := 0.5  # tak blisko obchodu wejście się kończy, px
const GLOW_STEP := 0.04
## Klucze danych przekazywane shaderowi bez zmian.
const PASSED: Array[StringName] = [&"core_w", &"near_w", &"near", &"halo_w", &"halo", &"shade", &"wave_px",
	&"spark_px"]

var _d: Dictionary = {}
var _strips: Dictionary = {}  # id wejścia / loop -> STRIP
var _levels: Dictionary = {}  # id -> 0–1
var _lines: Dictionary = {}  # id -> STRIP, szara linia w fali
var _line_levels: Dictionary = {}  # id -> 0–1
var _loop_len := 1.0
var _flow := 0.0


func _init() -> void:
	name = "PathGlow"
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Barwa trasy na piętrze (od 1); po ostatniej z listy od początku.
static func tint_name(depth: int) -> String:
	var row: Array = DB.balance.get_value(CONFIG + ".floors", [])
	return str(row[posmod(depth - 1, row.size())]) if not row.is_empty() else "green"


## Nowa sala: `run.room` ({} – bez dróg).
func build(room: Dictionary) -> void:
	UiBits.clear(self)
	_strips.clear()
	_lines.clear()
	_levels.clear()
	_line_levels.clear()
	_d = DB.balance.get_value(CONFIG, {})
	if room.is_empty() or _d.is_empty():
		return
	_loop_len = CURVE.loop_len()
	var loop := PackedVector4Array()
	for s in CURVE.loop_marks():
		loop.append(_point(CURVE.loop_at(s), s, 1.0))
	_strip(LOOP_ID, loop, false)
	for p: Dictionary in room["paths"]:
		var road := _entry(StringName(str(p["path_id"])), loop)
		_strip(str(p["path_id"]), road, true, _beside(road, loop) if CURVE.sharp() else PackedVector4Array())


## `active` – wejścia następnej fali, `on` – horda stoi; `walked` – wejścia trwającej fali ({} – nie ma walki).
func sync(active: Dictionary, on: bool, depth: int, delta: float, walked := {}) -> void:
	if _strips.is_empty():
		return
	var still := Settings.reduce_motion
	if not still:
		_flow = fposmod(_flow + delta * float(_d["speed_px_s"]), _loop_len)
	var tint: Color = TINTS[tint_name(depth)]
	var core := tint.lerp(Pal.BONE, float(_d["core_white"]))
	for id: String in _strips:
		var to := 1.0 if on and (id == LOOP_ID or active.has(id)) else 0.0
		var time := float(_d["fade_in_s"] if to > 0.0 else _d["fade_out_s"])
		_levels[id] = move_toward(float(_levels[id]), to, 1.0 if still else delta / maxf(time, 0.01))
		_sync_line(id, to == 0.0 and not walked.is_empty() and (id == LOOP_ID or walked.has(id)), delta)
		var strip := _strips[id] as STRIP
		strip.visible = _levels[id] > 0.0
		if not strip.visible:
			continue
		var mat := strip.mat
		mat.set_shader_parameter(&"tint", tint)
		mat.set_shader_parameter(&"core", core)
		mat.set_shader_parameter(&"flow", _flow)
		mat.set_shader_parameter(&"shimmer", 0.0 if still else float(_d["shimmer"]))
		mat.set_shader_parameter(&"level", smoothstep(0.0, 1.0, float(_levels[id])) * float(_d["brightness"]))


## Czy świeci: wejście `id` albo obchód (`loop`).
func lit(id: String) -> bool:
	return _strips.has(id) and (_strips[id] as Control).visible


## Czy widać szarą linię fali: wejście `id` albo obchód (`loop`).
func lined(id: String) -> bool:
	return _lines.has(id) and (_lines[id] as Control).visible


func tint() -> Color:
	return (_strips[LOOP_ID] as STRIP).mat.get_shader_parameter(&"tint")


func _sync_line(id: String, on: bool, delta: float) -> void:
	var line := _lines[id] as STRIP
	var step := 1.0 if Settings.reduce_motion else delta / maxf(float(_d["fade_out_s"]), 0.01)
	_line_levels[id] = move_toward(float(_line_levels[id]), 1.0 if on else 0.0, step)
	line.visible = _line_levels[id] > 0.0
	line.mat.set_shader_parameter(&"level", _line_levels[id])


func _strip(id: String, points: PackedVector4Array, entry: bool, rim := PackedVector4Array()) -> void:
	var hard := CURVE.sharp()
	points = _thinned(points, float(_d["curve"]["tolerance_px"]))
	var cfg: Dictionary = _d["wave_line"]
	var line := STRIP.new()
	line.setup(SHADER, points, float(cfg["width_px"]) * 0.5 + EDGE, LINE_CELL, rim)
	for row: Array in [[&"plain", true], [&"sharp", hard], [&"core_w", float(cfg["width_px"])], [&"loop_len", _loop_len],
			[&"tint", Color(TabBackdrop.tok(cfg["color"]), float(cfg["alpha"]))]]:
		line.mat.set_shader_parameter(row[0], row[1])
	var neon := STRIP.new()
	neon.setup(SHADER, points, float(_d["halo_w"]) + EDGE, CELL, rim)
	var mouth := float(_d["curve"]["sharp_mouth_px"] if hard else _d["mouth_px"])
	for row: Array in [[&"loop_len", _loop_len], [&"sharp", hard], [&"mouth", mouth if entry else 0.0],
			[&"join", float(_d["join_px"]) if entry and not hard else 0.0]]:
		neon.mat.set_shader_parameter(row[0], row[1])
	for key in PASSED:
		neon.mat.set_shader_parameter(key, float(_d[key]))
	add_child(neon)
	add_child(line)
	_strips[id] = neon
	_lines[id] = line
	_levels[id] = 0.0
	_line_levels[id] = 0.0


## Wejście do miejsca, w którym zlewa się z obchodem. Miara kończy się tam, gdzie obchód ma punkt zejścia, więc
## mienienie przechodzi bez skoku; poświata łuku gaśnie w miarę zbliżania, bo dalej świeci już obchód. Kanciasta
## dochodzi pełna do samego obchodu – wspólne światło odejmuje shader.
func _entry(id: StringName, loop: PackedVector4Array) -> PackedVector4Array:
	var out := PackedVector4Array()
	var step := float(_d["curve"]["sample_px"])
	var from := CURVE.join_at(id) - LAYOUT.entry_len(id)
	if CURVE.sharp():
		# nić wychodzi spod progu drzwi, gdy stoi on za początkiem drogi (bramy na górze)
		var start := CURVE.point_at(id, 0.0)
		var back := DOOR.threshold(String(id), start) - start
		if back.dot(CURVE.point_at(id, step) - start) < 0.0:
			out.append(_point(start + back, from - back.length(), 1.0))
	for s in CURVE.entry_marks(id):
		var at := CURVE.point_at(id, s)
		if CURVE.sharp():
			out.append(_point(at, from + s, 1.0))
			continue
		var far := INF
		for p in loop:
			far = minf(far, at.distance_to(Vector2(p.x, p.y)))
		out.append(_point(at, from + s, smoothstep(step * 0.5, float(_d["halo_w"]), far)))
		if at.distance_to(CURVE.loop_at(from + s)) < MERGED:
			break
	return out


## Odcinki obchodu, których światło sięga do światła wejścia (pary końców).
func _beside(road: PackedVector4Array, loop: PackedVector4Array) -> PackedVector4Array:
	var out := PackedVector4Array()
	for i in range(1, loop.size()):
		var a := Vector2(loop[i - 1].x, loop[i - 1].y)
		var b := Vector2(loop[i].x, loop[i].y)
		for k in range(1, road.size()):
			var near := Geometry2D.get_closest_points_between_segments(a, b, Vector2(road[k - 1].x, road[k - 1].y),
				Vector2(road[k].x, road[k].y))
			if near[0].distance_to(near[1]) < float(_d["halo_w"]) * 2.0:
				out.append_array([loop[i - 1], loop[i]])
				break
	return out


static func _point(at: Vector2, s: float, glow: float) -> Vector4:
	return Vector4(at.x, at.y, s, glow)


## Bez punktów, które leżą na prostej między sąsiadami (z dokładnością `tolerance` px) – shader ma ich limit.
static func _thinned(points: PackedVector4Array, tolerance: float) -> PackedVector4Array:
	var out := PackedVector4Array([points[0]])
	var from := 0
	for to in range(2, points.size()):
		for k in range(from + 1, to):
			var a := Vector2(points[from].x, points[from].y)
			var b := Vector2(points[to].x, points[to].y)
			var p := Vector2(points[k].x, points[k].y)
			var glow := lerpf(points[from].w, points[to].w, float(k - from) / (to - from))
			if p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b)) > tolerance \
					or absf(points[k].w - glow) > GLOW_STEP:
				from = to - 1
				out.append(points[from])
				break
	out.append(points[-1])
	return out
