# ReelSkillFx – „UMIEJĘTNOŚĆ Z AUTOMATU” (PROPOZYCJA, 23.12.2026): trzy takie same symbole w linii nie płacą, tylko
# odpalają coś NA MAPIE. Tu wspólna rama; każda umiejętność to ReelSkillShow (SHOWS: storm – Burza, rain – Krwawy
# deszcz, overtime – Nadgodziny; 24.12.2026), wybierana opcją `skill`:
#   ładunek   – trzy pola żarzą się po kolei, scena ciemnieje;
#   cisza     – światło zapada się w środkowe pole;
#   błysk     – JEDEN pełnoekranowy rozbłysk, umiejętność wychodzi z pola bębna;
#   nazwa     – czarny pas na pół ekranu z nazwą (zwykła wygrana: mały czerwony okrzyk na automacie i kwota u góry);
#   na mapie  – część umiejętności; obraz sceny jest naprawdę oświetlany (shaders/skill_*_light.gdshader);
#   koniec    – światło wraca. Burza trwa ok. 7 s, nowe umiejętności 5 s.
# Użycie: dziecko dowolnego węzła; `prepare(skill)` z wyprzedzeniem, `play(bębny, pola, klucz nazwy, opcje)` po
# `ReelGrid.play_finished`. Opcje: `skill` (domyślnie &"storm"), `avoid` (Array[Rect2], px ekranu – Maszyny),
# `floor` (Control na posadzce pod Maszynami), `salt` (int, np. numer pociągnięcia), `machines` (Array[Dictionary]
# {art: TextureRect, anim: UiAnim} – bryły do mokrego połysku / poświaty i przyspieszenia), `ash` (bool – deszcz
# czarnego popiołu zamiast krwi), `clock` (Rect2, px ekranu – tabliczka czasu, cel zegarków).
# Nie blokuje myszy, nie zatrzymuje piasku, nie zna logiki.
# Sygnały: `cast` (błysk), `struck(pos)` (uderzenia), `time_paid(część)` (Nadgodziny – wołający
# dolicza czas na zegarze), `finished`. Dźwięk (AudioHub): `sfx_*` umiejętności.
# „Ogranicz ruch”: nieruchoma plansza – nazwa i stojący efekt; bez błysku, drżenia i fali.
class_name ReelSkillFx
extends CanvasLayer

signal cast
signal struck(pos: Vector2)
signal finished
signal time_paid(part: float)  # Nadgodziny: jaka część doliczanego czasu już doleciała do zegara (0…1, rośnie)

const K := preload("res://scripts/ui/j4/reel_win_fx_kit.gd")
const SHOWS := {
	&"storm": preload("res://scripts/ui/reel_skill_storm_show.gd"),
	&"rain": preload("res://scripts/ui/reel_skill_rain_show.gd"),
	&"overtime": preload("res://scripts/ui/reel_skill_shift_show.gd"),
}
const LAYER := 45

const RM_FADE_S := 0.3
const RM_HOLD_S := 2.2

const SHAKE_PX := 9.0
const FLOOR := Rect2(70, 420, 0, 480)  # gdzie biją pioruny: y od / do; x od lewej do automatu − 90
const PLATE_Y := 455.0
const PLATE_H := 288.0
const TITLE_PX := 232
const SUB_PX := 32
const SYM_X := 2.0

var _t := -1.0
var _rm := false
var _grid: ReelGrid
var _cells: Array[int] = []
var _opts := {}
var _skill := &""
var _show: ReelSkillShow
var _layers: Array[Control] = []  # warstwy bieżącej umiejętności
var _over: Array[Control] = []  # z nich te nad pasem
var _done := {}
var _paid := 0.0
var _light_rect: ColorRect
var _fx: Control
var _cell_view: Control
var _halo: Control
var _band: Control
var _title: ReelWinFxText
var _sub: Label
var _flash: ColorRect


func _init() -> void:
	layer = LAYER
	name = "ReelSkillFx"


