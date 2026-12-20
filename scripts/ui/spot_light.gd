# Snop światła z góry na towar / komorę – efekt najechania (20.12.2026, autor: „jak lasery, tylko mniejsza wersja,
# taka ala podświetlająca”; sklep: biały `bone`, Alembik: zielony `grace`). Wspólny komponent dla ekranów.
# Shader shaders/spot_light.gdshader (addytywnie, kolor tylko z tokenów Pal). Spoczynek = słaba poświata
# (`idle_power`, 0 = nic), najechanie = pełny snop; przejście ~0,12 s (Tween). „Ogranicz ruch”: bez animacji
# przejścia i bez falowania (czas shadera stoi).
#
# API:  var l := SpotLight.make(Pal.BONE, Vector2(260, 520))   # rozmiar prostokąta snopu (px ekranu)
#       parent.add_child(l); l.position = ...                     # snop rysowany od górnej krawędzi w dół
#       l.set_lit(true)  /  l.set_lit(false)                      # najechanie / zejście
#       l.idle_power = 0.12; l.lit_power = 1.0                    # opcjonalnie
#       l.set_shape(top_half, bot_half, pool_y)                   # kształt stożka (px, px, ułamek wysokości)
class_name SpotLight
extends ColorRect

const SHADER := preload("res://shaders/spot_light.gdshader")
const FADE_S := 0.12

@export var idle_power := 0.0
@export var lit_power := 1.0

var lit := false
var _power := 0.0
var _tw: Tween
var _t := 0.0
var _mat: ShaderMaterial


static func make(tint: Color, sz: Vector2) -> SpotLight:
	var l := SpotLight.new()
	l.size = sz
	l.custom_minimum_size = sz
	l.set_tint(tint)
	return l


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	color = Color(1, 1, 1, 1)
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	material = _mat
	resized.connect(func() -> void: _mat.set_shader_parameter(&"px_size", size))


func _ready() -> void:
	_mat.set_shader_parameter(&"px_size", size)
	_set_power(lit_power if lit else idle_power)


func set_tint(c: Color) -> void:
	_mat.set_shader_parameter(&"tint", c)


## Kształt stożka: pół-szerokość źródła u góry i snopu na dole (px), środek plamy (ułamek wysokości).
func set_shape(top_half: float, bot_half: float, pool_y := 0.86) -> void:
	_mat.set_shader_parameter(&"top_half", top_half)
	_mat.set_shader_parameter(&"bot_half", bot_half)
	_mat.set_shader_parameter(&"pool_y", pool_y)


## Najechanie (true) / zejście (false); `instant` – bez przejścia.
func set_lit(on: bool, instant := false) -> void:
	lit = on
	var target := lit_power if on else idle_power
	if _tw != null and _tw.is_valid():
		_tw.kill()
	if instant or Settings.reduce_motion or not is_inside_tree():
		_set_power(target)
		return
	_tw = create_tween()
	_tw.tween_method(_set_power, _power, target, FADE_S).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _set_power(v: float) -> void:
	_power = v
	_mat.set_shader_parameter(&"power", v)
	visible = v > 0.001


func _process(delta: float) -> void:
	if Settings.reduce_motion or not visible:
		return
	_t += delta
	_mat.set_shader_parameter(&"t", _t)
