# CharEnter3D – MAKIETA zmiany bohatera (24.12.2026, do oceny autora, niewpięta w ekran wyboru): trójwymiarowy przedmiot
# wchodzącej postaci zabiera starą ilustrację i odsłania nową. Skazaniec – pękający łańcuch, Rzeźnik – cięcie tasaka,
# Pokutnik – witraż i krucyfiks, Hazardzista – talia i kości, Zegarmistrz – zegarek z przysłoną.
# Klatki wyrenderowane poza grą w three.js (art/v3/three/char_enter/ – README tam); w grze to tekstury z manifestu
# `char_enter_3d_<id>` (+ `_mask`, `_path`) i shaders/char_enter_3d.gdshader. Ilustracje są żywe, nie wypalone w taśmie.
# Użycie: węzeł na cały ekran; `play(id, stara, nowa)`. Sygnał `hit` = uderzenie (miejsce na dźwięk).
# Settings.reduce_motion albo brak taśm → zwykłe przenikanie. `prepare(id)` wczytuje taśmy w wątku z wyprzedzeniem.
class_name CharEnter3D
extends TextureRect

signal hit(char_id: String)
signal finished(char_id: String)

const SHADER := preload("res://shaders/char_enter_3d.gdshader")
const PREFIX := "char_enter_3d_"
const PARTS := {&"sheet": "", &"mask": "_mask", &"path": "_path"}
## Klatki na sekundę taśm; 49 klatek = 0,82 s.
const FPS := 60.0
const FADE_S := 0.2
## Najdłuższy krok (s) – po przycięciu na wczytywaniu ruch nie przeskakuje.
const MAX_STEP := 1.0 / 30.0
## Wstrząs po uderzeniu: siła (px ekranu 1920), kierunek, wygaszanie (s).
const SHAKE_PX := {"condemned": 13.0, "butcher": 9.0, "penitent": 12.0, "gambler": 5.0, "clockmaker": 6.0}
const SHAKE_DIR := {"condemned": Vector2(1.0, 0.35), "butcher": Vector2(0.86, 0.51), "penitent": Vector2(0.25, 1.0),
	"gambler": Vector2(0.4, 1.0), "clockmaker": Vector2(0.3, 1.0)}
const SHAKE_S := 0.26
## Nowa ilustracja dojeżdża od tylu ponad 1 do 1:1.
const PUSH := 0.035

var speed := 1.0  # sonda: zwolnione tempo
var _id := ""
var _t := 0.0
var _fade := false
var _hit_sent := false
var _old: Texture2D
var _over: TextureRect
var _mats: Dictionary = {}


func _init() -> void:
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_SCALE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_over = TextureRect.new()
	_over.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_over.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_over.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_over.visible = false
	add_child(_over)


func _ready() -> void:
	set_process(active())  # Godot sam włącza _process przy wejściu do drzewa


func active() -> bool:
	return _id != ""


## Gra wejście postaci `char_id`; wywołane w trakcie poprzedniego – zaczyna od razu nowe.
func play(char_id: String, old: Texture2D, new: Texture2D) -> void:
	_id = char_id
	_t = 0.0
	_hit_sent = false
	_old = old
	texture = new
	var mat: ShaderMaterial = null if Settings.reduce_motion else _material(char_id)
	_fade = mat == null
	material = mat
	_over.visible = _fade
	_over.texture = old
	if mat != null:
		mat.set_shader_parameter(&"old_tex", old)
		mat.set_shader_parameter(&"new_tex", new)
	_apply()
	set_process(true)


func prepare(char_id: String) -> void:
	if _mats.has(char_id):
		return
	for s: String in PARTS.values():
		var id := StringName(PREFIX + char_id + s)
		if UiAssets.has_file(id):
			ResourceLoader.load_threaded_request(_path(id))


## Oddaje pamięć taśm (ok. 150 MB na postać).
func release() -> void:
	if not active():
		material = null
		_mats.clear()


func duration() -> float:
	return FADE_S if _fade else _num("frames", 1.0) / FPS


func _process(delta: float) -> void:
	_t += minf(delta, MAX_STEP) * speed
	if not _fade and not _hit_sent and _t >= _num("hit_frame") / FPS:
		_hit_sent = true
		hit.emit(_id)
	if _t >= duration():
		var id := _id
		_id = ""
		material = null
		_over.visible = false
		set_process(false)
		finished.emit(id)
		return
	_apply()


func _apply() -> void:
	if _fade:
		_over.modulate.a = 1.0 - clampf(_t / FADE_S, 0.0, 1.0)
		return
	var mat := material as ShaderMaterial
	# +0,001: czas z sumy kroków 1/60 nie może cofnąć o klatkę przez zaokrąglenie
	mat.set_shader_parameter(&"frame", minf(floorf(_t * FPS + 0.001), _num("frames", 1.0) - 1.0))
	var fs := Vector2(UiAssets.frame_size(StringName(PREFIX + _id)))
	var win := size if size.x > 0.0 else fs
	mat.set_shader_parameter(&"cover", win / (fs * maxf(win.x / fs.x, win.y / fs.y)))
	var at := _num("hit_frame") / FPS
	var k := clampf(1.0 - (_t - at) / SHAKE_S, 0.0, 1.0) if _t >= at else 0.0
	mat.set_shader_parameter(&"shake", (SHAKE_DIR.get(_id, Vector2.DOWN) as Vector2) * cos((_t - at) * 80.0)
		* float(SHAKE_PX.get(_id, 0.0)) * k * k / Vector2(1920, 1080))
	var u := clampf((_t - at) / (duration() - at), 0.0, 1.0)
	mat.set_shader_parameter(&"zoom", 1.0 + PUSH * pow(1.0 - u, 3.0))


func _material(char_id: String) -> ShaderMaterial:
	if _mats.has(char_id):
		return _mats[char_id]
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	for u: StringName in PARTS:
		var id := StringName(PREFIX + char_id + String(PARTS[u]))
		if not UiAssets.has_file(id):
			push_warning("CharEnter3D: brak taśmy '%s' – zwykłe przenikanie" % id)
			return null
		var tex := _load(_path(id))  # poza pamięcią UiAssets, żeby release() naprawdę zwalniał
		mat.set_shader_parameter(u, _floats(tex) if u == &"path" else tex)
	var e := UiAssets.entry(StringName(PREFIX + char_id))
	var cols := float(e.get("columns", 1))
	mat.set_shader_parameter(&"grid", Vector2(cols, ceilf(float(e.get("frames", 1)) / cols)))
	mat.set_shader_parameter(&"frame_px", Vector2(UiAssets.frame_size(StringName(PREFIX + char_id))))
	_mats[char_id] = mat
	return mat


## Liczby float32 zapisane bajtami w RGBA8 (4 piksele pliku) → jeden piksel RGBAF.
func _floats(tex: Texture2D) -> ImageTexture:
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


func _num(key: String, fallback := 0.0) -> float:
	return float(UiAssets.entry(StringName(PREFIX + _id)).get(key, fallback))
