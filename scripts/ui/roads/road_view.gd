# Jedna droga na posadzce (27.12.2026): wejście albo cały obchód – wydeptany pas ze strzałkami (shaders/road.gdshader).
# Prostokąt węzła = obrys łamanej z zapasem. Siła pasa i strzałek dochodzi do `aim()`; „Ogranicz ruch”: od razu i bez
# biegnącego światła strzałek.
extends ColorRect

const SHADER := preload("res://shaders/road.gdshader")
const HALF_W := 35.0
const PAD := 56.0
const MAX_POINTS := 24  # jak w shaderze
const FADE_S := 0.35
const BEAT_S := 0.28

var _mat := ShaderMaterial.new()
var _level := 0.0
var _arrows := 0.0
var _to := Vector2.ZERO  # (pas, strzałki)
var _t := 0.0


## `points` – łamana w px świata, `gap` – odstęp strzałek.
func setup(points: Array, gap: float) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	material = _mat
	visible = false
	var box := Rect2(points[0], Vector2.ZERO)
	for p: Vector2 in points:
		box = box.expand(p)
	box = box.grow(PAD)
	position = box.position.floor()
	size = box.size.ceil()
	var pts := PackedVector2Array()
	var at := PackedFloat32Array()
	var total := 0.0
	for i in mini(points.size(), MAX_POINTS):
		if i > 0:
			total += (points[i - 1] as Vector2).distance_to(points[i])
		pts.append((points[i] as Vector2) - position)
		at.append(total)
	var n := pts.size()
	pts.resize(MAX_POINTS)
	at.resize(MAX_POINTS)
	for row: Array in [[&"pts", pts], [&"at", at], [&"count", n], [&"rect_px", size], [&"seed", position],
			[&"half_w", HALF_W], [&"dust", Pal.BONE_SHADE], [&"dirt", Pal.VOID_DEEP], [&"chalk", Pal.BONE],
			[&"stain", Pal.SCAB_DARK], [&"gap", total / maxf(1.0, roundf(total / gap))]]:
		_mat.set_shader_parameter(row[0], row[1])
	_mat.shader = SHADER


func aim(level: float, arrows: float) -> void:
	_to = Vector2(level, arrows)


func tick(delta: float) -> void:
	var step := 1.0 if Settings.reduce_motion else delta / FADE_S
	_level = move_toward(_level, _to.x, step)
	_arrows = move_toward(_arrows, _to.y, step)
	visible = _level > 0.0 or _arrows > 0.0
	if not visible:
		return
	_t += delta
	_mat.set_shader_parameter(&"level", _level)
	_mat.set_shader_parameter(&"arrows", _arrows)
	_mat.set_shader_parameter(&"beat", -1.0 if Settings.reduce_motion else floorf(_t / BEAT_S))
