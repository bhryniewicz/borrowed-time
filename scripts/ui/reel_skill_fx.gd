# ReelSkillFx – „UMIEJĘTNOŚĆ Z AUTOMATU” (PROPOZYCJA, 23.12.2026): trzy takie same symbole w linii nie płacą, tylko
# odpalają coś NA MAPIE. Rama wspólna dla umiejętności, pierwsza – „Burza” (część na mapie: ReelSkillStorm):
#   ładunek   – trzy pola żarzą się po kolei, wyładowanie skacze między nimi, scena ciemnieje i ziębnie;
#   cisza     – światło zapada się w środkowe pole;
#   błysk     – JEDEN pełnoekranowy rozbłysk, wyładowanie wychodzi z pola bębna i biegnie przez całe pole gry;
#   nazwa     – czarny pas na pół ekranu z nazwą (zwykła wygrana: mały czerwony okrzyk na automacie i kwota u góry);
#   na mapie  – pioruny w seriach; obraz sceny jest naprawdę oświetlany (shaders/skill_storm_light.gdshader);
#   koniec    – dym, stygnące pęknięcia, światło wraca.
# Barwa: kość + zimna poświata z Pal.ASH_LIGHT – bez czerwieni wygranych i zieleni Dusz.
# Użycie: dziecko dowolnego węzła; `prepare()` z wyprzedzeniem, `play(bębny, pola, klucz nazwy, opcje)` po
# `ReelGrid.play_finished`. Opcje: `avoid` (Array[Rect2], px ekranu – miejsca bez uderzeń), `floor` (Control na
# posadzce pod Maszynami – tam osmalenia), `salt` (int, np. numer pociągnięcia). Nie blokuje myszy, nie zatrzymuje
# piasku, nie zna logiki. Sygnały: `cast` (błysk), `struck(pos)` (każde uderzenie), `finished`.
# Dźwięk (AudioHub): `skill_bolt_charge` (start), `skill_bolt_cast` (błysk), `skill_bolt_strike`,
# `_2`, `_3` (uderzenia, na zmianę).
# „Ogranicz ruch”: nieruchoma plansza – nazwa, kilka stojących piorunów, osmalenia; bez błysku, drżenia i fali.
class_name ReelSkillFx
extends CanvasLayer

signal cast
signal struck(pos: Vector2)
signal finished

const K := preload("res://scripts/ui/j4/reel_win_fx_kit.gd")
const BOLT := preload("res://shaders/skill_bolt.gdshader")
const LIGHT := preload("res://shaders/skill_storm_light.gdshader")
const SCORCH := preload("res://shaders/skill_scorch.gdshader")
const SMOKE := preload("res://shaders/skill_smoke.gdshader")
const LAYER := 45

# --- oś (s)
const CELL_AT: Array[float] = [0.0, 0.36, 0.72]  # zapłon kolejnych pól = trzy iskrzenia w skill_bolt_charge
const T_SUCK := 1.12
const T_CAST := 1.27
const FLASH_S := 0.34
const CRAWL_FPS := 24.0
const CRAWL_N := 12
const PLATE_IN := T_CAST + 0.05
const PLATE_OUT := T_CAST + 1.02
const PLATE_GONE := PLATE_OUT + 0.20
const T_STORM := T_CAST + 1.06
const FADE_S := 1.6  # dym i stygnięcie; światło wraca szybciej (LIGHT_BACK_S)
const LIGHT_BACK_S := 0.75
const RM_FADE_S := 0.3
const RM_HOLD_S := 2.2

const FLASH_A := 0.50
const FLASH_LIGHT := 3.4  # ile razy błysk rozjaśnia samą scenę (mnożenie obrazu, nie mgła)
const SHAKE_PX := 9.0
const FLOOR := Rect2(70, 420, 0, 480)  # gdzie biją pioruny: y od / do; x od lewej do automatu − 90
const PLATE_Y := 455.0
const PLATE_H := 288.0
const TITLE_PX := 232
const SUB_PX := 32
const SYM_X := 2.0
const STRIKE_SFX_GAP := 0.08
const STRIKE_SFX: Array[String] = ["skill_bolt_strike", "skill_bolt_strike_2", "skill_bolt_strike_3"]  # na zmianę

