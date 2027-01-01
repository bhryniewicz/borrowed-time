# LivingArt – ożywia ilustrację w dowolnym TextureRect, nie zmieniając samego obrazu (autor 1.01.2027: „spróbujmy
# zanimować jedną z grafik na eventy”). Ruch robi shaders/living_art.gdshader z trzech map ilustracji
# (`<mapy>_depth`, `_move`, `_light` w data/assets.json). Następna ilustracja = jej mapy (generator
# w art/v3/living_art/) i wpis w balance.json → ui.living_art.pictures; wpis może nadpisać każdą liczbę wspólną.
#   LivingArt.attach(obraz, &"encounter_bad_escape_bg")  – null, gdy ilustracja nie ma wpisu albo ruch jest wyłączony
# „Ogranicz ruch”: obraz bez materiału, dokładnie jak plik. Nic nie liczy, nie czyta stanu gry.
extends Node

const SHADER := preload("res://shaders/living_art.gdshader")
const CFG := "ui.living_art"
const FOG := &"boss_splash_fog"
const MAPS: Array[String] = ["depth", "move", "light"]
const NUMBERS: Array[String] = ["loop_s", "breath_px", "breath_s", "sway_px", "sway_s", "twitch_px", "twitch_s",
	"flow_px", "flow_s", "mist", "mist_back", "glow", "glow_s", "shafts", "bubbles", "eye_glow", "blink_s", "steam",
	"steam_s"]
const POINTS := {"sparks": 4, "eyes": 4, "vents": 2}  # listy [x, y, …] w px ilustracji i ich miejsca w shaderze

## Zegar wspólny: po powrocie na ekran ruch idzie dalej.
static var clock := 0.0

## Siła ruchu narasta od 0, więc na wejściu nic nie przeskakuje.
var amount := 0.0
var _set: Dictionary
var _pic: TextureRect
var _mat := ShaderMaterial.new()
var _look := Vector2.ZERO


func _init(pic: TextureRect, values: Dictionary) -> void:
	name = "LivingArt"
	_pic = pic
	_set = values


## Ustawia zegar pętli (sondy).
static func seek(s: float) -> void:
	clock = s


static func attach(pic: TextureRect, id: StringName) -> Node:
	var all: Dictionary = DB.balance.get_value(CFG, {})
	var own: Variant = (all.get("pictures", {}) as Dictionary).get(String(id))
	if not bool(all.get("on", false)) or not own is Dictionary:
		return null
	var n := new(pic, all.merged(own, true))
	pic.add_child(n)
	return n


func _ready() -> void:
	_mat.shader = SHADER
	for m in MAPS:
		_mat.set_shader_parameter(StringName(m + "_map"), UiAssets.texture(StringName("%s_%s" % [_set["maps"], m])))
	_mat.set_shader_parameter(&"fog", UiAssets.texture(FOG))
	_mat.set_shader_parameter(&"art_px", _pic.texture.get_size())
	_mat.set_shader_parameter(&"air_at", _pair("air_at"))
	for k in NUMBERS:
		_mat.set_shader_parameter(StringName(k), float(_set[k]))
	for k: String in POINTS:
		var at := PackedVector4Array()
		for p: Array in _set.get(k, []):
			at.append(Vector4(p[0], p[1], p[2], p[3]))
		at.resize(POINTS[k])
		_mat.set_shader_parameter(StringName(k), at)
	_process(0.0)


func _process(delta: float) -> void:
	if Settings.reduce_motion:
		_pic.material = null
		amount = 0.0
		return
	_pic.material = _mat
	var loop_s := float(_set["loop_s"])
	clock = fposmod(clock + delta, loop_s)
	amount = minf(amount + delta / maxf(float(_set["fade_s"]), 0.01), 1.0)
	var view := _pic.get_viewport_rect().size
	var mouse := (_pic.get_viewport().get_mouse_position() / view * 2.0 - Vector2.ONE).clampf(-1.0, 1.0)
	_look = _look.lerp(-mouse, 1.0 - exp(-delta * float(_set["look_ease"])))
	var turn := TAU * clock / loop_s * maxf(roundf(loop_s / float(_set["drift_s"])), 1.0)
	var drift := Vector2(sin(turn), sin(turn * 2.0 + 0.8)) * _pair("drift_px")
	_mat.set_shader_parameter(&"loop", clock / loop_s)
	_mat.set_shader_parameter(&"amount", amount)
	_mat.set_shader_parameter(&"look", _look * _pair("look_px") + drift)
	_mat.set_shader_parameter(&"push", float(_set["push"]) * (0.5 - 0.5 * cos(turn)))


func _pair(key: String) -> Vector2:
	return Vector2(_set[key][0], _set[key][1])