func _ready() -> void:
	_light_rect = ColorRect.new()
	_light_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_light_rect)
	# błysk pod wyładowaniami i pasem – nazwa nie może się w nim rozmyć
	_flash = ColorRect.new()
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_flash)
	_fx = Control.new()
	_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fx)
	_cell_view = _canvas(_draw_cells, null)
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_halo = _canvas(_draw_halo, add)
	_band = _canvas(_draw_band, null)
	_title = ReelWinFxText.new()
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
	visible = false
	set_process(false)


static func mat(shader: Shader, cols: Dictionary) -> ShaderMaterial:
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


## Czas pokazu od startu i od początku części na mapie.
func time() -> float:
	return _t


func map_time() -> float:
	return _t - _show.t_map


## „Ogranicz ruch” w tym pokazie.
func still() -> bool:
	return _rm


func opts() -> Dictionary:
	return _opts


func light_node() -> ColorRect:
	return _light_rect


func cell_half() -> Vector2:
	return _grid.cell_rect(0).size * 0.5


## Symbol pola `i` jeszcze raz, na warstwie `ci` (żar przez materiał warstwy).
func draw_sym(ci: CanvasItem, i: int, power: float) -> void:
	var tex := _grid.sym_texture(_show.sym)
	var sz := tex.get_size() * (1.0 + 0.16 * clampf(heat(i) - 0.6, 0.0, 1.0))
	ci.draw_texture_rect(tex, Rect2(cell_mid(i) - sz * 0.5, sz), false, Color(1, 1, 1, power))


## Warstwa umiejętności na czas pokazu: pod pasem z nazwą albo nad nim.
func add_layer(f: Callable, m: Material, above := false) -> Control:
	var c := _canvas(f, m)
	_layers.append(c)
	if above:
		_over.append(c)
	else:
		_fx.move_child(c, _halo.get_index())
	return c


## Warstwa na posadzce (pod Maszynami i ofiarami); bez `floor` – na spodzie pokazu.
func add_floor(f: Callable, m: Material) -> Control:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	c.size = Vector2(1920, 1080)  # rozmiar 0 bywa odcinany (jak warstwy ReelGrid)
	c.material = m
	c.draw.connect(f)
	_layers.append(c)
	var under := _opts.get("floor") as Control
	if under != null:
		under.add_child(c)
	else:
		_fx.add_child(c)
		_fx.move_child(c, 0)
	return c


## Wybiera umiejętność i wczytuje jej taśmy w tle – np. gdy bębny jeszcze się kręcą.
func prepare(skill := &"storm") -> void:
	if active() or (_show != null and _skill == skill):
		return
	_skill = skill
	_show = SHOWS[skill].new()
	_show.fx = self
	_show.request()


## Pokaz dla pól `cells` (0…8, trzy w linii); false = już trwa. Headless – same sygnały.
func play(grid: ReelGrid, cells: Array[int], name_key := "", options := {}) -> bool:
	if active():
		return false
	if DisplayServer.get_name() == "headless":
		cast.emit()
		time_paid.emit(1.0)
		finished.emit()
		return true
	prepare(StringName(options.get("skill", &"storm")))
	_grid = grid
	_cells = cells
	_opts = options
	_rm = Settings.reduce_motion
	_done.clear()
	_paid = 0.0
	_show.tapes = ReelSkillTape.collect(_show.tape_ids())
	_light_rect.material = _show.light_material()
	_show.build()
	for c in _over:  # nieruchomy efekt stoi za pasem (nazwa czytelna); zwykle idzie nad wszystkim
		_fx.move_child(c, _band.get_index() if _rm and not _show.over_when_still else -1)
	_title.colors(Pal.BONE, Pal.BONE, Pal.BONE_SHADE.lerp(_show.c_glow, 0.45), _show.c_glow, Pal.BONE)
	_sub.text = tr("UI_SKILL_LABEL")
	_title.set_font_lines([[tr(name_key if name_key != "" else _show.name_key), TITLE_PX]])
	var field := FLOOR
	field.size.x = field_w() - 90.0 - field.position.x
	field.position.y += top_y()
	_show.plan(field, options)
	_t = 0.0
	visible = true
	set_process(true)
	_apply()
	return true


func _total() -> float:
	return RM_FADE_S * 2.0 + _show.rm_hold_s if _rm else _show.total()


