# Przejścia między ekranami z klatek 3D (23.12.2026). Klatki wyrenderowane poza grą w three.js
# (art/v3/three/transitions/ – README tam), potem pomalowane (paint.py); w grze to zwykłe
# tekstury z manifestu + shadery.
#   stamp  – ekran okazuje się zdjęciem na druku z teczki: stempel UNDEVIL uderza, teczka się zamyka i otwiera
#            na nowym ekranie (zatwierdzenie postaci);
#   portcullis – brama lochu: w kamiennym łuku spada krata z kolcami, za nią gaśnie stary ekran; krata idzie w górę,
#            schodami w dół w czerwony poblask, a tam nowy ekran (zjazd na głębszy poziom);
#   gate   – żelazne wrota (poprzednia fala, bez rozwoju).
# Użycie: dziecko dowolnego węzła; `play(&"stamp", func() -> void: router.show(...))`. `on_covered` woła się raz, gdy
# stary ekran jest w całości zakryty. Długie ładowanie w `on_covered` nie zjada klatek (delta ograniczona do
# MAX_STEP). `prepare(kind)` wczytuje taśmy w wątku z wyprzedzeniem, `release()` oddaje pamięć karty (ok. 150–180 MB
# na przejście biurowe). `arm(ekran, rodzaj)` = przejście do użycia raz: wczytuje się w tle, przy `play` przenosi się do
# korzenia drzewa (przeżywa podmianę ekranów) i samo się usuwa. Sygnał `hit` = uderzenie
# (stempel / kolce kraty); dźwięki: SOUNDS. `skip()` (klik, klawisz) – od razu do podmiany ekranu, drugi raz do końca.
# Settings.reduce_motion albo brak taśm → krótkie ściemnienie; headless → sama podmiana, bez obrazu.
class_name SceneTransition3D
extends CanvasLayer

signal hit(kind: StringName)
signal covered(kind: StringName)
signal finished(kind: StringName)

const GATE := &"gate"
const STAMP := &"stamp"
const PORTCULLIS := &"portcullis"
const KINDS: Array[StringName] = [GATE, STAMP, PORTCULLIS]

## Klatki na sekundę taśm; ruch ekranu, kamery i wstrząs liczone co klatkę gry.
const FPS := 30.0
## Wrota: zamknięte po podmianie ekranu (s), zanim zaczną się otwierać.
const GATE_HOLD_S := 0.28
## Wrota: wstrząs (px ekranu 1920) i rozbłysk po zatrzaśnięciu, czas wygaszania (s).
const GATE_SHAKE_PX := 11.0
const GATE_FLASH := 0.55
const GATE_IMPACT_S := 0.2
## Przejścia biurowe: zatrzymanie na ostrej klatce uderzenia i zakrycia (s).
const HIT_STOP_S := {STAMP: 0.07, PORTCULLIS: 0.05}
const COVER_HOLD_S := {STAMP: 0.12, PORTCULLIS: 0.0}
## Wstrząs po uderzeniu: siła (px ekranu 1920), kierunek, rozbłysk, wygaszanie (s).
const SHAKE_PX := {STAMP: 16.0, PORTCULLIS: 14.0}
const SHAKE_DIR := {STAMP: Vector2(0.35, 1.0), PORTCULLIS: Vector2(0.15, 1.0)}
const HIT_FLASH := 0.16
const SHAKE_S := 0.3
## Taśma pokazuje ruch z części klatki (migawka three.js) – tyle samo rozmywa się ekran na kartce.
const SHUTTER := 0.6
## Pędzel, którym malowany jest ekran leżący na kartce (px ekranu 1920) – miniatura ma być plamą, nie drukiem.
const BRUSH_PX := {STAMP: 11.0, PORTCULLIS: 9.0}
## Wiersze danych na klatkę i liczby w wierszu (office.js, pack.py).
const PATH_SUB := 4
const PATH_W := 12
## Dźwięki (data/audio.json): start przejścia, uderzenie, chwila podmiany ekranu – osobno, żeby przycięcie na
## ładowaniu nie rozjechało obrazu z dźwiękiem.
const SOUNDS := {
	STAMP: {&"hit": "transition_stamp_hit", &"covered": "transition_stamp_open"},
	PORTCULLIS: {&"start": "transition_portcullis_drop", &"hit": "transition_portcullis_slam",
		&"covered": "transition_portcullis_raise"},
}
## Klik / klawisz pomija dopiero po chwili (s) – drugi klik z podwójnego kliknięcia przycisku nic nie robi.
const SKIP_AFTER_S := 0.3
## „Ogranicz ruch”: ściemnienie i rozjaśnienie (s, każde).
const FADE_S := 0.12
## Najdłuższy krok czasu przejścia (s) – po przycięciu na ładowaniu animacja nie przeskakuje.
const MAX_STEP := 1.0 / 30.0
const LAYER := 60

