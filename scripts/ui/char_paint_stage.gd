# CharPaintStage – plansza odblokowania postaci: niewidzialna ręka maluje ilustrację (`char_screen_<id>`) pędzlem
# (shaders/char_paint_reveal.gdshader). Mapa czasu pociągnięć i ścieżki pędzla: `char_paint_map_<v>` (data/assets.json,
# pole `track` – JSON z art/v3/gen_char_paint_maps.py). Warianty (do wyboru przez autora): a – szeroki pędzel ~3 s,
# b – podmalówka (monochrom) + drugie przejście ~3,9 s, b2 – jak b, ale oba przejścia od
# razu w kolorze, bez laserunku ~3,8 s, c – suchy, szybki ~2,2 s,
# f1–f3 (21.12.2026, do wyboru) – 5 bardzo grubych maźnięć z włosiem i rozbryzgiem, 2,0 s (f1 ukosy, f2 zamachy ręki,
# f3 grube + 3 szybkie poprawki),
# g1–g3 (decyzja autora 21.12.2026: „całość jest i potem kolor”) – 5 zamachów f2 kładzie cały obraz bez koloru,
# drugie przejście kładzie kolor: g1 (domyślny) te same zamachy szybciej (2,4 s), g2 trzy bardzo szerokie
# maźnięcia (2,1 s), g3 fiolet szeroko, a czerwienie i zielenie krótkimi dotknięciami po kolei (2,3 s; miejsca z
# ilustracji – `_find_dabs`). `skip()` – od razu gotowy obraz.
# „Ogranicz ruch” – zwykłe przenikanie z gruntu (FADE_S). Tylko wygląd.
class_name CharPaintStage
extends TextureRect

signal ui_cue  # pora na sztandar, napis i przycisk (pod koniec malowania)
signal finished

const SHADER := preload("res://shaders/char_paint_reveal.gdshader")
const VARIANTS: PackedStringArray = ["a", "b", "b2", "c", "d1", "d2", "d3", "d4", "e2a", "e2b", "e4a", "e4b",
	"f1", "f2", "f3", "g1", "g2", "g3"]
## Propozycje bez wpisu w data/assets.json (ładowane z PAINT_DIR); po wpisie do manifestu przenieść do VARIANTS.
const DRAFT_VARIANTS: PackedStringArray = []
const PAINT_DIR := "res://assets/sprites/characters/paint/"
const FADE_S := 0.35
const DAB_MAX := 12  # jak DABS w shaderze
const DAB_GRID := Vector2i(96, 54)  # siatka szukania akcentów (komórka 20 px)
const UNDER_SIZE := Vector2i(96, 54)  # podmalówka: ilustracja zmniejszona (rozmycie przy filtrze liniowym)

static var variant := "g1"
static var show_tip := true

var _mat: ShaderMaterial
var _track: Dictionary = {}
var _strokes: Array = []
var _t := 0.0
var _dur := 0.0
var _ui_at := 0.0
var _cued := false
var _running := false
var _under_size := UNDER_SIZE


func _init() -> void:
	name = "Art"
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_SCALE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	_mat.set_shader_parameter(&"ground", Pal.VOID_DEEP)
	_mat.set_shader_parameter(&"under_dark", Pal.IRON_SHADOW)
	_mat.set_shader_parameter(&"under_mid", Pal.VOID_2)
	_mat.set_shader_parameter(&"under_light", Pal.PANEL)
	_mat.set_shader_parameter(&"tip_col", Pal.INK)
	material = _mat
	set_process(false)


## Zaczyna malować ilustrację postaci `char_id` od pustego gruntu.
func paint(char_id: String) -> void:
	texture = UiAssets.texture(CharArtStage.art_id(char_id), Vector2i(1920, 1080))
	_t = 0.0
	_cued = false
	_running = true
	if Settings.reduce_motion or not _load_variant(variant):
		_dur = FADE_S
		_ui_at = 0.0
		_mat.set_shader_parameter(&"fade_only", true)
		_mat.set_shader_parameter(&"fade", 0.0)
	else:
		_mat.set_shader_parameter(&"fade_only", false)
		_set_under()
	set_process(true)
	_apply()


func busy() -> bool:
	return _running


## Pominięcie: obraz od razu gotowy (sztandar i przycisk też).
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
		_mat.set_shader_parameter(&"tip_a", 0.0)
		finished.emit()


