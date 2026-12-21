# CirclePaintStage – mini art Kręgu (`circle_art_<n>`) malowany pędzlem jak postacie (odpowiednik CharPaintStage,
# osobna mapa `circle_paint_map` 1120×630 = rozmiar obrazu na ekranie; `track` – ścieżki pędzla, JSON z
# art/v3/gen_circle_arts.py). ~2 s, szerokie maźnięcia. `skip()` – od razu gotowy obraz. „Ogranicz ruch” –
# przenikanie z gruntu (FADE_S). Tylko wygląd.
class_name CirclePaintStage
extends TextureRect

signal ui_cue  # pora na sztandar, opis i przycisk
signal finished

const SHADER := preload("res://shaders/circle_paint_reveal.gdshader")
const MAP_ID := &"circle_paint_map"
const VIEW := Vector2(1120, 630)
const FADE_S := 0.35

var _mat: ShaderMaterial
var _strokes: Array = []
var _t := 0.0
var _dur := FADE_S
var _ui_at := 0.0
var _cued := false
var _running := false


static func art_id(circle: int) -> StringName:
	return StringName("circle_art_%d" % circle)


func _init() -> void:
	name = "Art"
	size = VIEW
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_SCALE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	_mat.set_shader_parameter(&"ground", Pal.VOID_DEEP)
	_mat.set_shader_parameter(&"tip_col", Pal.INK)
	material = _mat
	set_process(false)


## Zaczyna malować mini art Kręgu `circle` (1…9) od pustego płótna.
func paint(circle: int) -> void:
	texture = UiAssets.texture(art_id(circle), Vector2i(960, 540))
	_t = 0.0
	_cued = false
	_running = true
	var brush := not Settings.reduce_motion and _load_map()
	_mat.set_shader_parameter(&"fade_only", not brush)
	if not brush:
		_dur = FADE_S
		_ui_at = 0.0
	set_process(true)
	_apply()


func busy() -> bool:
	return _running


## Postęp 0…1 (poświata tła rośnie razem z obrazem).
func progress() -> float:
	return clampf(_t / maxf(0.001, _dur), 0.0, 1.0)


func skip() -> void:
	if _running:
		_t = _dur
		_apply()


func _process(delta: float) -> void:
	_t += delta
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
		finished.emit()


func _load_map() -> bool:
	if not UiAssets.has(MAP_ID):
		return false
	var path := "res://" + str(UiAssets.entry(MAP_ID).get("track", ""))
	if not FileAccess.file_exists(path):
		return false
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not data is Dictionary:
		return false
	var track: Dictionary = data
	_strokes = track.get("strokes", [])
	_dur = float(track.get("duration", 2.0))
	_ui_at = float(track.get("ui_at", _dur * 0.85))
	var map := UiAssets.texture(MAP_ID, Vector2i(VIEW))
	_mat.set_shader_parameter(&"paint_map", map)
	_mat.set_shader_parameter(&"map_size", Vector2(map.get_size()))
	_mat.set_shader_parameter(&"duration", _dur)
	_mat.set_shader_parameter(&"soft", float(track.get("soft", 0.04)))
	_mat.set_shader_parameter(&"wet_len", float(track.get("wet", 0.34)))
	_mat.set_shader_parameter(&"wet_gain", float(track.get("wet_gain", 0.5)))
	_mat.set_shader_parameter(&"tip_strength", float(track.get("tip_strength", 0.45)))
	return true


## Końcówka pędzla na czole ostatnio zaczętego pociągnięcia.
func _update_tip() -> void:
	var cur: Dictionary = {}
	for s: Dictionary in _strokes:
		if float(s["t0"]) <= _t and _t <= float(s["t0"]) + float(s["dur"]):
			cur = s
	if cur.is_empty() or _t >= _dur:
		_mat.set_shader_parameter(&"tip_a", 0.0)
		return
	var x := clampf((_t - float(cur["t0"])) / maxf(0.001, float(cur["dur"])), 0.0, 1.0)
	var e := float(cur.get("a", 1.8))
	var xa := pow(x, e)
	var pts: Array = cur["pts"]
	var f := xa / maxf(1e-6, xa + pow(1.0 - x, e)) * float(pts.size() - 1)
	var i := clampi(int(f), 0, pts.size() - 2)
	var p0: Array = pts[i]
	var p1: Array = pts[i + 1]
	var a := Vector2(p0[0], p0[1])
	var b := Vector2(p1[0], p1[1])
	var w := lerpf(float(p0[2]), float(p1[2]), f - float(i))
	var dir := (b - a).normalized()
	_mat.set_shader_parameter(&"tip_pos", a.lerp(b, f - float(i)) + dir * w * 0.175)
	_mat.set_shader_parameter(&"tip_dir", dir)
	_mat.set_shader_parameter(&"tip_w", w)
	_mat.set_shader_parameter(&"tip_a", smoothstep(0.0, 0.12, x) * (1.0 - smoothstep(0.8, 1.0, x)))