const GATE_SHADER := preload("res://shaders/scene_transition_gate.gdshader")
const PAGE_SHADER := preload("res://shaders/scene_transition_page.gdshader")

var _rect: ColorRect
var _kind: StringName = &""
var _fade := false
var _t := 0.0
var _covered_at := -1.0
var _on_covered := Callable()
var _hit_sent := false
var _mats: Dictionary = {}
var _once := false  # `arm` – po zagraniu usuń węzeł
var _asked: Array[String] = []  # taśmy zamówione w wątku, jeszcze nieodebrane
var _paths: Dictionary = {}  # rodzaj → PackedFloat32Array (macierze, światło, warp)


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


## Przejście jednorazowe: czeka jako dziecko ekranu (znika razem z nim), taśmy wczytują się w tle; `play` przenosi je do
## korzenia drzewa, żeby przeżyło podmianę ekranów.
static func arm(screen: Node, kind: StringName) -> SceneTransition3D:
	var t := SceneTransition3D.new()
	t.name = "SceneTransition3D"
	t._once = true
	screen.add_child(t)
	if DisplayServer.get_name() != "headless" and not Settings.reduce_motion:
		t.prepare(kind)
	return t


func _exit_tree() -> void:
	if not active() and not _asked.is_empty():
		_drain(get_tree(), _asked.duplicate())
		_asked.clear()


## Niezagrane przejście (gracz się wycofał): odbiera zamówione taśmy, inaczej zostałyby w pamięci.
static func _drain(tree: SceneTree, paths: Array[String]) -> void:
	while not paths.is_empty():
		if ResourceLoader.load_threaded_get_status(paths[0]) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			await tree.process_frame
		else:
			ResourceLoader.load_threaded_get(paths.pop_front())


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
		if _once:
			queue_free()
		return true
	_kind = kind
	if _once:
		reparent(get_tree().root)
	_on_covered = on_covered
	_t = 0.0
	_covered_at = -1.0
	_hit_sent = false
	var mat: ShaderMaterial = null if Settings.reduce_motion else _material(kind)
	_fade = mat == null
	_rect.material = mat
	_rect.color = Color(Pal.INK, 0.0) if _fade else Color.WHITE
	_rect.visible = true
	_apply()
	set_process(true)
	_sound(&"start")
	return true


## Pominięcie: przed podmianą – od razu do niej, po podmianie – koniec.
func skip() -> void:
	if not active() or _t < SKIP_AFTER_S:
		return
	if _covered_at < 0.0:
		_hit_sent = true
		_t = _cover_time()
	elif _t > _covered_at + MAX_STEP:
		_t = _duration()


func _sound(moment: StringName) -> void:
	var ids: Dictionary = {} if _fade else SOUNDS.get(_kind, {})
	if ids.has(moment):
		AudioHub.play(str(ids[moment]))


func _input(event: InputEvent) -> void:
	if not active():
		return
	get_viewport().set_input_as_handled()  # ekran pod spodem to tylko obraz
	if event.is_pressed() and not event.is_echo() and not event is InputEventMouseMotion:
		skip()


## Wczytuje taśmy przejścia w wątku (np. przy wejściu na ekran, z którego gracz zaraz wyjdzie).
func prepare(kind: StringName) -> void:
	if _mats.has(kind) or not KINDS.has(kind):
		return
	for id: StringName in _tex_ids(kind).values():
		if UiAssets.has_file(id):
			var path := _path(id)
			if ResourceLoader.load_threaded_request(path) == OK:
				_asked.append(path)


