# CharArtStage – ilustracja postaci na cały ekran (`char_screen_<id>`, 1920×1080, filtr liniowy) z przejściem
# „czarna mgła” (shaders/char_fog_transition.gdshader): mgła napływa od brzegów, zakrywa starą ilustrację, potem
# rozstępuje się od środka i odsłania nową (FOG_S). „Ogranicz ruch” – zwykłe przenikanie FADE_S.
# `dim` – przyciemnienie ilustracji (zablokowana postać prawie czarna). Wspólne dla wyboru postaci i planszy
# odblokowania. Tylko wygląd.
class_name CharArtStage
extends TextureRect

signal swapped  # połowa przejścia (ekran zakryty mgłą) – moment podmiany treści UI

const SHADER := preload("res://shaders/char_fog_transition.gdshader")
const FOG_S := 0.46
const FADE_S := 0.2
const ART_PREFIX := "char_screen_"

var _mat: ShaderMaterial
var _tw: Tween
var _dim := 0.0
var _n := 0


func _init() -> void:
	name = "Art"
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_SCALE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	_mat.set_shader_parameter(&"ink", Pal.INK)
	_mat.set_shader_parameter(&"fog_light", Pal.VOID_DEEP)
	_mat.set_shader_parameter(&"progress", 1.0)
	material = _mat


static func art_id(char_id: String) -> StringName:
	return StringName(ART_PREFIX + char_id)


## Czas pełnego przejścia (zależny od „Ogranicz ruch”).
static func duration() -> float:
	return FADE_S if Settings.reduce_motion else FOG_S


## Pokazuje ilustrację postaci `char_id`. `animate` – przez mgłę od obecnej (albo od czerni, gdy nic nie było);
## `swapped` przychodzi w połowie przejścia (bez animacji – od razu).
func show_character(char_id: String, dim: float, animate: bool) -> void:
	var id := art_id(char_id)
	var tex := UiAssets.texture(id, Vector2i(1920, 1080))
	if _tw != null:
		_tw.kill()
	var old := texture
	_mat.set_shader_parameter(&"has_old", old != null)
	_mat.set_shader_parameter(&"old_tex", old)
	_mat.set_shader_parameter(&"dim_old", _dim)
	_mat.set_shader_parameter(&"dim_new", dim)
	var ts := Vector2(tex.get_size())
	_mat.set_shader_parameter(&"aspect", ts.x / maxf(1.0, ts.y))  # pole mgły w proporcjach ilustracji
	texture = tex
	_dim = dim
	if not animate:
		_mat.set_shader_parameter(&"progress", 1.0)
		swapped.emit()
		return
	_n += 1
	_mat.set_shader_parameter(&"seed", fmod(float(_n) * 0.6180339, 1.0) * 17.0)
	_mat.set_shader_parameter(&"fade_only", Settings.reduce_motion)
	_mat.set_shader_parameter(&"progress", 0.0)
	var d := duration()
	_tw = create_tween()
	_tw.tween_method(_set_progress, 0.0, 0.5, d * 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_tw.tween_callback(func() -> void: swapped.emit())
	_tw.tween_method(_set_progress, 0.5, 1.0, d * 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func busy() -> bool:
	return _tw != null and _tw.is_running()


func _set_progress(v: float) -> void:
	_mat.set_shader_parameter(&"progress", v)
