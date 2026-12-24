# AlembicDistillPipes – rury wokół maszyny destylacji (autor 24.12.2026: „rury, w których płynie taki neonowy, ładny
# kolor”). Same kształtki są w skórce panelu, tu tylko płyn i poświata: shaders/alembic_pipes.gdshader z mapy
# `distill_pipes_flow` (droga wzdłuż rury, art/v3/three/alembic_distill/pack_panel.py). Płyn cieknie leniwie, pędzi
# razem z bębnem, po wciśnięciu „destyluj” idzie przez rury impuls, przy wygranej wszystko rozbłyska, przy X gaśnie.
# „Ogranicz ruch” – stoi i świeci stałym światłem (po X też gaśnie, od razu).
class_name AlembicDistillPipes
extends TextureRect

const SHADER := preload("res://shaders/alembic_pipes.gdshader")
const MAP := &"distill_pipes_flow"
const CALM := 58.0  # px/s
const RUSH := 460.0  # przy pełnym biegu bębna
const EASE_S := 0.18
const PULSE_V := 1500.0  # px/s
const PULSE_END := 1300.0
const PULSE_OFF := -999.0
const HEAT_S := 0.9  # tyle gaśnie błysk wygranej
const RUSH_HEAT := 0.35
const DIE_S := 0.8
const DEAD := 0.06
const STILL_POWER := 0.92

var power := 1.0  # przemiana panelu (jak światło bębna)
var reel: StoneDrum

var _flow := 0.0
var _speed := CALM
var _heat := 0.0
var _pulse := PULSE_OFF
var _life := 1.0
var _dying := false
var _mat := ShaderMaterial.new()


func _init() -> void:
	name = "Pipes"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mat.shader = SHADER
	for p: Array in [[&"deep", Pal.VOID_DEEP], [&"dark", Pal.GRACE_DARK], [&"light", Pal.GRACE], [&"pale", Pal.BONE]]:
		_mat.set_shader_parameter(p[0], p[1])
	texture = UiAssets.texture(MAP)
	_mat.set_shader_parameter(&"flow_map", texture)
	material = _mat
	size = texture.get_size()


## Impuls od herbu przez wszystkie rury („destyluj”).
func surge() -> void:
	if not Settings.reduce_motion:
		_pulse = 0.0


## Wygrana: rozbłysk i impuls.
func win() -> void:
	_dying = false
	if not Settings.reduce_motion:
		_heat = 1.0
		_pulse = 0.0


## Porażka: płyn staje i gaśnie.
func die() -> void:
	_dying = true
	_heat = 0.0
	_pulse = PULSE_OFF


func _process(delta: float) -> void:
	var still := Settings.reduce_motion
	var run := clampf(reel.vel / StoneDrum.SPEED, 0.0, 1.0) if reel != null and not still else 0.0
	var want := 0.0 if _dying else lerpf(CALM, RUSH, run)
	_speed = lerpf(_speed, want, minf(1.0, delta / EASE_S))
	_heat = maxf(0.0, _heat - delta / HEAT_S)
	_life = move_toward(_life, DEAD if _dying else 1.0, 1.0 if still else delta / DIE_S)
	if not still:
		_flow += _speed * delta
		if _pulse > PULSE_OFF:
			_pulse += PULSE_V * delta
			if _pulse > PULSE_END:
				_pulse = PULSE_OFF
	var k := _life
	if _dying and not still and _life > DEAD:  # migocze, zanim zgaśnie
		k *= 0.55 if int(_life * 22.0) % 3 == 0 else 1.0
	_mat.set_shader_parameter(&"flow", _flow)
	_mat.set_shader_parameter(&"pulse", _pulse)
	_mat.set_shader_parameter(&"heat", maxf(_heat * _heat, run * RUSH_HEAT))
	_mat.set_shader_parameter(&"power", power * k * (STILL_POWER if still else 1.0))