## Zwalnia taśmy (pamięć karty) – po przejściu, którego długo nie będzie.
func release() -> void:
	if not active():
		_rect.material = null
		_mats.clear()
		_paths.clear()


func _process(delta: float) -> void:
	_t += minf(delta, MAX_STEP)
	if not _hit_sent and not _fade and _t >= _entry_f("hit_frame") / FPS:
		_hit_sent = true
		_sound(&"hit")
		hit.emit(_kind)
	if _covered_at < 0.0 and _t >= _cover_time():
		_t = _cover_time()
		_apply()
		_covered_at = _t
		if _on_covered.is_valid():
			_on_covered.call()
		covered.emit(_kind)
		_sound(&"covered")
		return
	if _covered_at >= 0.0 and _t >= _duration():
		_finish()
		return
	_apply()


## Chwila podmiany ekranu (s): pełne zakrycie + 1 klatka taśmy, żeby jego obraz zdążył się pokazać.
func _cover_time() -> float:
	if _fade:
		return FADE_S
	if _kind == GATE:
		return (_entry_f("hit_frame") + 1.0) / FPS
	return _entry_f("cover_frame") / FPS + float(HIT_STOP_S[_kind]) + MAX_STEP


func _duration() -> float:
	if _fade:
		return FADE_S * 2.0
	var hold := GATE_HOLD_S if _kind == GATE else float(HIT_STOP_S[_kind]) + float(COVER_HOLD_S[_kind])
	return _entry_f("frames", 1.0) / FPS + hold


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
	_apply_page(mat)


## Klatka taśmy z zatrzymaniami: x = klatka (z ułamkiem), y = numer ostrej klatki albo -1.
func _page_frame() -> Vector2:
	var t := _t
	var i := 0
	for h: Array in [["hit_frame", HIT_STOP_S], ["cover_frame", COVER_HOLD_S]]:
		var at := _entry_f(h[0])
		var hold := float((h[1] as Dictionary)[_kind])
		if hold <= 0.0:  # bez zatrzymania – taśma nie ma tej ostrej klatki
			continue
		if t < at / FPS:
			break
		if t < at / FPS + hold:
			return Vector2(at, i)
		t -= hold
		i += 1
	return Vector2(minf(t * FPS, _entry_f("frames", 1.0) - 0.001), -1.0)


func _apply_page(mat: ShaderMaterial) -> void:
	var ff := _page_frame()
	var f := ff.x
	var base := floorf(f)
	mat.set_shader_parameter(&"still", ff.y)
	mat.set_shader_parameter(&"frame", base)
	mat.set_shader_parameter(&"lit", _path_at(f, 9))
	var warp := Basis.IDENTITY
	var a := _page(f)
	var b := a
	if ff.y < 0.0:
		if _path_at(base, 10) > 0.5:  # ruch kamery nad kartką – taśma 30 kl./s dosuwana do bieżącej chwili
			warp = _page(base + SHUTTER * 0.5).inverse() * _page(f + SHUTTER * 0.5)
		else:
			a = _page(base)
			f = base
		b = _page(f + SHUTTER)
	mat.set_shader_parameter(&"warp", warp)
	mat.set_shader_parameter(&"page_a", a)
	mat.set_shader_parameter(&"page_b", b)
	var at := _entry_f("hit_frame") / FPS
	var k := clampf(1.0 - (_t - at) / SHAKE_S, 0.0, 1.0) if _t >= at else 0.0
	k *= k
	mat.set_shader_parameter(&"shake", (SHAKE_DIR[_kind] as Vector2) * cos((_t - at) * 85.0) * float(SHAKE_PX[_kind]) * k
		/ Vector2(1920, 1080))
	mat.set_shader_parameter(&"gain", 1.0 + HIT_FLASH * k)