func _process(delta: float) -> void:
	_t += minf(delta, 1.0 / 30.0)
	if _once(&"charge", 0.0):
		_sfx(_show.sfx_charge)
	if _once(&"cast", 0.0 if _rm else _show.t_cast):
		_sfx(_show.sfx_cast)
		cast.emit()
	if not _rm:
		_show.tick(map_time())
	else:
		_show.tick_still(_t)
	if _t >= _total():
		_end()
		return
	_apply()


## Część czasu, która doleciała (rośnie do 1).
func pay(part: float) -> void:
	if part > _paid:
		_paid = minf(part, 1.0)
		time_paid.emit(_paid)


static func _sfx(id: String) -> void:
	if id != "":
		AudioHub.play(id)


func _once(id: StringName, at: float) -> bool:
	if _t < at or _done.has(id):
		return false
	_done[id] = true
	return true


func _end() -> void:
	pay(1.0)
	_t = -1.0
	visible = false
	set_process(false)
	_show.end()
	for c in _layers:
		if is_instance_valid(c):
			c.queue_free()
	_layers.clear()
	_over.clear()
	_show = null  # taśmy wracają do puli – karta wolna
	finished.emit()


# --- stan w chwili _t ---

func span(a: float, b: float) -> float:
	return clampf((_t - a) / (b - a), 0.0, 1.0)


func field_w() -> float:
	return maxf(0.0, _light_rect.get_viewport_rect().size.x - float(SidePanelJ4.frame_width()))


func top_y() -> float:
	return roundf((_light_rect.get_viewport_rect().size.y - 1080.0) * 0.5)


## Obecność całości na końcu: 1 → 0 (przy „Ogranicz ruch” także wejście).
func fade() -> float:
	if _rm:
		return minf(span(0.0, RM_FADE_S), 1.0 - span(_total() - RM_FADE_S, _total()))
	return 1.0 - K.smooth(span(_total() - _show.fade_s * 0.85, _total()))


## Ciemność i chmura znikają szybciej niż dym i osmalenia.
func _light_on() -> float:
	return fade() if _rm else 1.0 - K.smooth(span(_total() - _show.fade_s, _total() - _show.fade_s + _show.light_back_s))


## Żar pola nr `i` z trójki.
func heat(i: int) -> float:
	if _rm:
		return 0.7 * fade()
	var u := _t - _show.cell_at[i]
	if u < 0.0:
		return 0.0
	if _t >= _show.t_cast:
		return 1.4 * exp(-(_t - _show.t_cast) / 0.22)
	var up := 0.55 + 0.9 * exp(-u / 0.09) + 0.55 * span(_show.t_build, _show.t_suck)
	if _t >= _show.t_suck:
		up *= lerpf(1.0, 0.0 if i != 1 else 1.6, span(_show.t_suck, _show.t_suck + 0.10))
	return up


func _apply() -> void:
	var vp := _light_rect.get_viewport_rect().size
	for c: Control in [_light_rect, _fx, _cell_view, _halo, _band, _flash]:
		c.size = vp
	for c in _layers:
		if c.get_parent() == _fx:
			c.size = vp
	var ts := map_time()
	var f := _light_on()
	var shake := 0.0
	if not _rm:
		shake = maxf(_show.shake(ts), exp(-(_t - _show.t_cast) / 0.13) if _t >= _show.t_cast else 0.0)
	var amp := pow(shake, 1.3) * SHAKE_PX
	var off := Vector2(sin(_t * 71.0) * 0.7, cos(_t * 88.0)) * amp
	_fx.position = -off
	var m := _light_rect.material as ShaderMaterial
	var dark := 0.62 if _rm else K.smooth(span(0.15, _show.t_suck)) * 0.55
	var panel := 0.55 if _rm else 0.62 * K.smooth(span(0.0, 0.4))
	if not _rm and _t >= _show.t_suck:  # cisza przed błyskiem
		dark = lerpf(0.55, 0.80, span(_show.t_suck, _show.t_suck + 0.08))
		panel = 0.80
		if _t >= _show.t_cast:
			dark = _show.dark_field()
			panel = _show.dark_panel()
	m.set_shader_parameter(&"rect_px", vp)
	m.set_shader_parameter(&"panel_x", field_w())
	m.set_shader_parameter(&"dim_field", 1.0 - dark * f)
	m.set_shader_parameter(&"dim_panel", 1.0 - panel * f)
	m.set_shader_parameter(&"time_s", 0.0 if _rm else _t)
	m.set_shader_parameter(&"shake", off)
	_show.light(m, ts, f)
	var fl := 0.0 if _rm or _t < _show.t_cast else pow(1.0 - span(_show.t_cast, _show.t_cast + _show.flash_s), 2.2)
	_flash.color = Color(_show.c_flash, _show.flash_a * fl)
	_place_text(vp)
	for c: Control in [_cell_view, _halo, _band] + _layers:
		c.queue_redraw()


