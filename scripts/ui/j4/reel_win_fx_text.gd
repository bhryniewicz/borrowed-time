# ReelWinFxText – gładki napis „wygranych v2” (okrzyk, kwota, podpis): na ekranie przez shader reel_winfx_text
# (rozżarzenie, połysk, poświata, rozcięcie po skosie, rozpad w popiół progiem szumu), filtr liniowy.
# Źródła (kontrakt Animatora art/anim_v3/reels_bonus_src/wygrane_v2/README.md):
# * `set_texture` – gotowe słowo `reel_winfx_shout_*` (+ maska lica `_face`) – barwy z tekstury;
# * `set_row` – wiersz z części: glify z atlasu `reel_winfx_glyphs_s|l`, tekstury (`unit_*`, `icon_*`) i zapasowy
#   krój BTSilkscreenPL – składany raz w SubViewport (ponownie przy zmianie, np. nabijanie kwoty);
# * `set_font_lines` – zapas bez tekstur: krój BTSilkscreenPL (maska: lico kość, obrys void-deep → rampa tokenów).
# Sylwetki (smuga wjazdu) – ta sama tekstura przez reel_silhouette w barwie modulate. Węzeł = zaczep (środek).
class_name ReelWinFxText
extends Node2D

const SHADER := "res://shaders/reel_winfx_text.gdshader"
const SIL := preload("res://shaders/reel_silhouette.gdshader")
const PAD := 26
const LINE_GAP := -4.0
const ROW_GAP := 10.0
const GLYPHS_JSON := "res://assets/anim/reels_winfx/glyphs.json"

var main_scale := 1.0
var main_off := Vector2.ZERO
var alpha := 1.0
## sylwetki: [{"pos": Vector2 (względem zaczepu), "sc": float, "col": Color (z alfą)}]
var ghosts: Array = []

static var _glyph_maps: Dictionary = {}

var _key: Variant = null
var _vp: SubViewport
var _root: Control
var _main: Sprite2D
var _half: Sprite2D
var _ghost_node: Node2D
var _mat: ShaderMaterial
var _mat2: ShaderMaterial
var _size := Vector2.ONE
var _letters := Vector2.ZERO
var _split := Vector2.ZERO
var _split_on := false
var _pieces: Array = []  # wiersz: [{kind, ...}] – rysowane w _root


func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_vp = SubViewport.new()
	_vp.transparent_bg = true
	_vp.disable_3d = true
	_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_vp)
	_root = Control.new()
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.draw.connect(_draw_pieces)
	_vp.add_child(_root)
	_ghost_node = Node2D.new()
	_ghost_node.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var sm := ShaderMaterial.new()
	sm.shader = SIL
	_ghost_node.material = sm
	_ghost_node.draw.connect(_draw_ghosts)
	add_child(_ghost_node)
	_main = _sprite()
	_half = _sprite()
	_half.visible = false


func _sprite() -> Sprite2D:
	var s := Sprite2D.new()
	s.centered = true
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(s)
	return s


## Barwy (tokeny Pal): wypełnienie góra/środek/dół, poświata, obrys przy rozżarzeniu.
func colors(top: Color, mid: Color, bot: Color, glow: Color, hot_rim: Color) -> void:
	var c := {"c_top": top, "c_mid": mid, "c_bot": bot, "c_rim": Pal.VOID_DEEP, "c_hot": Pal.BONE,
		"c_hot_rim": hot_rim, "c_glow": glow, "c_edge": Pal.ALARM, "c_edge2": Pal.SCAB_DARK}
	_mat = ReelWinFxKit.material(SHADER, c)
	_mat2 = ReelWinFxKit.material(SHADER, c)
	_main.material = _mat
	_half.material = _mat2
	_key = null  # nowe materiały – następne set_texture / set_row / set_font_lines ustawia je od nowa


# --- źródła ---

## Gotowa tekstura słowa (+ maska lica, może być null).
func set_texture(tex: Texture2D, face: Texture2D) -> void:
	if _key == tex:
		return
	_key = tex
	_size = tex.get_size()
	_letters = _size
	_use(tex, 1.0, face)