## Macierz piksel → miejsce na ekranie gry w chwili `f` (klatki).
func _page(f: float) -> Basis:
	return Basis(Vector3(_path_at(f, 0), _path_at(f, 1), _path_at(f, 2)),
		Vector3(_path_at(f, 3), _path_at(f, 4), _path_at(f, 5)), Vector3(_path_at(f, 6), _path_at(f, 7), _path_at(f, 8)))


func _path_at(f: float, col: int) -> float:
	var d: PackedFloat32Array = _paths[_kind]
	var rows := d.size() / PATH_W
	var y := clampf(f * PATH_SUB, 0.0, rows - 1.0)
	var i := mini(int(y), rows - 2)
	return lerpf(d[i * PATH_W + col], d[(i + 1) * PATH_W + col], y - i)


func _apply_gate(mat: ShaderMaterial) -> void:
	var close_s := _entry_f("hit_frame") / FPS
	var open_at := close_s + GATE_HOLD_S
	mat.set_shader_parameter(&"is_shut", _t >= close_s and _t < open_at)
	var f := _t * FPS
	var last := _entry_f("hit_frame") - 1.0
	if _t >= open_at:
		f = _entry_f("hit_frame") + (_t - open_at) * FPS
		last = _entry_f("frames", 1.0) - 1.0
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
	_kind = &""
	_on_covered = Callable()
	set_process(false)
	finished.emit(k)
	if _once:
		queue_free()


## Uniform shadera → id grafiki w manifeście.
func _tex_ids(kind: StringName) -> Dictionary:
	var id := "transition_%s" % kind
	if kind == GATE:
		return {&"sheet": StringName(id), &"shut": StringName(id + "_shut")}
	return {&"scene_tex": StringName(id), &"shade_tex": StringName(id + "_shade"), &"still_tex": StringName(id + "_still"),
		&"path": StringName(id + "_path")}


func _material(kind: StringName) -> ShaderMaterial:
	if _mats.has(kind):
		return _mats[kind]
	var mat := ShaderMaterial.new()
	mat.shader = GATE_SHADER if kind == GATE else PAGE_SHADER
	var ids := _tex_ids(kind)
	for u: StringName in ids:
		var id: StringName = ids[u]
		if not UiAssets.has_file(id):
			push_warning("SceneTransition3D: brak taśmy '%s' – zwykłe ściemnienie" % id)
			return null
		# poza pamięcią podręczną UiAssets, żeby release() naprawdę zwalniał dużą taśmę
		var tex := _load(_path(id))
		if u == &"path":
			_paths[kind] = _floats(tex)
		else:
			mat.set_shader_parameter(u, tex)
	var e := UiAssets.entry(ids.values()[0])
	var cols := float(e.get("columns", 1))
	mat.set_shader_parameter(&"frame_px", Vector2(UiAssets.frame_size(ids.values()[0])))
	if kind != GATE:
		mat.set_shader_parameter(&"brush_px", float(BRUSH_PX[kind]))
		mat.set_shader_parameter(&"still_count", UiAssets.frame_size(ids[&"still_tex"]).y / 1080.0)
	mat.set_shader_parameter(&"grid", Vector2(cols, ceilf(float(e.get("frames", 1)) / cols)))
	_mats[kind] = mat
	return mat


## Liczby float32 zapisane bajtami w RGBA8 (1 piksel = 1 liczba).
func _floats(tex: Texture2D) -> PackedFloat32Array:
	var img := tex.get_image()
	img.convert(Image.FORMAT_RGBA8)
	return img.get_data().to_float32_array()


func _load(path: String) -> Texture2D:
	_asked.erase(path)
	if ResourceLoader.load_threaded_get_status(path) != ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
		return ResourceLoader.load_threaded_get(path) as Texture2D
	return load(path) as Texture2D


func _path(id: StringName) -> String:
	return "res://" + String(UiAssets.entry(id).get("file", ""))


func _frame_px() -> Vector2i:
	return UiAssets.frame_size(StringName("transition_%s" % _kind))


## Liczba z wpisu głównej taśmy (`frames`, `hit_frame`, `cover_frame`).
func _entry_f(key: String, fallback := 0.0) -> float:
	return float(UiAssets.entry(StringName("transition_%s" % _kind)).get(key, fallback))
