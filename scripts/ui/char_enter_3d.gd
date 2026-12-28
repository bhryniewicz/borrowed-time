# CharEnter3D – zmiana bohatera na ekranie wyboru (24.12.2026, węzeł w CharArtStage): trójwymiarowy przedmiot wchodzącej
# postaci zabiera starą ilustrację i odsłania nową. Pracownik – ekran starego monitora, klasa `butcher` – gaz na cały
# kadr, `penitent` (Czyściciel) – odczyt detektora 0 → 100 % na cały ekran, Hazardzista – malowana zamieć kart i dwie
# kości, Zegarmistrz – malowana tarcza z przysłoną.
# Klatki wyrenderowane poza grą w three.js (art/v3/three/char_enter/ – README tam); w grze to tekstury z manifestu
# `char_enter_3d_<id>` (+ `_mask`, `_path`, czasem `_id`) i shaders/char_enter_3d.gdshader. Ilustracje są żywe, nie
# wypalone w taśmie. Taśmy czytają się w wątku i tylko te z `want()` (sąsiedzi wybranej postaci) zostają w pamięci.
# `play()` w trakcie poprzedniego przejścia zaczyna od razu nowe, a przerwana klatka rozpływa się nad nim przez GHOST_S.
# Taśma, której nie ma na czas (WAIT_S), → sygnał `missed` (scena robi zwykłe przenikanie), bez czekania na dysk.
class_name CharEnter3D
extends ColorRect

signal started  # taśma gotowa, pierwsza klatka na ekranie
signal hit(char_id: String)  # uderzenie (miejsce na dźwięk)
signal finished(char_id: String)
signal missed(char_id: String)

const SHADER := preload("res://shaders/char_enter_3d.gdshader")
const PREFIX := "char_enter_3d_"
## Zestaw taśm: "a" – ostre, "b" – malowane jak stempel wejścia, słabiej (do wyboru autora, 24.12.2026).
## `_path` i `_id` są wspólne. JEDYNY przełącznik wersji; bez taśmy B gra bierze A.
const DEFAULT_STYLE := "b"
const PARTS := {&"sheet": "", &"mask": "_mask", &"path": "_path", &"ids": "_id"}
## Klatki na sekundę taśm; 49 klatek = 0,82 s (CharEnterFx.DURATION).
const FPS := 60.0
const WAIT_S := 0.12
const GHOST_S := 0.1
## Najdłuższy krok (s) – po przycięciu na wczytywaniu ruch nie przeskakuje.
const MAX_STEP := 1.0 / 30.0
## Wstrząs po uderzeniu: siła (px ekranu 1920), kierunek, wygaszanie (s).
const SHAKE_PX := {"condemned": 3.0, "butcher": 4.0, "penitent": 4.0, "gambler": 5.0, "clockmaker": 6.0}
const SHAKE_DIR := {"condemned": Vector2(1.0, 0.1), "butcher": Vector2(1.0, -0.15), "penitent": Vector2(0.15, 1.0),
	"gambler": Vector2(0.4, 1.0), "clockmaker": Vector2(0.3, 1.0)}
const SHAKE_S := 0.26
## Nowa ilustracja dojeżdża od tylu ponad 1 do 1:1.
const PUSH := 0.035
## Taśma z `over_ui` w manifeście leży nad kartą, sztandarem i kamieniami; odsłania je razem z nową ilustracją.
const OVER_UI_Z := 21  # ScreenBanner: 20, okno poziomów: 21 (dalej w drzewie, więc wyżej)

static var style := DEFAULT_STYLE

var _id := ""
var _t := 0.0
var _wait := -1.0  # >= 0 – czekamy na taśmę
var _hit_sent := false
var _old: Texture2D
var _new: Texture2D
var _frames := 1.0
var _hit_at := 0.0
var _mat: ShaderMaterial
var _ghost: ColorRect
var _ghost_a := 0.0
var _tapes: Dictionary = {}  # id → {uniform: Texture2D}
var _wanted: PackedStringArray = []
var _pending: Dictionary = {}  # ścieżka → postać (czyta się w wątku)


