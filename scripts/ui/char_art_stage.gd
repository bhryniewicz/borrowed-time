# CharArtStage – ilustracja postaci na cały ekran (`char_screen_<id>`, 1920×1080, filtr liniowy). Zmiana postaci
# (24.12.2026): trójwymiarowy przedmiot wchodzącej postaci zabiera starą ilustrację i odsłania nową (CharEnter3D);
# „Ogranicz ruch” albo brak taśmy na czas – zwykłe przenikanie FADE_S (shaders/char_fog_transition.gdshader), pierwsze
# wejście – obraz wyłania się z czerni przez FIRST_S. Tylko wygląd. Nic się nie kolejkuje: następna zmiana rusza od
# razu; przerwana przed uderzeniem – na poprzedniej ilustracji, po nim – na nowej.
# CharEnterFx.alive – powolny oddech kadru (±1 %, postać odrobinę mocniej niż tło) i nakładka mgły, żaru i migotania
# ognia (shaders/char_enter_alive.gdshader).
# Przy zmianie postaci pył i mgłę niesie podmuch w stronę ruchu, a kolor żaru przechodzi płynnie.
# `push_in` – dojazd kadru przy zatwierdzeniu. `prepare` – taśmy postaci, które można teraz wybrać.
class_name CharArtStage
extends TextureRect

signal swapped  # połowa przenikania („Ogranicz ruch”) – moment podmiany sztandaru; bez animacji – od razu

const SHADER := preload("res://shaders/char_fog_transition.gdshader")
const ALIVE_SHADER := preload("res://shaders/char_enter_alive.gdshader")
const BREATH_S := 7.0
const BREATH_MID := 1.011  # kadr oddycha w 1,001…1,021 – brzeg ilustracji nigdy nie wchodzi w ekran
const BREATH_AMP := 0.01
const FIGURE_BREATH := 0.008
const PUSH_IN := 0.07
const FADE_S := 0.2
const FIRST_S := 0.45
const WIND := 0.55  # podmuch przy zmianie postaci (wysokości ekranu / s)
const WIND_DROP := 3.2  # jak szybko słabnie (1/s)
const EMBER_S := 0.45  # czas przejścia koloru żaru
const ART_PREFIX := "char_screen_"
## „Ogranicz ruch”: zamiast lotu jeden nieruchomy odczyt nad detektorem (Pokutnik) – środek napisu, px 1920×1080.
const STILL_READOUT := {"penitent": Vector2(867, 300)}
const STILL_TEXT := "100%"

var _mat: ShaderMaterial
var _fx: CharEnter3D
var _alive_rect: ColorRect
var _alive_mat: ShaderMaterial
var _char_id := ""
var _clock := 0.0
var _p := 1.0
var _push := 0.0
var _push_tw: Tween
var _tw: Tween
var _old: Texture2D
var _old_id := ""
var _wind := 0.0
var _wind_x := 0.0
var _ember := Color.BLACK
var _ember_to := Color.BLACK
var _ember_step := 0.0
var _still: Label
var _still_left := 0.0


func _init() -> void:
	name = "Art"
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_SCALE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	_mat.set_shader_parameter(&"ink", Pal.INK)
	_mat.set_shader_parameter(&"progress", 1.0)
	material = _mat
	_fx = CharEnter3D.new()
	_fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fx.started.connect(_on_fx_started)
	_fx.hit.connect(func(_id: String) -> void: swapped.emit())
	_fx.missed.connect(func(_id: String) -> void: _fade(FADE_S))
	add_child(_fx)


static func art_id(char_id: String) -> StringName:
	return StringName(ART_PREFIX + char_id)


## Czas pełnego przejścia (zależny od „Ogranicz ruch”).
static func duration() -> float:
	return CharEnterFx.DURATION if CharEnterFx.cuts() else FADE_S


## Taśmy przejść postaci, które można wybrać następnym ruchem; pozostałe są zwalniane z pamięci.
func prepare(ids: PackedStringArray) -> void:
	_fx.want(ids if CharEnterFx.cuts() else PackedStringArray())