## Zapas: linie krojem BTSilkscreenPL: [[tekst, rozmiar, przesunięcie x], ...].
func set_font_lines(lines: Array) -> void:
	if _key is Array and (_key as Array) == lines:
		return
	_key = lines.duplicate(true)
	_clear_root()
	var f := ReelWinFxKit.font()
	var sizes: Array[Vector2] = []
	var w := 0.0
	var h := 0.0
	for ln: Array in lines:
		var fs := int(ln[1])
		var sz := f.get_string_size(str(ln[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
		sz.y = f.get_height(fs)
		sizes.append(sz)
		w = maxf(w, sz.x + absf(float(ln[2]) if ln.size() > 2 else 0.0) * 2.0)
		h += sz.y + (LINE_GAP if h > 0.0 else 0.0)
	_letters = Vector2(w, h)
	_size = Vector2(ceilf(w) + PAD * 2, ceilf(h) + PAD * 2)
	var y := float(PAD)
	for i in lines.size():
		var ln: Array = lines[i]
		var fs := int(ln[1])
		var dx := float(ln[2]) if ln.size() > 2 else 0.0
		var lb := _label(str(ln[0]), fs)
		lb.position = Vector2(roundf((_size.x - sizes[i].x) * 0.5 + dx), roundf(y))
		_root.add_child(lb)
		y += sizes[i].y + LINE_GAP
	_render(0.0)


## Wiersz z części: {"glyph": "s"|"l", "text": "+18"} / {"tex": Texture2D} / {"font": rozmiar, "text": "…"}.
func set_row(pieces: Array) -> void:
	var key := str(pieces)
	if _key is String and _key == key:
		return
	_key = key
	_clear_root()
	_pieces = []
	var w := 0.0
	var asc := 0.0
	var desc := 0.0
	var f := ReelWinFxKit.font()
	for pc: Dictionary in pieces:
		var d := pc.duplicate()
		if pc.has("glyph"):
			var gm := glyph_map(str(pc["glyph"]))
			var a := 0.0
			for ch in str(pc["text"]):
				var g: Array = gm.get(ch, [])
				if g.size() >= 7:
					a += float(g[6])
					asc = maxf(asc, float(g[5]))
					desc = maxf(desc, float(g[3]) - float(g[5]))
			d["w"] = a
			d["map"] = gm
			d["atlas"] = UiAssets.texture(StringName("reel_winfx_glyphs_%s" % pc["glyph"]))
		elif pc.has("tex"):
			var ts: Vector2 = (pc["tex"] as Texture2D).get_size()
			d["w"] = ts.x
			asc = maxf(asc, ts.y * 0.62)
			desc = maxf(desc, ts.y * 0.38)
		else:
			var fs := int(pc["font"])
			d["w"] = f.get_string_size(str(pc["text"]), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			asc = maxf(asc, f.get_ascent(fs))
			desc = maxf(desc, f.get_descent(fs))
		w += float(d["w"]) + (ROW_GAP if not _pieces.is_empty() else 0.0)
		_pieces.append(d)
	_letters = Vector2(w, asc + desc)
	_size = Vector2(ceilf(w) + PAD * 2, ceilf(asc + desc) + PAD * 2)
	var pen := Vector2(PAD, PAD + asc)
	for d: Dictionary in _pieces:
		d["pen"] = pen
		if d.has("font"):
			var lb := _label(str(d["text"]), int(d["font"]))
			lb.position = (pen - Vector2(0, f.get_ascent(int(d["font"])))).round()
			_root.add_child(lb)
		pen.x += float(d["w"]) + ROW_GAP
	_render(1.0)


static func glyph_map(which: String) -> Dictionary:
	if _glyph_maps.has(which):
		return _glyph_maps[which]
	var gm: Dictionary = UiAssets.entry(StringName("reel_winfx_glyphs_%s" % which)).get("glyphs", {})
	if gm.is_empty() and FileAccess.file_exists(GLYPHS_JSON):
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(GLYPHS_JSON))
		if d is Dictionary:
			gm = (d as Dictionary).get(which, {})
	_glyph_maps[which] = gm
	return gm


## Atlas glifów `which` ma wszystkie znaki tekstu (inaczej – zapas krojem).
static func glyphs_ok(which: String, text: String) -> bool:
	if not UiAssets.has_file(StringName("reel_winfx_glyphs_%s" % which)):
		return false
	var gm := glyph_map(which)
	for ch in text:
		if not gm.has(ch):
			return false
	return true


func _label(text: String, fs: int) -> Label:
	var lb := Label.new()
	lb.text = text
	var ls := LabelSettings.new()
	ls.font = ReelWinFxKit.font()
	ls.font_size = fs
	ls.font_color = Pal.BONE
	ls.outline_size = maxi(4, fs / 8)
	ls.outline_color = Pal.VOID_DEEP
	lb.label_settings = ls
	return lb


func _clear_root() -> void:
	_pieces = []
	for ch in _root.get_children():
		_root.remove_child(ch)
		ch.queue_free()


func _render(keep: float) -> void:
	_vp.size = Vector2i(_size)
	_root.size = _size
	_root.queue_redraw()
	_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	_use(_vp.get_texture(), keep, null)


func _use(tex: Texture2D, keep: float, face: Texture2D) -> void:
	_main.texture = tex
	_half.texture = tex
	var px := Vector2(1.0 / _size.x, 1.0 / _size.y)
	var pad := Vector2(PAD, PAD) * px if tex is ViewportTexture else Vector2.ZERO
	for m: ShaderMaterial in [_mat, _mat2]:
		m.set_shader_parameter(&"px", px)
		m.set_shader_parameter(&"box", Vector4(pad.x, pad.y, 1.0 - pad.x, 1.0 - pad.y))
		m.set_shader_parameter(&"keep", keep)
		m.set_shader_parameter(&"use_face", 1.0 if face != null else 0.0)
		m.set_shader_parameter(&"face_tex", face)


func _draw_pieces() -> void:
	for d: Dictionary in _pieces:
		var pen: Vector2 = d["pen"]
		if d.has("glyph"):
			var atlas := d["atlas"] as Texture2D
			var gm: Dictionary = d["map"]
			for ch in str(d["text"]):
				var g: Array = gm.get(ch, [])
				if g.size() < 7:
					continue
				var src := Rect2(float(g[0]), float(g[1]), float(g[2]), float(g[3]))
				_root.draw_texture_rect_region(atlas, Rect2((pen - Vector2(float(g[4]), float(g[5]))).round(), src.size),
					src)
				pen.x += float(g[6])
		elif d.has("tex"):
			var tex := d["tex"] as Texture2D
			var ts := tex.get_size()
			_root.draw_texture(tex, (pen - Vector2(0, ts.y * 0.62)).round())


## Rozmiar liter (px, skala 1).
func letters() -> Vector2:
	return _letters


func look(hot: float, sweep: float, glow: float, burn := 0.0) -> void:
	for m: ShaderMaterial in [_mat, _mat2]:
		m.set_shader_parameter(&"hot", clampf(hot, 0.0, 1.0))
		m.set_shader_parameter(&"sweep", sweep)
		m.set_shader_parameter(&"glow", glow)
		m.set_shader_parameter(&"burn", burn)


## Zabarwienie lica kolorowych glifów (`set_row`): 0 – barwy z tekstury, 1 – pełna barwa `col`.
func tint(col: Color, k: float) -> void:
	for m: ShaderMaterial in [_mat, _mat2]:
		m.set_shader_parameter(&"c_tint", col)
		m.set_shader_parameter(&"tint", clampf(k, 0.0, 1.0))


func set_burn(seed_v: float, lr: float) -> void:
	for m: ShaderMaterial in [_mat, _mat2]:
		m.set_shader_parameter(&"burn_seed", seed_v)
		m.set_shader_parameter(&"burn_lr", lr)


## Rozcięcie po skosie: górna połowa przesunięta o `top`, dolna o `bot` (wyłączenie – split(false)).
func split(on: bool, top := Vector2.ZERO, bot := Vector2.ZERO) -> void:
	_split_on = on
	_half.visible = on
	_mat.set_shader_parameter(&"half_side", 1.0 if on else 0.0)
	_mat2.set_shader_parameter(&"half_side", -1.0)
	_split = top
	_half.position = main_off + bot


func _process(_delta: float) -> void:
	place_now()


## Położenie, skala i alfa na sprite’y od razu (węzeł dodany w tej klatce nie ma jeszcze swojego _process).
func place_now() -> void:
	_main.position = main_off + (_split if _split_on else Vector2.ZERO)
	_main.scale = Vector2.ONE * main_scale
	_half.scale = _main.scale
	_main.modulate.a = alpha
	_half.modulate.a = alpha
	_ghost_node.visible = not ghosts.is_empty()
	if not ghosts.is_empty():
		_ghost_node.queue_redraw()


func _draw_ghosts() -> void:
	var tex := _main.texture
	if tex == null:
		return
	for g: Dictionary in ghosts:
		var sc := float(g["sc"])
		_ghost_node.draw_texture_rect(tex, Rect2(g["pos"] - _size * sc * 0.5, _size * sc), false, g["col"])
