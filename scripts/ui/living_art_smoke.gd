# Kłęby dymu ożywionej ilustracji (LivingArt): malowane plamy płyną od źródła, rosną i rzedną. Jeden węzeł = jedno
# źródło z listy `smoke`. Układ zależy tylko od zegara pętli, więc pętla nie ma szwu. Pola: art/v3/living_art/README.md.
# living_art_bits.gd (kurz, iskry, krople, kartki) dziedziczy rozkład w czasie, a rysuje co innego.
extends Node2D

const SHADER := preload("res://shaders/living_art_smoke.gdshader")
const MOVES := preload("res://scripts/ui/living_art_moves.gd")
const SHEET := 2  # kłęby w pliku: 2 × 2
const SPREAD := 0.7  # część życia kłębu, na którą rozkłada się wybuch

var _src: Dictionary
var _seed := 0.0
var _force := 0.0
var _shift := Vector2.ZERO  # o tyle przesunęło się źródło przyczepione do wycinka (`on`)
var _moves: MOVES
var _tex: Texture2D
var _points: PackedVector2Array
var _colors: PackedColorArray
var _uvs: PackedVector2Array


func _init(tex: Texture2D, source: Dictionary, index: int, moves: MOVES, uniforms: Dictionary) -> void:
	_tex = tex
	_src = source
	_seed = index * 97.0
	_moves = moves
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var mat := ShaderMaterial.new()
	mat.shader = _shader()
	for k: StringName in uniforms:
		mat.set_shader_parameter(k, uniforms[k])
	material = mat


func _shader() -> Shader:
	return SHADER


## `from` źródła w px ilustracji (bez rozrzutu).
func source_at() -> Vector2:
	return Vector2(_src["from"][0], _src["from"][1])


func show_at(force: float, flash: float, shift := Vector2.ZERO) -> void:
	_force = force
	_shift = shift
	(material as ShaderMaterial).set_shader_parameter(&"flash", flash)
	queue_redraw()


## Wszystkie kłęby jedną siatką. Węzeł to Node2D: Control o rozmiarze 0 nie rysuje się wcale.
func _draw() -> void:
	_points.clear()
	_colors.clear()
	_uvs.clear()
	if _src.has("event"):
		_burst_of_event()
	else:
		_steady()
	if _points.is_empty():
		return
	var order := PackedInt32Array()
	for q in range(0, _points.size(), 4):
		order.append_array([q, q + 1, q + 2, q, q + 2, q + 3])
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), order, _points, _colors, _uvs,
		PackedInt32Array(), PackedFloat32Array(), _tex.get_rid())


func _steady() -> void:
	var life := float(_src["life_s"])
	var burst := float(_src.get("burst_s", 0.0))
	var every := _moves.every(burst if burst > 0.0 else life)
	if burst <= 0.0:
		life = every
	var n := int(_src["n"])
	for i in n:
		var lag := float(i) / n * (life * SPREAD if burst > 0.0 else life)
		var t := fposmod(_moves.clock - lag - float(_src.get("at_s", 0.0)), _moves.loop_s)
		var u := fmod(t, every) / life
		if u < 1.0:
			_puff(_src, u, _seed + i * 13.0 + floorf(t / every) * 7.0)


## Wybuch `delay_s` po początku zdarzenia, rozłożony na `spread_s`.
func _burst_of_event() -> void:
	var t := _moves.since(_src["event"]) - float(_src.get("delay_s", 0.0))
	var n := int(_src["n"])
	for i in n:
		var u := (t - float(i) / n * float(_src.get("spread_s", 0.15))) / float(_src["life_s"])
		if u >= 0.0 and u < 1.0:
			_puff(_src, u, _seed + i * 13.0)


func _puff(src: Dictionary, u: float, key: float) -> void:
	var from: Array = src["from"]
	var go: Array = src["go"]
	var big: Array = src["size"]
	var a := _hash(key)
	var b := _hash(key + 0.37)
	var c := _hash(key + 0.71)
	var k := 1.0 - pow(1.0 - u, 1.6) if src.has("event") or float(src.get("burst_s", 0.0)) > 0.0 else u
	var at := Vector2(from[0] + (a - 0.5) * 2.0 * from[2], from[1] + (b - 0.5) * 2.0 * from[3])
	at += Vector2(go[0], go[1]) * k * lerpf(0.75, 1.2, c)
	at += _shift * (1.0 - u)
	var r := lerpf(big[0], big[1], k) * lerpf(0.75, 1.25, b)
	at += Vector2(sin(u * TAU * 0.9 + a * TAU), 0.35 * cos(u * TAU * 0.7 + c * TAU)) * r * 0.35
	var turn := (a - 0.5) + (b - 0.5) * u * 2.4
	var fade := smoothstep(0.0, 0.22, u) * (1.0 - smoothstep(0.45, 1.0, u))
	var col := Color(float(src.get("light", 1.0)), float(src.get("out", 1.0)), 0.0, float(src["alpha"]) * fade * _force)
	var x := Vector2.from_angle(turn) * r
	var y := x.orthogonal() * -1.0
	var cell := Vector2(floorf(a * SHEET), floorf(c * SHEET)) / SHEET
	var step := Vector2.ONE / SHEET
	_points.append_array([at - x - y, at + x - y, at + x + y, at - x + y])
	_colors.append_array([col, col, col, col])
	_uvs.append_array([cell, cell + Vector2(step.x, 0), cell + step, cell + Vector2(0, step.y)])


static func _hash(v: float) -> float:
	return fposmod(sin(v * 12.9898 + 4.1) * 43758.5453, 1.0)
