# CharArtStage – ilustracja postaci na cały ekran (`char_screen_<id>`, 1920×1080, filtr liniowy) z przejściem
# „czarna mgła” (shaders/char_fog_transition.gdshader): mgła napływa od brzegów, zakrywa starą ilustrację, potem
# rozstępuje się od środka i odsłania nową (FOG_S). „Ogranicz ruch” – zwykłe przenikanie FADE_S.
# `dim` – przyciemnienie ilustracji (zablokowana postać prawie czarna). Wspólne dla wyboru postaci i planszy
# odblokowania. Tylko wygląd.
# Warianty wejścia a / b / c (CharEnterFx.variant, shaders/char_enter_stage.gdshader) – to samo API i ten sam sygnał
# `swapped`; `side` – kierunek wyboru (1 w prawo, −1 w lewo). Przerwane wejście zaczyna od tej ilustracji, którą
# bardziej widać. CharEnterFx.alive – powolny oddech kadru (±1 %, postać odrobinę mocniej niż tło) i nakładka mgły,
# żaru i migotania ognia (shaders/char_enter_alive.gdshader). `push_in` – dojazd kadru przy zatwierdzeniu.
class_name CharArtStage
extends TextureRect

signal swapped  # połowa przejścia (ekran zakryty mgłą) – moment podmiany treści UI

const SHADER := preload("res://shaders/char_fog_transition.gdshader")
const ENTER_SHADER := preload("res://shaders/char_enter_stage.gdshader")
const ALIVE_SHADER := preload("res://shaders/char_enter_alive.gdshader")
const BREATH_S := 7.0
const BREATH_MID := 1.011  # kadr oddycha w 1,001…1,021 – brzeg ilustracji nigdy nie wchodzi w ekran
const BREATH_AMP := 0.01
const FIGURE_BREATH := 0.008
const PUSH_IN := 0.07
const FOG_S := 0.46
const FADE_S := 0.2
const ART_PREFIX := "char_screen_"

var side := 1

var _mat: ShaderMaterial
var _fog_mat: ShaderMaterial
var _enter_mat: ShaderMaterial
var _alive_rect: ColorRect
var _alive_mat: ShaderMaterial
var _char_id := ""
var _clock := 0.0
var _p := 1.0
var _push := 0.0
var _tw: Tween
var _old: Texture2D
var _dim := 0.0
var _dim_old := 0.0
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
	_fog_mat = _mat
	_enter_mat = ShaderMaterial.new()
	_enter_mat.shader = ENTER_SHADER
	_enter_mat.set_shader_parameter(&"ink", Pal.INK)
	_enter_mat.set_shader_parameter(&"fog_light", Pal.VOID_DEEP)


static func art_id(char_id: String) -> StringName:
	return StringName(ART_PREFIX + char_id)


## Czas pełnego przejścia (zależny od „Ogranicz ruch”).
static func duration() -> float:
	return FADE_S if Settings.reduce_motion else float(CharEnterFx.DURATION.get(CharEnterFx.active(), FOG_S))