## Pokazuje ilustrację postaci `char_id`. `animate` – przejście z obecnej (albo z czerni, gdy nic nie było);
## `dir` – strona wyboru (podmuch pyłu): 1 następna, -1 poprzednia.
func show_character(char_id: String, animate: bool, dir := 1) -> void:
	var early := _old != null and busy() and not _fx.past_hit() and _p < 0.5
	if _tw != null:
		_tw.kill()
	if not early:
		_old = texture
		_old_id = _char_id
	texture = UiAssets.texture(art_id(char_id), Vector2i(1920, 1080))
	_mat.set_shader_parameter(&"has_old", _old != null)
	_mat.set_shader_parameter(&"old_tex", _old)
	_update_alive_art(char_id)
	_show_still(char_id if animate and not CharEnterFx.cuts() else "")
	if not animate:
		_fx.stop()
		_set_progress(1.0)
		_mat.set_shader_parameter(&"fig", CharEnterFx.figure(char_id))
		swapped.emit()
		return
	_wind = -WIND * dir
	if _old == null or not CharEnterFx.cuts():
		_fx.stop()
		_fade(FADE_S if _old != null or not CharEnterFx.cuts() else FIRST_S)
		return
	_set_progress(0.0)
	_mat.set_shader_parameter(&"fig", CharEnterFx.figure(_old_id))
	_fx.play(char_id, _old, texture, CharEnterFx.figure(_old_id), CharEnterFx.figure(char_id))


func busy() -> bool:
	return _fx.active() or (_tw != null and _tw.is_running())


## Taśma gra na wierzchu – pod nią leży już nowa ilustracja.
func _on_fx_started() -> void:
	_mat.set_shader_parameter(&"progress", 1.0)
	_mat.set_shader_parameter(&"fig", CharEnterFx.figure(_char_id))


## Nieruchomy odczyt przez czas zwykłego przejścia, potem znika bez ruchu; pusta / inna postać – od razu chowa.
func _show_still(char_id: String) -> void:
	_still_left = CharEnterFx.DURATION if STILL_READOUT.has(char_id) else 0.0
	if _still != null:
		_still.visible = _still_left > 0.0
	elif _still_left > 0.0:
		_still = UiBits.label(STILL_TEXT, &"LabelTimer", Pal.GRACE)
		_still.name = "StillReadout"
		_still.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_still)
	if _still_left > 0.0:
		_still.reset_size()
		_still.position = ((STILL_READOUT[char_id] as Vector2) / Vector2(1920, 1080) * size - _still.size * 0.5).round()


func _fade(s: float) -> void:
	_set_progress(0.0)
	_mat.set_shader_parameter(&"fig", CharEnterFx.figure(_char_id))
	_tw = create_tween()
	_tw.tween_method(_set_progress, 0.0, 0.5, s * 0.5)
	_tw.tween_callback(func() -> void: swapped.emit())
	_tw.tween_method(_set_progress, 0.5, 1.0, s * 0.5)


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


func _process(delta: float) -> void:
	if _still_left > 0.0:
		_still_left -= delta
		_still.visible = _still_left > 0.0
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
	_fx.view(zoom, breath)
	if _fx.active():
		_p = _fx.progress()
	if on and _alive_rect == null:
		_build_alive()
	if _alive_rect == null:
		return
	_alive_rect.visible = on
	_alive_mat.set_shader_parameter(&"zoom", zoom)
	_alive_mat.set_shader_parameter(&"breath", breath)
	_alive_mat.set_shader_parameter(&"clock", _clock)
	_wind *= exp(-WIND_DROP * delta)
	_wind_x -= _wind * delta
	_ember = _ember.lerp(_ember_to, clampf(delta / maxf(delta, _ember_step), 0.0, 1.0))
	_ember_step = maxf(0.0, _ember_step - delta)
	_alive_mat.set_shader_parameter(&"wind", _wind_x)
	_alive_mat.set_shader_parameter(&"ember", _ember)
	_alive_mat.set_shader_parameter(&"fire", smoothstep(0.7, 1.0, _p))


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
	_ember = _ember_to


func _update_alive_art(char_id: String) -> void:
	_char_id = char_id
	if _alive_mat == null:
		return
	_alive_mat.set_shader_parameter(&"art_tex", texture)
	_alive_mat.set_shader_parameter(&"fig", CharEnterFx.figure(char_id))
	_alive_mat.set_shader_parameter(&"gas", CharEnterFx.GAS.get(StringName(char_id), Vector4.ZERO))
	_ember_to = CharEnterFx.colors(char_id)["glow"]
	_ember_step = EMBER_S


func _set_progress(v: float) -> void:
	_p = v
	_mat.set_shader_parameter(&"progress", v)
