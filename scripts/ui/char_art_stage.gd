# CharArtStage – ilustracja postaci na cały ekran (`char_screen_<id>`, 1920×1080, filtr liniowy). Zmiana postaci:
# cięcie przez czerń w motywie postaci (CharEnterFx, shaders/char_enter_stage.gdshader); „Ogranicz ruch” – zwykłe
# przenikanie FADE_S (shaders/char_fog_transition.gdshader). Tylko wygląd.
# Przerwane wejście zaczyna od tej ilustracji, którą bardziej widać. CharEnterFx.alive – powolny oddech
# kadru (±1 %, postać odrobinę mocniej niż tło) i nakładka mgły,
# żaru i migotania ognia (shaders/char_enter_alive.gdshader).
# `push_in` – dojazd kadru przy zatwierdzeniu.
class_name CharArtStage
extends TextureRect

signal swapped  # w trakcie przejścia (ekran zakryty) – moment podmiany treści UI

const SHADER := preload("res://shaders/char_fog_transition.gdshader")
const ENTER_SHADER := preload("res://shaders/char_enter_stage.gdshader")
const ALIVE_SHADER := preload("res://shaders/char_enter_alive.gdshader")
const BREATH_S := 7.0
const BREATH_MID := 1.011  # kadr oddycha w 1,001…1,021 – brzeg ilustracji nigdy nie wchodzi w ekran
const BREATH_AMP := 0.01
const FIGURE_BREATH := 0.008
const PUSH_IN := 0.07
const FADE_S := 0.2
const ART_PREFIX := "char_screen_"

var _mat: ShaderMaterial
var _fog_mat: ShaderMaterial
var _enter_mat: ShaderMaterial
var _alive_rect: ColorRect
var _alive_mat: ShaderMaterial
var _char_id := ""
var _clock := 0.0
var _p := 1.0
var _push := 0.0
var _push_tw: Tween
var _tw: Tween
var _old: Texture2D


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
	_mat.set_shader_parameter(&"fade_only", true)
	material = _mat
	_fog_mat = _mat
	_enter_mat = ShaderMaterial.new()
	_enter_mat.shader = ENTER_SHADER
	_enter_mat.set_shader_parameter(&"ink", Pal.INK)


static func art_id(char_id: String) -> StringName:
	return StringName(ART_PREFIX + char_id)


## Czas pełnego przejścia (zależny od „Ogranicz ruch”).
static func duration() -> float:
	return CharEnterFx.DURATION if CharEnterFx.cuts() else FADE_S


## Pokazuje ilustrację postaci `char_id`. `animate` – cięciem od obecnej (albo od czerni, gdy nic nie było);
## `swapped` przychodzi, gdy ekran jest zakryty (bez animacji – od razu).
func show_character(char_id: String, animate: bool) -> void:
	var id := art_id(char_id)
	var tex := UiAssets.texture(id, Vector2i(1920, 1080))
	if _tw != null:
		_tw.kill()
	var old := texture
	var cut := CharEnterFx.cuts()
	if cut and _p < CharEnterFx.SWAP_AT:
		old = _old  # przerwane na początku: na ekranie nadal głównie poprzednia ilustracja
	_old = old
	_use_material(cut, char_id)
	_mat.set_shader_parameter(&"has_old", old != null)
	_mat.set_shader_parameter(&"old_tex", old)
	var ts := Vector2(tex.get_size())
	_mat.set_shader_parameter(&"aspect", ts.x / maxf(1.0, ts.y))  # pole mgły w proporcjach ilustracji
	texture = tex
	_update_alive_art(char_id)
	if not animate:
		_set_progress(1.0)
		swapped.emit()
		return
	_set_progress(0.0)
	var d := duration()
	_tw = create_tween()
	var at := CharEnterFx.SWAP_AT if cut else 0.5
	_tw.tween_method(_set_progress, 0.0, at, d * at)
	_tw.tween_callback(func() -> void: swapped.emit())
	_tw.tween_method(_set_progress, at, 1.0, d * (1.0 - at))


func busy() -> bool:
	return _tw != null and _tw.is_running()


## Dojazd kadru w głąb (zatwierdzenie postaci).
func push_in(s: float) -> void:
	_push_tw = create_tween()
	_push_tw.tween_method(func(v: float) -> void: _push = v, 0.0, PUSH_IN, s).set_trans(Tween.TRANS_QUAD) \
		.set_ease(Tween.EASE_IN)


## Kadr wraca na miejsce (zatwierdzenie nie doszło do skutku).
func reset_push() -> void:
	if _push_tw != null:
		_push_tw.kill()
	_push = 0.0


func _use_material(cut: bool, char_id: String) -> void:
	_mat = _enter_mat if cut else _fog_mat
	material = _mat
	_mat.set_shader_parameter(&"fig", CharEnterFx.figure(char_id))
	if not cut:
		return
	CharEnterFx.apply_colors(_mat, char_id)
	_mat.set_shader_parameter(&"new_tex", UiAssets.texture(art_id(char_id), Vector2i(1920, 1080)))
	_mat.set_shader_parameter(&"mask", CharEnterFx.motif(char_id))
	_mat.set_shader_parameter(&"cut_shift", CharEnterFx.BUTCHER_SHIFT if char_id == "butcher" else 0.0)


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
	_alive_mat.set_shader_parameter(&"fig", CharEnterFx.figure(char_id))
	_alive_mat.set_shader_parameter(&"ember", CharEnterFx.colors(char_id)["ember"])


func _set_progress(v: float) -> void:
	_p = v
	_mat.set_shader_parameter(&"progress", v)
