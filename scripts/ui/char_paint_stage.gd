# CharPaintStage – wspólny efekt malowania w całej grze: niewidzialna ręka maluje ilustrację pędzlem
# (shaders/char_paint_reveal.gdshader). Wariant h3 (wybór autora 21.12.2026): pionowe pasy wężykiem, na zmianę w dół
# i w górę – najpierw cały obraz w szarościach, potem tak samo kolor (2,05 s). Mapa czasu pociągnięć i ścieżki pędzla:
# wpis MAP_ID w data/assets.json (pole `track` – JSON z art/v3/gen_char_paint_maps.py).
# `paint()` – ilustracja postaci (`char_screen_<id>`), `paint_art()` – dowolna ilustracja 16:9 z manifestu (np. mini
# art Kręgu): mapa skaluje się do węzła (UV), więc proporcje pędzla i czas są te same przy każdym rozmiarze.
# `paint_over()` – to samo, ale na przygaszonej poprzedniej ilustracji zamiast gruntu (przełączanie obrazów).
# `speed` – tempo malowania. `skip()` – od razu gotowy obraz. „Ogranicz ruch” – zwykłe przenikanie z gruntu (FADE_S).
# Tylko wygląd.
class_name CharPaintStage
extends TextureRect

signal ui_cue  # pora na sztandar, napis i przycisk (pod koniec malowania)
signal finished

const SHADER := preload("res://shaders/char_paint_reveal.gdshader")
const MAP_ID := &"char_paint_map_h3"
const FADE_S := 0.35
const OVER_GAIN := 0.45  # jasność poprzedniej ilustracji pod świeżą farbą

var speed := 1.0

var _mat: ShaderMaterial
var _strokes: Array = []
var _t := 0.0
var _dur := 0.0
var _color_at := 0.0  # początek pierwszego pociągnięcia koloru
var _ui_at := 0.0
var _cued := false
var _running := false


func _init() -> void:
	name = "Art"
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_SCALE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	_mat.set_shader_parameter(&"ground", Pal.VOID_DEEP)
	_mat.set_shader_parameter(&"tip_col", Pal.INK)
	material = _mat


## Silnik sam włącza `_process` przy wejściu do drzewa – działa tylko w czasie malowania.
func _ready() -> void:
	set_process(_running)


## Zaczyna malować ilustrację postaci `char_id` od pustego gruntu.
func paint(char_id: String) -> void:
	paint_art(CharArtStage.art_id(char_id), Vector2i(1920, 1080))


## Zaczyna malować dowolną ilustrację 16:9 `art_id` (data/assets.json) o rozmiarze `art_size` px.
func paint_art(art_id: StringName, art_size: Vector2i) -> void:
	_mat.set_shader_parameter(&"over_gain", 0.0)
	_begin(art_id, art_size)


## Maluje następną ilustrację na poprzedniej (bez poprzedniej – jak `paint_art`).
func paint_over(art_id: StringName, art_size: Vector2i) -> void:
	var old := texture
	_mat.set_shader_parameter(&"over_tex", old)
	_mat.set_shader_parameter(&"over_gain", OVER_GAIN if old != null else 0.0)
	_begin(art_id, art_size)


func _begin(art_id: StringName, art_size: Vector2i) -> void:
	texture = UiAssets.texture(art_id, art_size)
	_t = 0.0
	_cued = false
	_running = true
	var fade_only := Settings.reduce_motion or not _load_map()
	if fade_only:
		_dur = FADE_S
		_color_at = 0.0
		_ui_at = 0.0
		_strokes = []
	_mat.set_shader_parameter(&"fade_only", fade_only)
	set_process(true)
	_apply()


func busy() -> bool:
	return _running


## Postęp całości 0…1.
func progress() -> float:
	return clampf(_t / maxf(0.001, _dur), 0.0, 1.0)


## Postęp koloru 0…1: 0 do pierwszego pociągnięcia koloru (przy „Ogranicz ruch” = `progress()`).
func color_progress() -> float:
	return clampf((_t - _color_at) / maxf(0.001, _dur - _color_at), 0.0, 1.0)


## Pominięcie: obraz od razu gotowy (sztandar i przycisk też).
func skip() -> void:
	if _running:
		_t = _dur
		_apply()


