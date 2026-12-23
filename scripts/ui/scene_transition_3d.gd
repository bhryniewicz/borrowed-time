# Przejścia między ekranami z klatek 3D (eksperyment 23.12.2026). Klatki wyrenderowane poza grą w three.js
# (art/v3/three/transitions/ – README tam); w grze to zwykłe tekstury z manifestu + dwa shadery Godota.
#   gate    – żelazne wrota zatrzaskują się na ekranie (pieczęć z klepsydrą), po podmianie otwierają się w głąb;
#   shatter – ekran pęka jak kryształ na bryły, które odlatują w głąb; na licach brył leży zrzut starego ekranu.
# Użycie: dziecko dowolnego węzła; `play(&"gate", func() -> void: router.show(...))`. `on_covered` woła się raz, gdy
# stary ekran jest w całości zakryty (gate – po zatrzaśnięciu, shatter – od razu pod zamrożonym zrzutem). Długie
# ładowanie w `on_covered` nie zjada klatek (delta ograniczona do MAX_STEP). `prepare(kind)` wczytuje taśmy
# w wątku z wyprzedzeniem, `release()` oddaje pamięć karty (ok. 60–90 MB na przejście).
# Settings.reduce_motion albo brak taśm → krótkie ściemnienie; headless → sama podmiana, bez obrazu.
class_name SceneTransition3D
extends CanvasLayer

signal covered(kind: StringName)
signal finished(kind: StringName)

const GATE := &"gate"
const SHATTER := &"shatter"
const KINDS: Array[StringName] = [GATE, SHATTER]

## Klatki na sekundę taśm (czas trwania = liczba klatek / FPS).
const FPS := 30.0
## Wrota: zamknięte po podmianie ekranu (s), zanim zaczną się otwierać.
const GATE_HOLD_S := 0.28
## Wrota: wstrząs (px ekranu 1920) i rozbłysk po zatrzaśnięciu, czas wygaszania (s).
const GATE_SHAKE_PX := 11.0
const GATE_FLASH := 0.55
const GATE_IMPACT_S := 0.2
## Pęknięcie: klatki, w których obraz na bryłach zabarwia się na fiolet (od, do).
const TINT_FROM := 8.0
const TINT_TO := 22.0
## „Ogranicz ruch”: ściemnienie i rozjaśnienie (s, każde).
const FADE_S := 0.12
## Najdłuższy krok czasu przejścia (s) – po przycięciu na ładowaniu animacja nie przeskakuje.
const MAX_STEP := 1.0 / 30.0
const LAYER := 60

const TEX := {
	GATE: {&"sheet": &"transition_gate", &"shut": &"transition_gate_shut"},
	SHATTER: {&"light": &"transition_shatter", &"ids": &"transition_shatter_ids", &"xf": &"transition_shatter_uv"},
}
const SHADERS := {
	GATE: preload("res://shaders/scene_transition_gate.gdshader"),
	SHATTER: preload("res://shaders/scene_transition_shatter.gdshader"),
}

var _rect: ColorRect
var _kind: StringName = &""
var _fade := false
var _t := 0.0
var _covered_at := -1.0
var _on_covered := Callable()
var _mats: Dictionary = {}


func _init() -> void:
	layer = LAYER
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	_rect = ColorRect.new()
	_rect.name = "Frame"
	_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	_rect.visible = false
	add_child(_rect)
	set_process(false)


func active() -> bool:
	return _kind != &""


## Uruchamia przejście; false = już trwa inne albo nieznany rodzaj (wtedy `on_covered` nie jest wołane).
func play(kind: StringName, on_covered := Callable()) -> bool:
	if active() or not KINDS.has(kind):
		return false
	if DisplayServer.get_name() == "headless":
		if on_covered.is_valid():
			on_covered.call()
		covered.emit(kind)
		finished.emit(kind)
		return true
	_kind = kind
	_on_covered = on_covered
	_t = 0.0
	_covered_at = -1.0
	var mat: ShaderMaterial = null if Settings.reduce_motion else _material(kind)
	if mat != null and kind == SHATTER and not _capture(mat):
		mat = null
	_fade = mat == null
	_rect.material = mat
	_rect.color = Color(Pal.INK, 0.0) if _fade else Color.WHITE
	_rect.visible = true
	_apply()
	set_process(true)
	return true


## Wczytuje taśmy przejścia w wątku (np. przy wejściu na ekran, z którego gracz zaraz wyjdzie).
func prepare(kind: StringName) -> void:
	if _mats.has(kind) or not TEX.has(kind):
		return
	for id: StringName in (TEX[kind] as Dictionary).values():
		if UiAssets.has_file(id):
			ResourceLoader.load_threaded_request(_path(id))


## Zwalnia taśmy (pamięć karty) – po przejściu, którego długo nie będzie.
func release() -> void:
	if not active():
		_rect.material = null
		_mats.clear()


func _process(delta: float) -> void:
	_t += minf(delta, MAX_STEP)
	if _covered_at < 0.0 and _t >= _cover_time():
		_t = _cover_time()
		_apply()
		_covered_at = _t
		if _on_covered.is_valid():
			_on_covered.call()
		covered.emit(_kind)
		return
	if _covered_at >= 0.0 and _t >= _duration():
		_finish()
		return
	_apply()


