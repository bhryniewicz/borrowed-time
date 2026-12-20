# ReelWinFxSlash – cięcie jednej linii wygranej (shader reel_winfx_slash): prostokąt wzdłuż odcinka A→B.
# Właściciel (ReelWinFx) co klatkę ustawia głowicę, ogon, żar, wiek rany, błysk i krycie.
class_name ReelWinFxSlash
extends Node2D

const SHADER := "res://shaders/reel_winfx_slash.gdshader"
const MARGIN := 90.0
const THICK := 130.0

var _len := 1.0
var _mat: ShaderMaterial


func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_mat = ReelWinFxKit.material(SHADER, {"c_bone": Pal.BONE, "c_alarm": Pal.ALARM, "c_blood": Pal.BLOOD,
		"c_scab": Pal.SCAB, "c_ink": Pal.INK})
	material = _mat


func setup(a: Vector2, b: Vector2, wmax: float, glow_r: float, flash_len: float) -> void:
	position = a
	rotation = (b - a).angle()
	_len = maxf(1.0, a.distance_to(b))
	_mat.set_shader_parameter(&"len", _len)
	_mat.set_shader_parameter(&"margin", MARGIN)
	_mat.set_shader_parameter(&"thick", THICK)
	_mat.set_shader_parameter(&"wmax", wmax)
	_mat.set_shader_parameter(&"glow_r", glow_r)
	_mat.set_shader_parameter(&"flash_len", flash_len)
	queue_redraw()


func state(head: float, tail: float, ember: float, age: float, flash: float, fade: float) -> void:
	_mat.set_shader_parameter(&"head", head)
	_mat.set_shader_parameter(&"tail", tail)
	_mat.set_shader_parameter(&"ember", ember)
	_mat.set_shader_parameter(&"age", age)
	_mat.set_shader_parameter(&"flash", flash)
	_mat.set_shader_parameter(&"fade", fade)
	visible = fade > 0.001


func _draw() -> void:
	draw_rect(Rect2(-MARGIN, -THICK * 0.5, _len + MARGIN * 2.0, THICK), Pal.BONE)