# --- automat ---

func cell_mid(i: int) -> Vector2:
	return _grid.get_global_transform_with_canvas() * _grid.cell_center(_cells[i])


## Trzy pola jasne na przygaszonym automacie; po błysku – wypalone, wracają na końcu.
func _draw_cells() -> void:
	var x := _grid.get_global_transform_with_canvas()
	_cell_view.draw_set_transform_matrix(x)
	var a := fade() * (1.0 if _rm else span(0.0, 0.1))
	for i in _cells.size():
		var c := _cells[i]
		var h := clampf(heat(i), 0.0, 1.0)
		var spent := not _rm and _t >= _show.t_cast
		var k := lerpf(0.42 if spent else 0.62, 1.0, h)
		_cell_view.draw_texture_rect(_grid.tile(c), _grid.cell_rect(c), false, Color(Color.WHITE * k, a))
		ReelCellShape.draw(_cell_view, c, ReelCellShape.Part.FILL, Color(Pal.VOID_DEEP, 0.45 * a * h))
		var tex := _grid.sym_texture(_show.sym)
		var jit := Vector2.ZERO
		if not _rm and _t > _show.t_build and _t < _show.t_cast:  # symbole drżą coraz mocniej
			jit = Vector2(sin(_t * 97.0 + i * 2.0), cos(_t * 113.0 + i)) * 2.6 * span(_show.t_build, _show.t_suck)
		var sz := tex.get_size() * (1.0 + 0.16 * clampf(heat(i) - 0.6, 0.0, 1.0))
		_cell_view.draw_texture_rect(tex, Rect2(_grid.cell_center(c) + jit - sz * 0.5, sz), false,
			Color(Color.WHITE * (0.34 if spent and h < 0.05 else maxf(k, 0.34)), a))


## Żar w szczelinach kamienia (maski pól) i poświata wokół.
func _draw_halo() -> void:
	_halo.draw_set_transform_matrix(_grid.get_global_transform_with_canvas())
	var glow := K.soft(&"round")
	for i in _cells.size():
		var h := heat(i)
		if h <= 0.01:
			continue
		var c := _cells[i]
		var col := _show.c_glow
		for _k in 2:
			ReelCellShape.light(_halo, c, Color(col * 2.0, minf(1.0, h)))
		ReelCellShape.draw(_halo, c, ReelCellShape.Part.EDGE, Color(Pal.BONE, minf(1.0, h * 0.9)))
		var r := 95.0 + 45.0 * h
		var mid := _grid.cell_center(c)
		_halo.draw_texture_rect(glow, Rect2(mid - Vector2(r, r), Vector2(r, r) * 2.0), false, Color(col * 1.5, 0.5 * h))


# --- pas z nazwą ---

func plate_in() -> float:
	return _show.t_cast + 0.05


func plate_out() -> float:
	return _show.t_cast + _show.plate_hold


## Otwarcie pasa: 0 (kreska) … 1; przy zamykaniu kreska może iść w górę, w chmurę.
func open() -> float:
	if _rm:
		return 1.0
	return K.out_expo(span(plate_in(), plate_in() + 0.16)) * (1.0 - K.in_cubic(span(plate_out(), plate_out() + 0.12)))