## Chwila pełnego zakrycia (s). Wrota: 1 klatka gry więcej, żeby obraz zatrzaśniętych wrót zdążył się pokazać.
func _cover_time() -> float:
	if _fade:
		return FADE_S
	return (_hit() + 1.0) / FPS if _kind == GATE else MAX_STEP


func _duration() -> float:
	if _fade:
		return FADE_S * 2.0
	return _frames() / FPS + (GATE_HOLD_S if _kind == GATE else 0.0)


func _apply() -> void:
	if _fade:
		_rect.color = Color(Pal.INK, clampf(1.0 - absf(_t / FADE_S - 1.0), 0.0, 1.0))
		return
	var mat := _rect.material as ShaderMaterial
	var win := _rect.get_viewport_rect().size
	var fs := Vector2(_frame_px())
	var k := maxf(win.x / fs.x, win.y / fs.y)
	mat.set_shader_parameter(&"cover", win / (fs * k))
	if _kind == GATE:
		_apply_gate(mat)
		return
	var f := minf(_t * FPS, _frames() - 1.0)
	mat.set_shader_parameter(&"frame", floorf(f))
	mat.set_shader_parameter(&"tint_k", smoothstep(TINT_FROM, TINT_TO, f))


func _apply_gate(mat: ShaderMaterial) -> void:
	var close_s := _hit() / FPS
	var open_at := close_s + GATE_HOLD_S
	mat.set_shader_parameter(&"is_shut", _t >= close_s and _t < open_at)
	var f := _t * FPS
	var last := _hit() - 1.0
	if _t >= open_at:
		f = _hit() + (_t - open_at) * FPS
		last = _frames() - 1.0
	mat.set_shader_parameter(&"frame", minf(f, last))
	mat.set_shader_parameter(&"last_frame", last)
	var hit := clampf(1.0 - (_t - close_s) / GATE_IMPACT_S, 0.0, 1.0) if _t >= close_s else 0.0
	hit *= hit
	var a := (_t - close_s) * 95.0
	mat.set_shader_parameter(&"shake", Vector2(sin(a * 0.7) * 0.4, cos(a)) * GATE_SHAKE_PX * hit / Vector2(1920, 1080))
	mat.set_shader_parameter(&"gain", 1.0 + GATE_FLASH * hit)


func _finish() -> void:
	var k := _kind
	_rect.visible = false
	if _rect.material != null and k == SHATTER:
		(_rect.material as ShaderMaterial).set_shader_parameter(&"old_tex", null)
	_kind = &""
	_on_covered = Callable()
	set_process(false)
	finished.emit(k)


## Ostatnia narysowana klatka gry (stary ekran) na lica brył.
func _capture(mat: ShaderMaterial) -> bool:
	var img := get_viewport().get_texture().get_image()
	if img == null or img.is_empty():
		return false
	mat.set_shader_parameter(&"old_tex", ImageTexture.create_from_image(img))
	return true


func _material(kind: StringName) -> ShaderMaterial:
	if _mats.has(kind):
		return _mats[kind]
	var mat := ShaderMaterial.new()
	mat.shader = SHADERS[kind]
	for u: StringName in TEX[kind]:
		var id: StringName = TEX[kind][u]
		if not UiAssets.has_file(id):
			push_warning("SceneTransition3D: brak taśmy '%s' – zwykłe ściemnienie" % id)
			return null
		# poza pamięcią podręczną UiAssets, żeby release() naprawdę zwalniał dużą taśmę
		var tex := _load(_path(id))
		mat.set_shader_parameter(u, _as_floats(tex) if u == &"xf" else tex)
	var main: StringName = (TEX[kind] as Dictionary).values()[0]
	var fs := Vector2(UiAssets.frame_size(main))
	var cols := float(UiAssets.entry(main).get("columns", 1))
	mat.set_shader_parameter(&"frame_px", fs)
	mat.set_shader_parameter(&"grid", Vector2(cols, ceilf(float(UiAssets.entry(main).get("frames", 1)) / cols)))
	_mats[kind] = mat
	return mat


## Macierze zapisane jako bajty float32 w RGBA8 → tekstura RGBAF (4 piksele pliku = 1 texel).
func _as_floats(tex: Texture2D) -> Texture2D:
	var img := tex.get_image()
	img.convert(Image.FORMAT_RGBA8)
	return ImageTexture.create_from_image(Image.create_from_data(img.get_width() / 4, img.get_height(), false,
		Image.FORMAT_RGBAF, img.get_data()))


func _load(path: String) -> Texture2D:
	if ResourceLoader.load_threaded_get_status(path) != ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
		return ResourceLoader.load_threaded_get(path) as Texture2D
	return load(path) as Texture2D


func _path(id: StringName) -> String:
	return "res://" + String(UiAssets.entry(id).get("file", ""))


func _main_id() -> StringName:
	return (TEX[_kind] as Dictionary).values()[0]


func _frame_px() -> Vector2i:
	return UiAssets.frame_size(_main_id())


func _frames() -> float:
	return float(UiAssets.entry(_main_id()).get("frames", 1))


## Pierwsza klatka otwierania (= liczba klatek zamykania) – `hit_frame` wpisu taśmy.
func _hit() -> float:
	return float(UiAssets.entry(_main_id()).get("hit_frame", 0))
