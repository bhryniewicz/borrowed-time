# Świetlna trasa stworów (autor 29.12.2026): gdy horda stoi, na posadzce płynie linia światła od wylotów po obchodzie –
# dokładnie po łamanych, po których idą stwory (`run.room` ze snapshotu). Rysuje shaders/path_glow.gdshader, jeden
# prostokąt na wejście i jeden na obchód. Barwa wg piętra, reszta liczb: balance.json `ui.path_glow`.
# „Ogranicz ruch”: linia świeci, ale nie płynie, i zapala się od razu.
extends Control

const GATE := preload("res://scripts/ui/route/route_gate.gd")
const SHADER := preload("res://shaders/path_glow.gdshader")
const CONFIG := "ui.path_glow"
const MAX_POINTS := 24  # jak w shaderze
const TINTS := {"green": Pal.GRACE, "blue": Pal.VOLT, "violet": GATE.VIOLET, "gold": Pal.GOLD}
const LOOP_ID := "loop"
const BEND_FULL := 0.6  # rad: od takiego skrętu grot gaśnie całkiem
## Klucze danych przekazywane shaderowi bez zmian.
const PASSED: Array[StringName] = [&"half_w", &"halo_w", &"halo", &"thread_w", &"arrow_px", &"tail", &"shade"]

var _d: Dictionary = {}
var _strips: Dictionary = {}  # id wejścia / loop -> ColorRect
var _levels: Dictionary = {}  # id -> 0–1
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
	_levels.clear()
	_d = DB.balance.get_value(CONFIG, {})
	if room.is_empty() or _d.is_empty():
		return
	var loop := _points(room["loop"])
	loop.append(loop[0])
	var at := _lengths(loop, 0.0)
	_loop_len = at[-1]
	_strip(LOOP_ID, loop, at, false)
	for p: Dictionary in room["paths"]:
		var pts := _points(p["points"])
		var own := _lengths(pts, 0.0)
		# miara wejścia kończy się tam, gdzie obchód ma punkt `join` – groty przechodzą bez skoku
		_strip(str(p["path_id"]), pts, _lengths(pts, at[int(p["join"])] - own[-1]), true)


## `active` – wejścia następnej fali, `on` – horda stoi.
func sync(active: Dictionary, on: bool, depth: int, delta: float) -> void:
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
		var strip := _strips[id] as ColorRect
		strip.visible = _levels[id] > 0.0
		if not strip.visible:
			continue
		var mat := strip.material as ShaderMaterial
		mat.set_shader_parameter(&"tint", tint)
		mat.set_shader_parameter(&"core", core)
		mat.set_shader_parameter(&"flow", _flow)
		mat.set_shader_parameter(&"level", smoothstep(0.0, 1.0, float(_levels[id])) * float(_d["brightness"]))


## Czy świeci: wejście `id` albo obchód (`loop`).
func lit(id: String) -> bool:
	return _strips.has(id) and (_strips[id] as Control).visible


func tint() -> Color:
	return (_strips[LOOP_ID].material as ShaderMaterial).get_shader_parameter(&"tint")


func _strip(id: String, points: Array[Vector2], at: PackedFloat32Array, entry: bool) -> void:
	var box := Rect2(points[0], Vector2.ZERO)
	for p in points:
		box = box.expand(p)
	box = box.grow(float(_d["halo_w"]))
	var c := ColorRect.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.position = box.position.floor()
	c.size = box.size.ceil()
	c.visible = false
	var pts := PackedVector2Array()
	for p in points:
		pts.append(p - c.position)
	var n := mini(pts.size(), MAX_POINTS)
	var bend := _bends(points, entry)
	bend.resize(MAX_POINTS)
	pts.resize(MAX_POINTS)
	at.resize(MAX_POINTS)
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	for row: Array in [[&"pts", pts], [&"at", at], [&"bend", bend], [&"count", n], [&"rect_px", c.size],
			[&"loop_len", _loop_len],
			[&"gap", _loop_len / maxf(1.0, roundf(_loop_len / float(_d["gap_px"])))],
			[&"mouth", float(_d["mouth_px"]) if entry else 0.0], [&"join", float(_d["join_px"]) if entry else 0.0]]:
		mat.set_shader_parameter(row[0], row[1])
	for key in PASSED:
		mat.set_shader_parameter(key, float(_d[key]))
	c.material = mat
	add_child(c)
	_strips[id] = c
	_levels[id] = 0.0


static func _points(raw: Array) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for p: Array in raw:
		out.append(Vector2(float(p[0]), float(p[1])))
	return out


## Droga od początku łamanej do każdego punktu, liczona od `from`.
static func _lengths(points: Array[Vector2], from: float) -> PackedFloat32Array:
	var out := PackedFloat32Array([from])
	for i in range(1, points.size()):
		out.append(out[-1] + points[i - 1].distance_to(points[i]))
	return out


## Jak ostro droga skręca w każdym punkcie, 0–1; wejście kończy się zakrętem, obchód zamyka się w punkcie 0.
static func _bends(points: Array[Vector2], entry: bool) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var last := points.size() - 1
	for i in points.size():
		var before := points[i] - points[i - 1 if i > 0 else last - 1]
		var after := points[i + 1 if i < last else 1] - points[i]
		out.append(clampf(absf(before.angle_to(after)) / BEND_FULL, 0.0, 1.0))
	if entry:
		out[0] = 0.0
		out[last] = 1.0
	return out