func plate_y() -> float:
	var y := PLATE_Y + top_y()
	if _rm or not _show.band_up:
		return y
	return y - (PLATE_Y - 60.0) * K.in_cubic(span(plate_out() + 0.08, plate_out() + 0.20))


## Obecność nazwy przy „Ogranicz ruch”.
func _still_plate() -> float:
	var out := _show.rm_plate_s
	return fade() * (1.0 if out <= 0.0 else 1.0 - span(out, out + RM_FADE_S))


func plate_on() -> bool:
	return _still_plate() > 0.0 if _rm else _t >= plate_in() and _t < plate_out() + 0.20


func _draw_band() -> void:
	var h := PLATE_H * open()
	if not plate_on() or h < 2.0:
		return
	var a := _still_plate() if _rm else 1.0
	var w := field_w()
	var y := plate_y()
	var top := PackedVector2Array()
	var bot := PackedVector2Array()
	var n := 26
	for i in n + 1:  # rozdarta krawędź: zęby naprzemiennie, głębokość z haszu
		var x := w * float(i) / float(n)
		var d := (K.hash01(i, 3) * _show.torn + _show.torn * 0.25) * (1.0 if i % 2 == 0 else -0.35) * open()
		var e := (K.hash01(i, 8) * _show.torn + _show.torn * 0.25) * (1.0 if i % 2 == 1 else -0.35) * open()
		top.append(Vector2(x, y - h * 0.5 - d))
		bot.append(Vector2(x, y + h * 0.5 + e))
	var poly := top.duplicate()
	for i in range(n, -1, -1):
		poly.append(bot[i])
	_band.draw_colored_polygon(poly, Color(Pal.VOID_DEEP, 0.90 * a))
	for line: PackedVector2Array in [top, bot]:
		_band.draw_polyline(line, Color(_show.c_edge, a), 5.0, true)
	var tex := _grid.sym_texture(_show.sym)  # ten sam symbol, który wypadł na bębnach – po obu stronach nazwy
	var sz := tex.get_size() * SYM_X
	var half := minf(_title.letters().x * _title.main_scale * 0.5 + 40.0 + sz.x * 0.5, w * 0.5 - sz.x * 0.5 - 20.0)
	if open() > 0.8:
		for i in 2:
			var c := Vector2(w * 0.5 + (half if i == 1 else -half), y + 20.0)
			_band.draw_texture_rect(tex, Rect2((c - sz * 0.5).round(), sz), false, Color(Color.WHITE, _title.alpha))


func _place_text(vp: Vector2) -> void:
	var at := Vector2(field_w() * 0.5, plate_y())
	var on := plate_on()
	_title.visible = on
	_sub.visible = on
	if not on:
		return
	var ts := _t - (plate_in() + 0.05)
	var p := 1.0 if _rm else K.out_expo(ts / 0.16)
	var a := _still_plate() if _rm else clampf(ts / 0.04, 0.0, 1.0) * (1.0 - span(plate_out(), plate_out() + 0.10))
	var fit := minf(1.0, (field_w() - 460.0) / maxf(1.0, _title.letters().x))
	_title.position = at + Vector2(0, 22)
	_title.main_scale = fit * lerpf(2.1, 1.0, p)
	_title.main_off = Vector2.ZERO
	_title.alpha = a
	_title.ghosts = []
	if not _rm and p < 0.999:
		for g in 3:
			_title.ghosts.append({"pos": Vector2.ZERO, "sc": fit * lerpf(2.1, 1.0, p) * (1.0 + 0.10 * (g + 1)),
				"col": Color(_show.c_glow, 0.35 * a * (1.0 - p))})
	var sweep := -1.0 if _rm else span(plate_in() + 0.45, plate_in() + 0.85) * 1.2
	_title.look(0.0 if _rm else K.punch(ts, 0.12, 1.0, 0.09), sweep, 0.9)
	_sub.reset_size()
	_sub.position = Vector2(roundf(at.x - _sub.size.x * 0.5), roundf(at.y - PLATE_H * 0.5 + 12.0)).max(Vector2.ZERO)
	_sub.modulate.a = a if _rm else a * span(plate_in() + 0.18, plate_in() + 0.28)
	_sub.size.x = minf(_sub.size.x, vp.x)