## Pokazuje ilustrację postaci `char_id`. `animate` – przez mgłę od obecnej (albo od czerni, gdy nic nie było);
## `swapped` przychodzi w połowie przejścia (bez animacji – od razu).
func show_character(char_id: String, dim: float, animate: bool) -> void:
	var id := art_id(char_id)
	var tex := UiAssets.texture(id, Vector2i(1920, 1080))
	if _tw != null:
		_tw.kill()
	var old := texture
	var enter := CharEnterFx.active()
	if enter != &"fog" and _p < float(CharEnterFx.SWAP_AT[enter]):
		old = _old  # przerwane na początku: na ekranie nadal głównie poprzednia ilustracja
	else:
		_dim_old = _dim
	_old = old
	_use_material(enter, char_id, dim)
	_mat.set_shader_parameter(&"has_old", old != null)
	_mat.set_shader_parameter(&"old_tex", old)
	_mat.set_shader_parameter(&"dim_old", _dim_old)
	_mat.set_shader_parameter(&"dim_new", dim)
	var ts := Vector2(tex.get_size())
	_mat.set_shader_parameter(&"aspect", ts.x / maxf(1.0, ts.y))  # pole mgły w proporcjach ilustracji
	texture = tex
	_dim = dim
	_update_alive_art(char_id)
	if not animate:
		_set_progress(1.0)
		swapped.emit()
		return
	_n += 1
	_mat.set_shader_parameter(&"seed", fmod(float(_n) * 0.6180339, 1.0) * 17.0)
	_mat.set_shader_parameter(&"fade_only", Settings.reduce_motion)
	_set_progress(0.0)
	var d := duration()
	_tw = create_tween()
	if enter != &"fog":
		var at := float(CharEnterFx.SWAP_AT[enter])
		_tw.tween_method(_set_progress, 0.0, at, d * at)
		_tw.tween_callback(func() -> void: swapped.emit())
		_tw.tween_method(_set_progress, at, 1.0, d * (1.0 - at))
		return
	_tw.tween_method(_set_progress, 0.0, 0.5, d * 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_tw.tween_callback(func() -> void: swapped.emit())
	_tw.tween_method(_set_progress, 0.5, 1.0, d * 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func busy() -> bool:
	return _tw != null and _tw.is_running()


## Dojazd kadru w głąb (zatwierdzenie postaci).
func push_in(s: float) -> void:
	var tw := create_tween()
	tw.tween_method(func(v: float) -> void: _push = v, 0.0, PUSH_IN, s).set_trans(Tween.TRANS_QUAD) \
		.set_ease(Tween.EASE_IN)


func _use_material(enter: StringName, char_id: String, dim: float) -> void:
	_mat = _fog_mat if enter == &"fog" else _enter_mat
	material = _mat
	_mat.set_shader_parameter(&"fig", CharEnterFx.figure(char_id))
	if enter == &"fog":
		return
	var locked := dim > 0.0
	CharEnterFx.apply_colors(_mat, char_id, locked)
	_mat.set_shader_parameter(&"new_tex", UiAssets.texture(art_id(char_id), Vector2i(1920, 1080)))
	_mat.set_shader_parameter(&"mode", int(CharEnterFx.MODE[enter]))
	_mat.set_shader_parameter(&"flip", float(side))
	_mat.set_shader_parameter(&"mask", UiAssets.texture(CharEnterFx.BRUSH_ID, Vector2i(960, 540)) \
		if enter == &"a" else CharEnterFx.motif(char_id, locked))
	_mat.set_shader_parameter(&"cut_shift", CharEnterFx.BUTCHER_SHIFT if char_id == "butcher" and not locked else 0.0)


func _process(delta: float) -> void:
	var on := CharEnterFx.is_alive()
	if on:
		_clock += delta
	var zoom := 1.0 + _push
	var breath := 0.0
	if on:
		var s := sin(_clock * TAU / BREATH_S)
		zoom += BREATH_MID - 1.0 + BREATH_AMP * s
		breath = FIGURE_BREATH * (0.5 + 0.5 * sin(_clock * TAU / BREATH_S - 0.9))
	_mat.set_shader_parameter(&"zoom", zoom)
	_mat.set_shader_parameter(&"breath", breath)
	if on and _alive_rect == null:
		_build_alive()
	if _alive_rect == null:
		return
	_alive_rect.visible = on
	_alive_mat.set_shader_parameter(&"zoom", zoom)
	_alive_mat.set_shader_parameter(&"breath", breath)
	_alive_mat.set_shader_parameter(&"clock", _clock)
	_alive_mat.set_shader_parameter(&"amount", smoothstep(0.8, 1.0, _p) if _tw != null and _tw.is_running() \
		else move_toward(float(_alive_mat.get_shader_parameter(&"amount")), 1.0, delta * 2.0))


func _build_alive() -> void:
	_alive_mat = ShaderMaterial.new()
	_alive_mat.shader = ALIVE_SHADER
	_alive_mat.set_shader_parameter(&"mist", Pal.ASH_LIGHT)
	_alive_mat.set_shader_parameter(&"amount", 1.0)
	_alive_rect = ColorRect.new()
	_alive_rect.name = "Alive"
	_alive_rect.material = _alive_mat
	_alive_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_alive_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_alive_rect)
	_update_alive_art(_char_id)


func _update_alive_art(char_id: String) -> void:
	_char_id = char_id
	if _alive_mat == null:
		return
	_alive_mat.set_shader_parameter(&"art_tex", texture)
	_alive_mat.set_shader_parameter(&"dim", _dim)
	_alive_mat.set_shader_parameter(&"fig", CharEnterFx.figure(char_id))
	_alive_mat.set_shader_parameter(&"ember", CharEnterFx.colors(char_id, _dim > 0.0)["ember"])


func _set_progress(v: float) -> void:
	_p = v
	_mat.set_shader_parameter(&"progress", v)
