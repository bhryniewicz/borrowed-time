# Biała poświata gniazda (01.01.2027): prostokąt z shaderem `nest_glow` na posadzce pod Maszynami. Używa go widok gniazd
# (nest_view.gd) i wycinek sali na ekranie kupna (site_card.gd). Tylko rysuje.
extends ColorRect

const SHADER := preload("res://shaders/nest_glow.gdshader")
const SIZE := Vector2(300, 230)
const CENTER := Vector2(150, 150)
const WHITE := 0.55  # kość rozbielona
const BREATH := Vector2(0.62, 1.0)  # oddech wolnego gniazda
const BREATH_S := 1.5
const HOT_PULSE := 0.1  # wskazane tylko lekko drga

var _mat := ShaderMaterial.new()
var _power := 0.0
var _hot := 0.0
var _t := 0.0


func _init() -> void:
	name = "Glow"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = SIZE
	_mat.shader = SHADER
	_mat.set_shader_parameter(&"rect_px", SIZE)
	_mat.set_shader_parameter(&"center_px", CENTER)
	_mat.set_shader_parameter(&"tint", Pal.BONE.lerp(Color.WHITE, WHITE))
	material = _mat
	visible = false


## Środek obręczy w układzie rodzica.
func put(at: Vector2) -> void:
	position = (at - CENTER).round()


## `on` – siła docelowa 0…1, `hot` – wskazane albo wybrane, `k` – krok wygładzania, `phase` – przesunięcie oddechu.
func ease_to(on: float, hot: bool, k: float, delta: float, phase := 0.0) -> void:
	var still := Settings.reduce_motion
	_t += 0.0 if still else delta
	_power = lerpf(_power, on, k)
	_hot = lerpf(_hot, 1.0 if hot else 0.0, k)
	visible = _power > 0.01
	if not visible:
		return
	var wave := 0.5 if still else 0.5 + 0.5 * sin(_t / BREATH_S * TAU + phase)
	var breath := lerpf(lerpf(BREATH.x, BREATH.y, wave), 1.0 - HOT_PULSE * (1.0 - wave), _hot)
	_mat.set_shader_parameter(&"power", _power * breath)
	_mat.set_shader_parameter(&"hot", _hot)
	_mat.set_shader_parameter(&"t", _t)


func power() -> float:
	return _power