func _init() -> void:
	name = "Enter3D"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_ghost = ColorRect.new()
	_ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ghost.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ghost.visible = false
	add_child(_ghost)


func _ready() -> void:
	set_process(active() or not _pending.is_empty())  # Godot sam włącza _process przy wejściu do drzewa


## Id części taśmy w manifeście dla wybranej wersji.
static func part_id(char_id: String, part: StringName) -> StringName:
	var soft := StringName(PREFIX + char_id + "_b" + String(PARTS[part]))
	if style == "b" and part in [&"sheet", &"mask"] and UiAssets.has_file(soft):
		return soft
	return StringName(PREFIX + char_id + String(PARTS[part]))


func active() -> bool:
	return _id != ""


## Na ekranie jest już głównie nowa ilustracja (po uderzeniu).
func past_hit() -> bool:
	return active() and _wait < 0.0 and _t >= _hit_at


## Postęp przejścia 0…1.
func progress() -> float:
	return clampf(_t / duration(), 0.0, 1.0) if active() else 1.0


func duration() -> float:
	return _frames / FPS


## Gra wejście postaci `char_id`; `old_fig` / `fig` – elipsy postaci na ilustracjach (CharEnterFx.figure).
func play(char_id: String, old: Texture2D, new: Texture2D, old_fig: Vector4, fig: Vector4) -> void:
	_leave_ghost()
	_id = char_id
	_t = 0.0
	_wait = 0.0
	_hit_sent = false
	_old = old
	_new = new
	var e := UiAssets.entry(StringName(PREFIX + char_id))
	_frames = maxf(1.0, float(e.get("frames", 1)))
	_hit_at = float(e.get("hit_frame", 0)) / FPS
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	_mat.set_shader_parameter(&"old_fig", old_fig)
	_mat.set_shader_parameter(&"fig", fig)
	_request(char_id)
	_poll()
	_start_if_ready()
	set_process(true)


## Przerywa bez śladu (natychmiastowa zmiana, przenikanie).
func stop() -> void:
	_id = ""
	_mat = null
	material = null
	visible = _ghost.visible


## Taśmy tych postaci mają być w pamięci; pozostałe (poza graną) są zwalniane.
func want(ids: PackedStringArray) -> void:
	_wanted = ids
	for k: String in _tapes.keys():
		if not _needed(k):
			_tapes.erase(k)
	for id in ids:
		_request(id)
	set_process(true)


## Kadr sceny („oddech” ilustracji) – taki sam jak pod spodem.
func view(zoom: float, breath: float) -> void:
	if _mat != null:
		_mat.set_shader_parameter(&"zoom", zoom)
		_mat.set_shader_parameter(&"breath", breath)


func _process(delta: float) -> void:
	_poll()
	_fade_ghost(delta)
	if not active():
		set_process(_ghost.visible or not _pending.is_empty())
		return
	if _wait >= 0.0:
		_wait += delta
		_start_if_ready()
		if _wait > WAIT_S:
			var id := _id
			stop()
			missed.emit(id)
		return
	_t += minf(delta, MAX_STEP)
	if not _hit_sent and _t >= _hit_at:
		_hit_sent = true
		hit.emit(_id)
	if _t >= duration():
		var id := _id
		stop()
		if not _needed(id):
			_tapes.erase(id)
		finished.emit(id)
		return
	_apply()


func _start_if_ready() -> void:
	if not _tapes.has(_id):
		return
	var tape: Dictionary = _tapes[_id]
	for u: StringName in tape:
		_mat.set_shader_parameter(u, tape[u])
	_mat.set_shader_parameter(&"has_ids", tape.has(&"ids"))
	var over := bool(UiAssets.entry(StringName(PREFIX + _id)).get("over_ui", false))
	_mat.set_shader_parameter(&"over_ui", over)
	z_index = OVER_UI_Z if over else 0
	_mat.set_shader_parameter(&"old_tex", _old)
	_mat.set_shader_parameter(&"new_tex", _new)
	var key := StringName(PREFIX + _id)
	var cols := float(UiAssets.entry(key).get("columns", 1))
	_mat.set_shader_parameter(&"grid", Vector2(cols, ceilf(_frames / cols)))
	_mat.set_shader_parameter(&"frame_px", Vector2(UiAssets.frame_size(key)))
	_wait = -1.0
	material = _mat
	color = Color.WHITE
	visible = true
	_apply()
	started.emit()