var _t := -1.0
var _rm := false
var _grid: ReelGrid
var _cells: Array[int] = []
var _opts := {}
var _tapes := {}
var _storm := ReelSkillStorm.new()
var _done := {}
var _next := 0
var _sfx_t := -1.0
var _hits := -1  # ile uderzeń zagrało (numer wariantu dźwięku)
var _light_rect: ColorRect
var _fx: Control
var _cell_view: Control
var _halo: Control
var _smoke: Control
var _band: Control
var _title: ReelWinFxText
var _sub: Label
var _bolts: Control
var _flash: ColorRect
var _scorch: Control


func _init() -> void:
	layer = LAYER
	name = "ReelSkillFx"


func _ready() -> void:
	_light_rect = ColorRect.new()
	_light_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_light_rect.material = _mat(LIGHT, {&"c_cold": Pal.ASH_LIGHT, &"c_cloud": Pal.WALL_SEAM})
	add_child(_light_rect)
	# błysk pod wyładowaniami i pasem – nazwa nie może się w nim rozmyć
	_flash = ColorRect.new()
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_flash)
	_fx = Control.new()
	_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fx)
	_cell_view = _canvas(_draw_cells, null)
	_smoke = _canvas(func() -> void: _storm.draw_smoke(_smoke, _tapes, _t - T_STORM),
		_mat(SMOKE, {&"c_smoke": Pal.ASH_LIGHT, &"c_lit": Pal.BONE_SHADE}))
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_halo = _canvas(_draw_halo, add)
	_band = _canvas(_draw_band, null)
	_title = ReelWinFxText.new()
	_title.colors(Pal.BONE, Pal.BONE, Pal.BONE_SHADE.lerp(Pal.ASH_LIGHT, 0.45), Pal.ASH_LIGHT, Pal.BONE)
	_fx.add_child(_title)
	_sub = Label.new()
	_sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var fv := FontVariation.new()
	fv.base_font = K.font()
	fv.spacing_glyph = 10
	var ls := LabelSettings.new()
	ls.font = fv
	ls.font_size = SUB_PX
	ls.font_color = Pal.BONE_SHADE
	ls.outline_size = 8
	ls.outline_color = Pal.VOID_DEEP
	_sub.label_settings = ls
	_fx.add_child(_sub)
	_bolts = _canvas(_draw_bolts, _mat(BOLT, {&"c_core": Pal.BONE, &"c_halo": Pal.ASH_LIGHT}))
	visible = false
	set_process(false)