func _load_variant(v: String) -> bool:
	var id := StringName("char_paint_map_" + v)
	var in_manifest := UiAssets.has(id)
	var path := "res://" + str(UiAssets.entry(id).get("track", "")) if in_manifest \
		else PAINT_DIR + "char_paint_track_%s.json" % v  # warianty robocze przed wyborem autora – bez wpisu
	if not FileAccess.file_exists(path):
		return false
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not data is Dictionary:
		return false
	_track = data
	_strokes = _track.get("strokes", [])
	_dur = float(_track.get("duration", 3.0))
	_ui_at = float(_track.get("ui_at", _dur * 0.85))
	var map: Texture2D = UiAssets.texture(id, Vector2i(1920, 1080)) if in_manifest \
		else load(PAINT_DIR + "%s.png" % id) as Texture2D
	if map == null:
		return false
	_mat.set_shader_parameter(&"paint_map", map)
	_mat.set_shader_parameter(&"map_size", Vector2(map.get_size()))
	_mat.set_shader_parameter(&"duration", _dur)
	_mat.set_shader_parameter(&"soft", float(_track.get("soft", 0.03)))
	_mat.set_shader_parameter(&"wet_len", float(_track.get("wet", 0.38)))
	_mat.set_shader_parameter(&"wet_gain", float(_track.get("wet_gain", 0.55)))
	_mat.set_shader_parameter(&"tip_on", show_tip and bool(_track.get("tip", true)))
	_mat.set_shader_parameter(&"tip_strength", float(_track.get("tip_strength", 1.0)))
	var gl: Variant = _track.get("glaze", null)
	_mat.set_shader_parameter(&"glaze_on", gl is Array)
	if gl is Array:
		_mat.set_shader_parameter(&"glaze", Vector2(float(gl[0]), float(gl[1])))
	_mat.set_shader_parameter(&"under_color", str(_track.get("under", "mono")) == "color")
	var upx := int(_track.get("under_px", UNDER_SIZE.x))
	_under_size = Vector2i(upx, maxi(1, roundi(upx * 0.5625)))
	_mat.set_shader_parameter(&"two_pass", bool(_track.get("two_pass", false)))
	_mat.set_shader_parameter(&"dab_n", 0)
	var under := false
	for s: Dictionary in _strokes:
		under = under or int(s.get("pass", 2)) == 1
	_mat.set_shader_parameter(&"has_under", under)
	return true


## Podmalówka: ilustracja zmniejszona do UNDER_SIZE (przy filtrze liniowym – rozmyta plama tonów).
func _set_under() -> void:
	var img := texture.get_image() if texture != null else null
	if img == null or img.is_empty():
		return
	if img.is_compressed():
		img.decompress()
	if _track.has("dabs"):
		_set_dabs(img)
	img.resize(_under_size.x, _under_size.y, Image.INTERPOLATE_LANCZOS)
	_mat.set_shader_parameter(&"under_tex", ImageTexture.create_from_image(img))


## g3: krótkie dotknięcia pędzla w miejscach akcentów ilustracji, od lewej do prawej, w oknie czasu `dabs`.
func _set_dabs(full: Image) -> void:
	var win: Array = _track["dabs"]
	var found := _find_dabs(full)
	var n := found.size()
	if n == 0:
		return
	var from := float(win[0])
	var to := float(win[1])
	var dur := clampf((to - from) / float(n) * 1.5, 0.09, 0.16)
	var step := (to - from - dur) / maxf(1.0, float(n - 1))
	var pos := PackedVector4Array()
	var dirs := PackedVector4Array()
	var cols := PackedVector4Array()
	for i in DAB_MAX:
		if i >= n:
			pos.append(Vector4.ZERO)
			dirs.append(Vector4(1, 0, 1, 1))
			cols.append(Vector4.ZERO)
			continue
		var c: Vector2 = found[i]["pos"]
		var r: float = found[i]["r"]
		var col: Color = found[i]["col"]
		var t0 := from + step * float(i)
		var dir := Vector2.from_angle(deg_to_rad(62.0 if i % 2 == 0 else -48.0))
		pos.append(Vector4(c.x, c.y, r, t0))
		dirs.append(Vector4(dir.x, dir.y, r * 1.35, dur))
		cols.append(Vector4(col.r, col.g, col.b, 1.0))
		var a := c - dir * r * 1.35
		var b := c + dir * r * 1.35
		_strokes.append({"t0": t0, "dur": dur, "a": 1.2, "pts": [[a.x, a.y, r * 1.6], [b.x, b.y, r * 1.6]]})
	_mat.set_shader_parameter(&"dabs", pos)
	_mat.set_shader_parameter(&"dab_dirs", dirs)
	_mat.set_shader_parameter(&"dab_cols", cols)
	_mat.set_shader_parameter(&"dab_end", to - 0.05)
	_mat.set_shader_parameter(&"dab_n", n)


## Skupiska czerwieni i zieleni: zachłannie od najmocniejszych, każde = środek, promień (px ilustracji) i kolor.
static func _find_dabs(full: Image) -> Array[Dictionary]:
	var img := full.duplicate() as Image
	var cell := Vector2(img.get_size()) / Vector2(DAB_GRID)
	img.resize(DAB_GRID.x, DAB_GRID.y, Image.INTERPOLATE_BILINEAR)
	var left: Array[Dictionary] = []
	for y in DAB_GRID.y:
		for x in DAB_GRID.x:
			var c := img.get_pixel(x, y)
			var s := maxf(c.r - maxf(c.g, c.b), c.g - maxf(c.r, c.b))
			if s > 0.03:
				left.append({"p": Vector2(x + 0.5, y + 0.5), "s": s, "c": c})
	left.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["s"]) > float(b["s"]))
	var out: Array[Dictionary] = []
	while not left.is_empty() and out.size() < DAB_MAX:
		var head: Vector2 = left[0]["p"]
		var sum := 0.0
		var mid := Vector2.ZERO
		for e in left:
			if head.distance_to(e["p"]) < 7.0:
				mid += (e["p"] as Vector2) * float(e["s"])
				sum += float(e["s"])
		mid /= sum
		var r := 0.0
		for e in left:
			if head.distance_to(e["p"]) < 7.0:
				r = maxf(r, mid.distance_to(e["p"]))
		r = clampf(r + 2.0, 5.0, 8.5)
		var col: Color = left[0]["c"]
		left = left.filter(func(e: Dictionary) -> bool: return mid.distance_to(e["p"]) > r and e["p"] != head)
		if sum > 0.12:
			out.append({"pos": mid * cell, "r": r * cell.x, "col": col})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return (a["pos"] as Vector2).x < (b["pos"] as Vector2).x)
	return out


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