func _apply() -> void:
	# +0,001: czas z sumy kroków 1/60 nie może cofnąć o klatkę przez zaokrąglenie
	_mat.set_shader_parameter(&"frame", minf(floorf(_t * FPS + 0.001), _frames - 1.0))
	var k := clampf(1.0 - (_t - _hit_at) / SHAKE_S, 0.0, 1.0) if _t >= _hit_at else 0.0
	_mat.set_shader_parameter(&"shake", (SHAKE_DIR.get(_id, Vector2.DOWN) as Vector2) * cos((_t - _hit_at) * 80.0)
		* float(SHAKE_PX.get(_id, 0.0)) * k * k / Vector2(1920, 1080))
	var u := clampf((_t - _hit_at) / (duration() - _hit_at), 0.0, 1.0)
	_mat.set_shader_parameter(&"push", 1.0 + PUSH * pow(1.0 - u, 3.0))


## Ostatnia klatka przerwanego przejścia rozpływa się nad nowym – bez skoku przy szybkim klikaniu.
func _leave_ghost() -> void:
	if not active() or _wait >= 0.0:
		return
	_ghost.material = _mat
	_ghost.visible = true
	_ghost_a = 1.0
	# póki nowa taśma się czyta, ten węzeł nie rysuje nic własnego
	material = null
	color = Color(0, 0, 0, 0)


func _fade_ghost(delta: float) -> void:
	if not _ghost.visible:
		return
	_ghost_a -= minf(delta, MAX_STEP) / GHOST_S
	(_ghost.material as ShaderMaterial).set_shader_parameter(&"alpha", clampf(_ghost_a, 0.0, 1.0))
	if _ghost_a <= 0.0:
		_ghost.visible = false
		_ghost.material = null
		visible = active()


# --- pamięć taśm ---

func _needed(char_id: String) -> bool:
	return char_id == _id or _wanted.has(char_id)


func _request(char_id: String) -> void:
	if _tapes.has(char_id) or not UiAssets.has_file(StringName(PREFIX + char_id)):
		return
	for u: StringName in PARTS:
		var id := part_id(char_id, u)
		if UiAssets.has_file(id) and not _pending.has(_path(id)):
			_pending[_path(id)] = char_id
			ResourceLoader.load_threaded_request(_path(id))


## Odbiera wczytane części; taśma trafia do `_tapes`, gdy jest cała. Niepotrzebna już – od razu do zwolnienia.
func _poll() -> void:
	var chars: Dictionary = {}
	for path: String in _pending:
		var id := str(_pending[path])
		var done := ResourceLoader.load_threaded_get_status(path) != ResourceLoader.THREAD_LOAD_IN_PROGRESS
		chars[id] = done and bool(chars.get(id, true))
	for id: String in chars:
		if chars[id]:
			_collect(id)


func _collect(char_id: String) -> void:
	var tape: Dictionary = {}
	for u: StringName in PARTS:
		var id := part_id(char_id, u)
		if not UiAssets.has_file(id):
			continue
		var tex := ResourceLoader.load_threaded_get(_path(id)) as Texture2D  # poza pamięcią UiAssets – ma się zwalniać
		_pending.erase(_path(id))
		if tex != null:
			tape[u] = _floats(tex) if u == &"path" else tex
	if _needed(char_id) and tape.has_all([&"sheet", &"mask", &"path"]):
		_tapes[char_id] = tape


## Liczby float32 zapisane bajtami w RGBA8 (4 piksele pliku) → jeden piksel RGBAF.
func _floats(tex: Texture2D) -> ImageTexture:
	var img := tex.get_image()
	img.convert(Image.FORMAT_RGBA8)
	return ImageTexture.create_from_image(Image.create_from_data(img.get_width() / 4, img.get_height(), false,
		Image.FORMAT_RGBAF, img.get_data()))


func _path(id: StringName) -> String:
	return "res://" + String(UiAssets.entry(id).get("file", ""))