static func _mat(shader: Shader, cols: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shader
	for k: StringName in cols:
		m.set_shader_parameter(k, cols[k])
	return m


func _canvas(f: Callable, m: Material) -> Control:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	c.material = m
	c.draw.connect(f)
	_fx.add_child(c)
	return c


func active() -> bool:
	return _t >= 0.0


## Wczytuje taśmy w tle (ok. 42 MB karty na czas pokazu) – np. gdy bębny jeszcze się kręcą.
func prepare() -> void:
	if _tapes.is_empty():
		ReelSkillTape.request()


## Pokaz dla pól `cells` (0…8, trzy w linii); false = już trwa. Headless – same sygnały.
func play(grid: ReelGrid, cells: Array[int], name_key: String, opts := {}) -> bool:
	if active():
		return false
	if DisplayServer.get_name() == "headless":
		cast.emit()
		finished.emit()
		return true
	prepare()
	if _tapes.is_empty():
		_tapes = ReelSkillTape.collect()
		_tapes[&"white"] = _white()
	_grid = grid
	_cells = cells
	_opts = opts
	_rm = Settings.reduce_motion
	# nieruchome pioruny stoją za pasem (nazwa czytelna); zwykle wyładowania idą nad wszystkim
	_fx.move_child(_bolts, _band.get_index() if _rm else _fx.get_child_count() - 1)
	_done.clear()
	_next = 0
	_sfx_t = -1.0
	_hits = -1
	_sub.text = tr("UI_SKILL_LABEL")
	_title.set_font_lines([[tr(name_key), TITLE_PX]])
	var field := FLOOR
	field.size.x = _field_w() - 90.0 - field.position.x
	field.position.y += _top_y()
	_storm.plan(field, _typed(opts.get("avoid", [])), int(opts.get("salt", 0)))
	_put_scorch(opts.get("floor") as Control)
	_t = 0.0
	visible = true
	set_process(true)
	_apply()
	return true


static func _typed(a: Array) -> Array[Rect2]:
	var out: Array[Rect2] = []
	out.assign(a)
	return out


static func _white() -> Texture2D:
	var im := Image.create(2, 2, false, Image.FORMAT_L8)
	im.fill(Color(1, 1, 1))
	return ImageTexture.create_from_image(im)


## Osmalenia leżą na posadzce (pod Maszynami i ofiarami); bez `floor` – w warstwie pokazu.
func _put_scorch(floor_layer: Control) -> void:
	_scorch = Control.new()
	_scorch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scorch.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_scorch.size = Vector2(1920, 1080)  # rozmiar 0 bywa odcinany (jak warstwy ReelGrid)
	_scorch.material = _mat(SCORCH, {&"c_soot": Pal.VOID_DEEP, &"c_hot": Pal.BONE, &"c_ember": Pal.ALARM})
	_scorch.draw.connect(func() -> void:
		var t := 9.0 if _rm else _t - T_STORM
		_storm.draw_scorch(_scorch, _tapes, t, _fade(), _rm))
	if floor_layer != null:
		floor_layer.add_child(_scorch)
	else:
		_fx.add_child(_scorch)
		_fx.move_child(_scorch, 0)


func _total() -> float:
	return RM_FADE_S * 2.0 + RM_HOLD_S if _rm else T_STORM + _storm.end_s + FADE_S


func _process(delta: float) -> void:
	_t += minf(delta, 1.0 / 30.0)
	if _once(&"charge", 0.0):
		AudioHub.play("skill_bolt_charge")
	if _once(&"cast", 0.0 if _rm else T_CAST):
		AudioHub.play("skill_bolt_cast")
		cast.emit()
	if not _rm:
		_tick_strikes()
	if _t >= _total():
		_end()
		return
	_apply()


func _once(id: StringName, at: float) -> bool:
	if _t < at or _done.has(id):
		return false
	_done[id] = true
	return true


func _tick_strikes() -> void:
	while _next < _storm.strikes.size():
		var s := _storm.strikes[_next]
		if _t < T_STORM + float(s["t"]) + ReelSkillStorm.HIT_AT:
			return
		_next += 1
		if _t - _sfx_t >= STRIKE_SFX_GAP:
			_sfx_t = _t
			_hits += 1
			AudioHub.play(STRIKE_SFX[_hits % STRIKE_SFX.size()], {"volume_db": 0.0 if bool(s["big"]) else -5.0})
		struck.emit(s["pos"])


func _end() -> void:
	_t = -1.0
	visible = false
	set_process(false)
	if is_instance_valid(_scorch):
		_scorch.queue_free()
	_scorch = null
	_tapes.clear()  # taśmy wracają do puli – karta wolna
	finished.emit()


# --- stan w chwili _t ---

func _span(a: float, b: float) -> float:
	return clampf((_t - a) / (b - a), 0.0, 1.0)


func _field_w() -> float:
	return maxf(0.0, _light_rect.get_viewport_rect().size.x - float(SidePanelJ4.frame_width()))


func _top_y() -> float:
	return roundf((_light_rect.get_viewport_rect().size.y - 1080.0) * 0.5)


## Obecność całości na końcu: 1 → 0 (przy „Ogranicz ruch” także wejście).
func _fade() -> float:
	if _rm:
		return minf(_span(0.0, RM_FADE_S), 1.0 - _span(RM_FADE_S + RM_HOLD_S, _total()))
	return 1.0 - K.smooth(_span(_total() - FADE_S * 0.85, _total()))


## Ciemność i chmura znikają szybciej niż dym i osmalenia.
func _light_on() -> float:
	return _fade() if _rm else 1.0 - K.smooth(_span(_total() - FADE_S, _total() - FADE_S + LIGHT_BACK_S))


## Żar pola nr `i` z trójki.
func _heat(i: int) -> float:
	if _rm:
		return 0.7 * _fade()
	var u := _t - CELL_AT[i]
	if u < 0.0:
		return 0.0
	if _t >= T_CAST:
		return 1.4 * exp(-(_t - T_CAST) / 0.22)
	var up := 0.55 + 0.9 * exp(-u / 0.09) + 0.55 * _span(0.6, T_SUCK)
	if _t >= T_SUCK:
		up *= lerpf(1.0, 0.0 if i != 1 else 1.6, _span(T_SUCK, T_SUCK + 0.10))
	return up


func _apply() -> void:
	var vp := _light_rect.get_viewport_rect().size
	for c: Control in [_light_rect, _fx, _cell_view, _halo, _smoke, _band, _bolts, _flash]:
		c.size = vp
	var ts := _t - T_STORM
	var f := _light_on()
	var shake := 0.0
	if not _rm:
		shake = maxf(_storm.shake(ts), exp(-(_t - T_CAST) / 0.13) if _t >= T_CAST else 0.0)
	var amp := pow(shake, 1.3) * SHAKE_PX
	var off := Vector2(sin(_t * 71.0) * 0.7, cos(_t * 88.0)) * amp
	_fx.position = -off
	var m := _light_rect.material as ShaderMaterial
	var dark := 0.62 if _rm else K.smooth(_span(0.15, T_SUCK)) * 0.55
	var panel := 0.55 if _rm else 0.62 * K.smooth(_span(0.0, 0.4))
	if not _rm and _t >= T_SUCK:  # cisza przed błyskiem
		dark = lerpf(0.55, 0.80, _span(T_SUCK, T_SUCK + 0.08))
		panel = 0.80
		if _t >= T_CAST:
			dark = lerpf(0.66, 0.60, _span(T_CAST, T_STORM))
			panel = lerpf(0.55, 0.35, _span(T_CAST, T_STORM))
	m.set_shader_parameter(&"rect_px", vp)
	m.set_shader_parameter(&"panel_x", _field_w())
	m.set_shader_parameter(&"dim_field", 1.0 - dark * f)
	m.set_shader_parameter(&"dim_panel", 1.0 - panel * f)
	m.set_shader_parameter(&"cold", f * (1.0 if _rm else K.smooth(_span(0.2, T_CAST))))
	m.set_shader_parameter(&"cloud", f * (0.8 if _rm else 0.35 * _span(0.4, T_CAST) + 0.65 * _span(T_CAST, T_STORM)))
	m.set_shader_parameter(&"time_s", 0.0 if _rm else _t)
	m.set_shader_parameter(&"shake", off)
	var sheet := 0.0 if _rm else _storm.sheet(ts)
	if not _rm and _t >= T_CAST:
		sheet = maxf(sheet, FLASH_LIGHT * exp(-(_t - T_CAST) / 0.20))
	m.set_shader_parameter(&"sheet", sheet)
	var li := _still_lights(f) if _rm else _storm.lights(ts)
	m.set_shader_parameter(&"lights", li[0])
	m.set_shader_parameter(&"bolts", li[1])
	m.set_shader_parameter(&"wave", _wave(ts))
	var fl := 0.0 if _rm or _t < T_CAST else pow(1.0 - _span(T_CAST, T_CAST + FLASH_S), 2.2)
	_flash.color = Color(Pal.BONE, FLASH_A * fl)
	_place_text(vp)
	for c: Control in [_cell_view, _halo, _smoke, _band, _bolts, _scorch]:
		if is_instance_valid(c):
			c.queue_redraw()


func _still_lights(f: float) -> Array[PackedVector4Array]:
	var a := PackedVector4Array()
	var b := PackedVector4Array()
	for s in _storm.strikes:
		if int(s["i"]) % 4 == 0 and a.size() < ReelSkillStorm.MAX_LIGHTS:
			var p: Vector2 = s["pos"]
			a.append(Vector4(p.x, p.y, 1.1 * f, 150.0))
			b.append(Vector4(p.x + float(s["tilt"]) * p.y, p.x, p.y, 0.5 * f))
	while a.size() < ReelSkillStorm.MAX_LIGHTS:
		a.append(Vector4.ZERO)
		b.append(Vector4.ZERO)
	return [a, b]


## Fala w obrazie po ostatnim wielkim uderzeniu.
func _wave(ts: float) -> Vector4:
	if _rm:
		return Vector4.ZERO
	var out := Vector4.ZERO
	for s in _storm.strikes:
		var u := ts - float(s["t"]) - ReelSkillStorm.HIT_AT
		if bool(s["big"]) and u >= 0.0 and u < 0.42:
			var p: Vector2 = s["pos"]
			out = Vector4(p.x, p.y, 40.0 + 900.0 * u, 13.0 * pow(1.0 - u / 0.42, 1.5))
	return out


# --- automat ---

func _cell_mid(i: int) -> Vector2:
	return _grid.get_global_transform_with_canvas() * _grid.cell_center(_cells[i])


## Trzy pola jasne na przygaszonym automacie; po błysku – wypalone, wracają na końcu.
func _draw_cells() -> void:
	var x := _grid.get_global_transform_with_canvas()
	_cell_view.draw_set_transform_matrix(x)
	var a := _fade() * (1.0 if _rm else _span(0.0, 0.1))
	for i in _cells.size():
		var c := _cells[i]
		var h := clampf(_heat(i), 0.0, 1.0)
		var spent := not _rm and _t >= T_CAST
		var k := lerpf(0.42 if spent else 0.62, 1.0, h)
		_cell_view.draw_texture_rect(_grid.tile(c), _grid.cell_rect(c), false, Color(Color.WHITE * k, a))
		ReelCellShape.draw(_cell_view, c, ReelCellShape.Part.FILL, Color(Pal.VOID_DEEP, 0.45 * a * h))
		var tex := _grid.sym_texture("bolt")
		var jit := Vector2.ZERO
		if not _rm and _t > 0.6 and _t < T_CAST:  # symbole drżą coraz mocniej
			jit = Vector2(sin(_t * 97.0 + i * 2.0), cos(_t * 113.0 + i)) * 2.6 * _span(0.6, T_SUCK)
		var sz := tex.get_size() * (1.0 + 0.16 * clampf(_heat(i) - 0.6, 0.0, 1.0))
		_cell_view.draw_texture_rect(tex, Rect2(_grid.cell_center(c) + jit - sz * 0.5, sz), false,
			Color(Color.WHITE * (0.34 if spent and h < 0.05 else maxf(k, 0.34)), a))


func _cold_glow() -> Color:
	return Pal.ASH_LIGHT


## Zimny żar w szczelinach kamienia (maski pól) i poświata wokół.
func _draw_halo() -> void:
	_halo.draw_set_transform_matrix(_grid.get_global_transform_with_canvas())
	var glow := K.soft(&"round")
	for i in _cells.size():
		var h := _heat(i)
		if h <= 0.01:
			continue
		var c := _cells[i]
		var col := _cold_glow()
		for _k in 2:
			ReelCellShape.light(_halo, c, Color(col * 2.0, minf(1.0, h)))
		ReelCellShape.draw(_halo, c, ReelCellShape.Part.EDGE, Color(Pal.BONE, minf(1.0, h * 0.9)))
		var r := 95.0 + 45.0 * h
		var mid := _grid.cell_center(c)
		_halo.draw_texture_rect(glow, Rect2(mid - Vector2(r, r), Vector2(r, r) * 2.0), false, Color(col * 1.5, 0.5 * h))


# --- pas z nazwą ---

## Otwarcie pasa: 0 (kreska) … 1; przy zamykaniu kreska idzie w górę, w chmurę.
func _open() -> float:
	if _rm:
		return 1.0
	return K.out_expo(_span(PLATE_IN, PLATE_IN + 0.16)) * (1.0 - K.in_cubic(_span(PLATE_OUT, PLATE_OUT + 0.12)))


func _plate_y() -> float:
	var y := PLATE_Y + _top_y()
	return y if _rm else y - (PLATE_Y - 60.0) * K.in_cubic(_span(PLATE_OUT + 0.08, PLATE_GONE))


func _plate_on() -> bool:
	return _rm or (_t >= PLATE_IN and _t < PLATE_GONE)


func _draw_band() -> void:
	var h := PLATE_H * _open()
	if not _plate_on() or h < 2.0:
		return
	var a := _fade() if _rm else 1.0
	var w := _field_w()
	var y := _plate_y()
	var top := PackedVector2Array()
	var bot := PackedVector2Array()
	var n := 26
	for i in n + 1:  # rozdarta krawędź: zęby naprzemiennie, głębokość z haszu
		var x := w * float(i) / float(n)
		var d := (K.hash01(i, 3) * 20.0 + 5.0) * (1.0 if i % 2 == 0 else -0.35) * _open()
		var e := (K.hash01(i, 8) * 20.0 + 5.0) * (1.0 if i % 2 == 1 else -0.35) * _open()
		top.append(Vector2(x, y - h * 0.5 - d))
		bot.append(Vector2(x, y + h * 0.5 + e))
	var poly := top.duplicate()
	for i in range(n, -1, -1):
		poly.append(bot[i])
	_band.draw_colored_polygon(poly, Color(Pal.VOID_DEEP, 0.90 * a))
	for line: PackedVector2Array in [top, bot]:
		_band.draw_polyline(line, Color(Pal.ASH_LIGHT, a), 5.0, true)
	var tex := _grid.sym_texture("bolt")  # ten sam symbol, który wypadł na bębnach – po obu stronach nazwy
	var sz := tex.get_size() * SYM_X
	var half := minf(_title.letters().x * _title.main_scale * 0.5 + 40.0 + sz.x * 0.5, w * 0.5 - sz.x * 0.5 - 20.0)
	if _open() > 0.8:
		for i in 2:
			var c := Vector2(w * 0.5 + (half if i == 1 else -half), y + 20.0)
			_band.draw_texture_rect(tex, Rect2((c - sz * 0.5).round(), sz), false, Color(Color.WHITE, _title.alpha))


func _place_text(vp: Vector2) -> void:
	var at := Vector2(_field_w() * 0.5, _plate_y())
	var on := _plate_on()
	_title.visible = on
	_sub.visible = on
	if not on:
		return
	var ts := _t - (PLATE_IN + 0.05)
	var p := 1.0 if _rm else K.out_expo(ts / 0.16)
	var a := _fade() if _rm else clampf(ts / 0.04, 0.0, 1.0) * (1.0 - _span(PLATE_OUT, PLATE_OUT + 0.10))
	var fit := minf(1.0, (_field_w() - 460.0) / maxf(1.0, _title.letters().x))
	_title.position = at + Vector2(0, 22)
	_title.main_scale = fit * lerpf(2.1, 1.0, p)
	_title.main_off = Vector2.ZERO
	_title.alpha = a
	_title.ghosts = []
	if not _rm and p < 0.999:
		for g in 3:
			_title.ghosts.append({"pos": Vector2.ZERO, "sc": fit * lerpf(2.1, 1.0, p) * (1.0 + 0.10 * (g + 1)),
				"col": Color(Pal.ASH_LIGHT, 0.35 * a * (1.0 - p))})
	var sweep := -1.0 if _rm else _span(PLATE_IN + 0.45, PLATE_IN + 0.85) * 1.2
	_title.look(0.0 if _rm else K.punch(ts, 0.12, 1.0, 0.09), sweep, 0.9)
	_sub.reset_size()
	_sub.position = Vector2(roundf(at.x - _sub.size.x * 0.5), roundf(at.y - PLATE_H * 0.5 + 12.0)).max(Vector2.ZERO)
	_sub.modulate.a = a if _rm else a * _span(PLATE_IN + 0.18, PLATE_IN + 0.28)
	_sub.size.x = minf(_sub.size.x, vp.x)


# --- wyładowania ---

func _draw_bolts() -> void:
	if _rm:
		_storm.draw_still(_bolts, _tapes, 0.75 * _fade())
		return
	var step := int(_t * 15.0)  # kształt przeskoków zmienia się 15 razy na sekundę
	if _t < T_CAST:
		_draw_charge(step)
	else:
		_draw_cast(step)
	_storm.draw_bolts(_bolts, _tapes, _t - T_STORM)
	if _t > T_STORM + 0.5 and _t < _total() - 0.5:
		_draw_leftover()


func _sym_glow(i: int, power: float) -> void:
	var tex := _grid.sym_texture("bolt")
	var sz := tex.get_size() * (1.0 + 0.16 * clampf(_heat(i) - 0.6, 0.0, 1.0))
	_bolts.draw_texture_rect(tex, Rect2(_cell_mid(i) - sz * 0.5, sz), false, Color(1, 1, 1, power))


func _draw_charge(step: int) -> void:
	for i in _cells.size():
		var h := _heat(i)
		if h > 0.0:
			_sym_glow(i, clampf(h * 0.8 - 0.25, 0.0, 1.3))
			for j in 1 + int(_t > 0.7):  # iskrzenie po krawędzi kamienia
				var q := step * 3 + i * 17 + j * 7
				if K.hash01(q, 4) < 0.45 + 0.4 * _span(0.5, T_SUCK):
					_spark(_cell_mid(i), q, h)
	if _t >= T_SUCK:
		return
	for i in _cells.size() - 1:
		var from := CELL_AT[i + 1] - 0.05
		if _t < from:
			continue
		var fresh := exp(-(_t - from) / 0.12)
		if fresh > 0.2 or K.hash01(step, i + 60) < 0.35 + 0.65 * _span(0.6, T_SUCK):
			for j in 1 + int(_t > 0.85):
				ReelSkillTape.link(_bolts, _tapes, &"skill_bolt_jump", (step * 5 + i * 3 + j * 7) % 16,
					_cell_mid(i), _cell_mid(i + 1), 0.75 + 0.6 * fresh + 0.3 * _span(0.6, T_SUCK), 1.6)


## Krótki łuk po krawędzi pola: od rogu wzdłuż boku.
func _spark(mid: Vector2, q: int, power: float) -> void:
	var half := _grid.cell_rect(0).size * 0.5 + Vector2(4, 4)
	var side := int(K.hash01(q, 9) * 4.0)
	var d := Vector2.RIGHT.rotated(side * PI * 0.5)
	var n := d.orthogonal()
	var a := mid + d * half + n * half * (K.hash01(q, 21) * 1.6 - 0.8)
	ReelSkillTape.link(_bolts, _tapes, &"skill_bolt_jump", q % 16, a, a + n * (34.0 if side % 2 == 0 else -34.0),
		0.55 * minf(power, 1.2), 1.3)


func _draw_cast(step: int) -> void:
	var f := int((_t - T_CAST) * CRAWL_FPS)
	var mid := _cell_mid(1)
	if f < CRAWL_N:
		var k := mid.x / 1400.0
		_bolts.draw_set_transform(mid, 0.0, Vector2(k, k))
		ReelSkillTape.draw(_bolts, _tapes, &"skill_bolt_crawl", f, Vector2(-1400, -245), 1.25)
		_bolts.draw_set_transform(Vector2.ZERO)
	for i in _cells.size():
		var h := _heat(i)
		if h > 0.05:
			_sym_glow(i, h)
	if not _plate_on():
		return
	var w := _field_w()  # krawędzie pasa iskrzą
	var y := _plate_y()
	var h2 := PLATE_H * _open() * 0.5 + 8.0
	var p := 0.55 + 0.6 * exp(-(_t - PLATE_IN) / 0.15) + 0.5 * _span(PLATE_OUT, PLATE_GONE)
	for i in 2:
		var s := -1.0 if i == 0 else 1.0
		for j in 2:
			var fr := (step * 3 + i * 5 + j * 9) % 7 + 8 * j
			var x0 := w * 0.5 * float(j) - 20.0
			ReelSkillTape.link(_bolts, _tapes, &"skill_bolt_arc", fr, Vector2(x0, y + s * h2),
				Vector2(x0 + w * 0.5 + 40.0, y + s * h2), p, 0.5)


## Ostatnie iskry: krótkie łuki przy świeżych osmaleniach.
func _draw_leftover() -> void:
	var ts := _t - T_STORM
	var step := int(_t * 12.0)
	for s in _storm.strikes:
		var u := ts - float(s["t"])
		var i := int(s["i"])
		if u < 0.45 or u > 1.7 or K.hash01(step + i * 13, 31) > 0.30 * (1.0 - u / 1.7) + 0.04:
			continue
		var at: Vector2 = s["pos"]
		var an := K.hash01(step + i, 77) * TAU
		var d := Vector2(cos(an), sin(an) * 0.5) * (46.0 + 40.0 * K.hash01(step, i))
		ReelSkillTape.link(_bolts, _tapes, &"skill_bolt_jump", (step + i * 5) % 16, at + d * 0.15, at + d,
			0.8 * (1.0 - u / 1.9), 0.9)
