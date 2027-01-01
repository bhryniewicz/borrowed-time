# Ujęcie 1: ciemny dwór, w mroku otwierają się oczy, czerwona poświata odsłania demona, demon rozbija krzesło.
extends "res://scripts/ui/intro/intro_stage.gd"

const EYES_AT := 0.35
const LIGHT_AT := 1.0
const ROAR_AT := 1.5
const SMASH_AT := 3.05

var _bg: Sprite2D
var _back_glow: Sprite2D
var _body: Sprite2D
var _arm_r: Sprite2D
var _arm_l: Sprite2D
var _face: Sprite2D
var _eye_glow: Sprite2D
var _chair: Sprite2D
var _fg: Sprite2D
var _embers: Node2D
var _eyes := Vector2.ZERO


func build() -> void:
	_bg = layer(&"intro_s1_bg", 1.0)
	_back_glow = glow(Color(Pal.ALARM, 0.5), 1500.0)
	_arm_r = layer(&"intro_s1_armR", 1.25)
	_arm_l = layer(&"intro_s1_armL", 1.25)
	_body = layer(&"intro_s1_body", 1.25)
	_face = layer(&"intro_s1_face", 1.25)
	_eye_glow = glow(Color(Pal.ALARM, 0.7), 360.0)
	pivot(_arm_r, point(&"intro_s1_bg", "armR"))
	pivot(_arm_l, point(&"intro_s1_bg", "armL"))
	_eyes = point(&"intro_s1_bg", "eyes")
	pivot(_face, _eyes)
	_embers = embers(34, Color(Pal.ALARM, 0.8))
	_chair = Sprite2D.new()
	_chair.texture = tex(&"intro_chair_a")
	_chair.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_chair.modulate = Color(0.85, 0.42, 0.42)  # czerwone światło kadru
	add_child(_chair)
	_fg = layer(&"intro_s1_fg", 1.7)


func still() -> float:
	return 2.4


func apply(t: float) -> void:
	cue(t, EYES_AT, "intro_eyes")
	cue(t, ROAR_AT, "intro_roar")
	cue(t, SMASH_AT, "intro_crash")
	var roar := soft(t, ROAR_AT, ROAR_AT + 0.35) * (1.0 - soft(t, 2.5, 2.9))
	var jit := Vector2(sin(t * 63.0), cos(t * 51.0)) * 4.0 * roar
	cam(Vector2(0, 24.0 - 6.0 * t) + shake(t, SMASH_AT, 20.0, 0.5) + jit, 1.14 + 0.022 * t + 0.02 * roar)
	# światło: dwa mignięcia i zostaje
	var lit := soft(t, LIGHT_AT, LIGHT_AT + 0.5)
	if t > LIGHT_AT - 0.35 and t < LIGHT_AT + 0.25:
		lit = maxf(lit, 0.5 * float(fposmod(t * 9.0, 1.0) > 0.55))
	lit *= 0.93 + 0.07 * sin(t * 11.0) * sin(t * 7.3)
	_bg.modulate = Color(lit, lit, lit)
	_back_glow.position = spot(point(&"intro_s1_bg", "window"))
	_back_glow.modulate.a = lit * (0.75 + 0.35 * roar)
	var dark := 0.05 + 0.95 * lit
	for s: Sprite2D in [_body, _arm_r, _arm_l]:
		s.modulate = Color(dark, dark, dark)
	_fg.modulate = Color(lit, lit, lit) * 0.8 + Color(0, 0, 0, 0.2)
	# ramiona: opuszczone → w górę → cios prawą łapą
	var up := out_c(seg(t, ROAR_AT - 0.1, ROAR_AT + 0.35))
	var wind := soft(t, 2.55, 2.95) * (1.0 - soft(t, 2.95, SMASH_AT + 0.03))
	var hit := out_c(seg(t, SMASH_AT - 0.1, SMASH_AT + 0.08))
	_arm_r.rotation = lerpf(-1.15, 0.0, up) + 0.22 * wind - 1.5 * hit + 0.04 * sin(t * 5.0)
	_arm_l.rotation = lerpf(1.05, 0.0, up) + 0.45 * hit - 0.04 * sin(t * 4.3)
	var heave := Vector2(-26.0 * hit, 5.0 * sin(t * 2.6) + 16.0 * hit)
	for s2: Sprite2D in [_body, _arm_r, _arm_l, _face]:
		nudge(s2, heave)
	# oczy: szparka → otwarte, mrugnięcie przed rykiem
	var open := out_c(seg(t, EYES_AT, EYES_AT + 0.22)) * (1.0 - 0.95 * float(t > 0.84 and t < 0.92))
	_face.visible = open > 0.02
	_face.scale = Vector2(1.0, maxf(0.05, open)) * mag(1.25)
	_eye_glow.position = spot(_eyes + heave, 1.25)
	_eye_glow.modulate.a = open * (0.55 + 0.35 * roar)
	# krzesło leci w widza
	var f := seg(t, SMASH_AT, SMASH_AT + 0.95)
	_chair.visible = f > 0.0 and f < 1.0
	_chair.position = Vector2(520, 720).lerp(Vector2(260, 980), f * f) - Vector2(0, 260.0 * sin(f * PI * 0.8))
	_chair.scale = Vector2.ONE * lerpf(0.34, 3.6, f * f)
	_chair.rotation = -6.0 * f
	_embers.modulate.a = lit
	show_embers(_embers, t)