func _process(delta: float) -> void:
	_t += delta * speed
	_apply()


func _apply() -> void:
	_mat.set_shader_parameter(&"t_sec", _t)
	_mat.set_shader_parameter(&"fade", clampf(_t / FADE_S, 0.0, 1.0))
	_update_tip()
	if not _cued and _t >= _ui_at:
		_cued = true
		ui_cue.emit()
	if _running and _t >= _dur:
		_running = false
		set_process(false)
		_mat.set_shader_parameter(&"tip_a", 0.0)
		finished.emit()


## Mapa, ścieżki pędzla i rozmyta ilustracja do szkicu w szarościach; false = brak danych (zwykłe przenikanie).
func _load_map() -> bool:
	var path := "res://" + str(UiAssets.entry(MAP_ID).get("track", ""))
	if not UiAssets.has_file(MAP_ID) or not FileAccess.file_exists(path):
		return false
	var track: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not track is Dictionary:
		return false
	_strokes = track["strokes"]
	_dur = float(track["duration"])
	_ui_at = float(track["ui_at"])
	_color_at = _dur
	for s: Dictionary in _strokes:
		if int(s["pass"]) == 3:
			_color_at = minf(_color_at, float(s["t0"]))
	var map := UiAssets.texture(MAP_ID, Vector2i(1920, 1080))
	_mat.set_shader_parameter(&"paint_map", map)
	_mat.set_shader_parameter(&"map_size", Vector2(map.get_size()))
	_mat.set_shader_parameter(&"duration", _dur)
	_mat.set_shader_parameter(&"soft", float(track["soft"]))
	_mat.set_shader_parameter(&"wet_len", float(track["wet"]))
	_mat.set_shader_parameter(&"wet_gain", float(track["wet_gain"]))
	_mat.set_shader_parameter(&"tip_strength", float(track["tip_strength"]))
	_set_under(int(track["under_px"]))
	return true


## Ilustracja zmniejszona do `width` px (przy filtrze liniowym – rozmyta plama tonów).
func _set_under(width: int) -> void:
	var img := texture.get_image() if texture != null else null
	if img == null or img.is_empty():
		return
	if img.is_compressed():
		img.decompress()
	img.resize(width, roundi(width * 0.5625), Image.INTERPOLATE_LANCZOS)
	_mat.set_shader_parameter(&"under_tex", ImageTexture.create_from_image(img))


## Końcówka pędzla na czole bieżącego pociągnięcia (ostatnio zaczętego).
func _update_tip() -> void:
	var cur: Dictionary = {}
	for s: Dictionary in _strokes:
		var t0 := float(s["t0"])
		if t0 <= _t and _t <= t0 + float(s["dur"]):
			cur = s
	if cur.is_empty() or not _running:
		_mat.set_shader_parameter(&"tip_a", 0.0)
		return
	var x := clampf((_t - float(cur["t0"])) / maxf(0.001, float(cur["dur"])), 0.0, 1.0)
	var a := float(cur.get("a", 1.8))
	var xa := pow(x, a)
	var sn := xa / maxf(1e-6, xa + pow(1.0 - x, a))
	var pts: Array = cur["pts"]
	var f := sn * float(pts.size() - 1)
	var i := clampi(int(f), 0, pts.size() - 2)
	var p0: Array = pts[i]
	var p1: Array = pts[i + 1]
	var k := f - float(i)
	var c := Vector2(p0[0], p0[1]).lerp(Vector2(p1[0], p1[1]), k)
	var dir := (Vector2(p1[0], p1[1]) - Vector2(p0[0], p0[1])).normalized()
	var w := lerpf(float(p0[2]), float(p1[2]), k)
	# ścieżki w px ilustracji, jak mapa (UV · map_size) – skala węzła nie zmienia współrzędnych
	_mat.set_shader_parameter(&"tip_pos", c + dir * w * 0.5 * 0.35)
	_mat.set_shader_parameter(&"tip_dir", dir)
	_mat.set_shader_parameter(&"tip_w", w)
	_mat.set_shader_parameter(&"tip_a", smoothstep(0.0, 0.12, x) * (1.0 - smoothstep(0.8, 1.0, x)))
