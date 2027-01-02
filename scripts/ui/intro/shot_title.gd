# Ujęcie 6: sala gaśnie, znak UNDEVIL INC. nabity na ekran (ten sam MenuTitle co w menu).
extends "res://scripts/ui/intro/intro_stage.gd"

const LOGO_AT := Vector2(960, 530)
const LOGO_K := 1.35

var _bg: Sprite2D
var _press: Sprite2D
var _red: Sprite2D
var _logo: MenuTitle
var _embers: Node2D


func build() -> void:
	_bg = layer(&"intro_s5_bg")
	_press = layer(&"intro_s5_press")
	_red = glow(Color(Pal.ALARM, 0.35), 1700.0)
	_embers = embers(40, Color(Pal.ALARM, 0.8))
	_logo = MenuTitle.new()
	_logo.name = "Logo"
	_logo.scale = Vector2.ONE * LOGO_K
	add_child(_logo)
	_logo.stamp(0.35)


func still() -> float:
	return 1.5


func apply(t: float) -> void:
	cue(t, 0.0, "intro_title")
	var dim := lerpf(0.42, 0.16, soft(t, 0.0, 0.6))
	_bg.modulate = Color(dim, dim, dim)
	_press.modulate = _bg.modulate
	cam(Vector2(-395.0, 0) + _logo.shake, 1.0 + 0.01 * t)
	_logo.position = LOGO_AT + _logo.shake
	_red.position = LOGO_AT
	_red.modulate.a = 0.5 + 0.5 * soft(t, 0.5, 0.8)
	show_embers(_embers, t)
