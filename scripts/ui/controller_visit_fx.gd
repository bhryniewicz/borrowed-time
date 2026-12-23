# ControllerVisitFx – „Wizyta kontrolera” (PROPOZYCJA, 23.12.2026): na bębnach wypadł jeden symbol kontrolera i jest
# kłopot. Symbol pulsuje czerwienią, automat gaśnie, koguty się kręcą → cisza → z pola bębna wybucha protokół kontroli,
# stempel wbija „KONTROLA”, napis, taśma i migające znaki → protokół rozrywa się na trzy pasy, które lecą na miejsca
# trzech rozporządzeń. Klatki wyrenderowane poza grą w three.js (art/v3/three/controller/ – README tam).
# Użycie: dziecko dowolnego węzła; `prepare()` z wyprzedzeniem, `play(bębny, pole)` po zatrzymaniu bębnów.
# Sygnały: `alarm` (start), `burst` (wybuch), `hit` (stempel), `forms_due` (TERAZ otworzyć ekran rozporządzeń – jego
# druki dojeżdżają pod pasami, a pasy gasną), `finished`. Sam nie zna logiki: niczego nie losuje i nie decyduje.
# Dźwięk: AudioHub `controller_alarm` (start), `controller_sting` (wybuch – smutna muzyczka), `stamp_hit` (stempel).
# „Ogranicz ruch”: nieruchoma plansza (druk ze stemplem, napis, znaki), te same sygnały i dźwięki.
class_name ControllerVisitFx
extends CanvasLayer

signal alarm
signal burst
signal hit
signal forms_due
signal finished

# --- czasy (s) – kolejne odcinki osi
const ALARM_S := 0.80  # symbol pulsuje, automat gaśnie
const FREEZE_S := 0.18  # cisza: światła gasną, nic się nie rusza
const FLY_S := 34.0 / 60.0  # wybuch → uderzenie stempla
const HIT_STOP_S := 0.07
const SETTLE_S := 26.0 / 60.0  # stempel odskakuje, kurz
const HOLD_S := 0.60  # druk leży, napis do przeczytania
const RIP_S := 28.0 / 60.0  # rozdarcie i lot pasów na miejsca druków
const OUT_S := 0.55  # pasy gasną nad drukami rozporządzeń
const T_BURST := ALARM_S + FREEZE_S
const T_HIT := T_BURST + FLY_S
const T_RIP := T_HIT + HIT_STOP_S + SETTLE_S + HOLD_S
const T_LAND := T_RIP + RIP_S
const T_FORMS := T_LAND - 0.30  # ekran rozporządzeń potrzebuje ok. 0,47 s, żeby pierwszy druk stanął
const T_END := T_LAND + OUT_S
## „Ogranicz ruch”: wejście, postój, wyjście planszy.
const RM_FADE_S := 0.15
const RM_HOLD_S := 1.6

const LAYER := 50
const DATA := "res://assets/sprites/v3/controller/controller_burst.json"
const BEACON := preload("res://shaders/controller_beacon.gdshader")
const DOC_SHADER := preload("res://shaders/premul_clamp.gdshader")
const FRAME := Vector2(1920, 1080)
const TAPE_FPS := 60.0
const FLY_N := 34
const AFTER_N := 13
const RIP_N := 28
const LAND_F := 22.0  # klatka, w której druk leży już na polu (dalej bez poprawki na pole bębna)
const CELL_REF := Vector2(1660, 405)  # środek pola, z którego wylatuje druk w renderze
const STRIP_X: Array[float] = [0.0, 472.0, 930.0, 1920.0]  # granice trzech pasów po wylądowaniu
const STRIP_FADE := Vector3(0.12, 0.10, 0.16)  # początek (s od lądowania), co ile kolejny pas, czas gaśnięcia

const DIM_FIELD := 0.55
const DIM_MACHINE := 0.74
const DIM_FREEZE := 0.88
const PULSES := 2.0  # mrugnięcia symbolu w czasie alarmu
const PULSE_GROW := 0.16
const BLINK_S := 0.36  # okres migania znaków (< 3 błyski na sekundę)
const SIREN_PX := 168.0
const SIREN_X: Array[float] = [112.0, 1288.0]
const SIREN_S := 0.8  # obrót
const SIGN_PX := Vector2(150, 138)
const TITLE_PX := 116
const SUB_PX := 30
const TITLE_Y := 92.0
const SUB_Y := 178.0
const TAPES: Array[Vector3] = [Vector3(700, 262, -4.0), Vector3(700, 968, 3.0)]  # środek x, y, kąt
const SHAKE_PX := 14.0
const SHAKE_S := 0.32

var _t := -1.0
var _rm := false
var _grid: ReelGrid
var _cell := 0
var _sent := {}
var _frames := {}
var _tex := {}
var _lang := "en"
var _block: Control  # tło: przygaszenie, automat, taśma ostrzegawcza
var _light: ColorRect
var _glow: Control
var _doc: Control  # klatki z three.js (alfa przemnożona)
var _top: Control  # znaki i koguty
var _title: Label
var _sub: Label


func _init() -> void:
	layer = LAYER
	name = "ControllerVisitFx"


func _ready() -> void:
	_block = _canvas(_draw_back, CanvasItemMaterial.BLEND_MODE_MIX)
	_light = ColorRect.new()
	_light.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = BEACON
	m.set_shader_parameter(&"color", Pal.ALARM)
	_light.material = m
	add_child(_light)
	_glow = _canvas(_draw_glow, CanvasItemMaterial.BLEND_MODE_ADD)
	_top = _canvas(_draw_props, CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA)
	_doc = _canvas(_draw_doc, CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA)
	var dm := ShaderMaterial.new()
	dm.shader = DOC_SHADER
	_doc.material = dm
	_title = _label(TITLE_PX, 22)
	_sub = _label(SUB_PX, 12)
	_sub.add_theme_color_override(&"font_color", Pal.BONE_SHADE)
	visible = false
	set_process(false)


func _canvas(f: Callable, blend: CanvasItemMaterial.BlendMode) -> Control:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var m := CanvasItemMaterial.new()
	m.blend_mode = blend
	c.material = m
	c.draw.connect(f)
	add_child(c)
	return c


func _label(px: int, outline: int) -> Label:
	var l := Label.new()
	l.uppercase = true
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	DocFont.apply(l, px, px == TITLE_PX)
	l.add_theme_color_override(&"font_color", Pal.BONE)
	l.add_theme_color_override(&"font_outline_color", Pal.INK)
	l.add_theme_constant_override(&"outline_size", outline)
	add_child(l)
	return l


func active() -> bool:
	return _t >= 0.0


## Wczytuje klatki w tle (np. gdy logika już wie, że na bębnach stanie symbol kontrolera).
func prepare() -> void:
	_lang = "pl" if TranslationServer.get_locale().begins_with("pl") else "en"
	for id in _ids():
		if not _tex.has(id) and UiAssets.has_file(id):
			ResourceLoader.load_threaded_request(_path(id))


## Oddaje pamięć karty.
func release() -> void:
	if not active():
		_tex.clear()


## Pokaz dla symbolu na polu `cell` (0…8) stojących bębnów; false = już trwa. Headless – same sygnały.
func play(grid: ReelGrid, cell: int) -> bool:
	if active():
		return false
	if DisplayServer.get_name() == "headless":
		for s: Signal in [alarm, burst, hit, forms_due, finished]:
			s.emit()
		return true
	prepare()
	for id in _ids():
		if not _tex.has(id) and UiAssets.has_file(id):
			_tex[id] = ResourceLoader.load_threaded_get(_path(id))
	if _frames.is_empty():
		_frames = JSON.parse_string(FileAccess.get_file_as_string(DATA))
	_grid = grid
	_cell = cell
	_rm = Settings.reduce_motion
	_sent.clear()
	_title.text = tr("UI_CONTROLLER_TITLE")
	_sub.text = tr("UI_CONTROLLER_SUB")
	_t = 0.0
	visible = true
	_block.mouse_filter = Control.MOUSE_FILTER_STOP  # nic pod spodem nie jest klikalne
	set_process(true)
	_apply()
	return true


func _ids() -> Array[StringName]:
	return [&"controller_fly", StringName("controller_hit_" + _lang), &"controller_sign", &"controller_tape",
		&"controller_siren", &"big_event_glow"]


func _path(id: StringName) -> String:
	return "res://" + String(UiAssets.entry(id).get("file", ""))


func _process(delta: float) -> void:
	_t += minf(delta, 1.0 / 30.0)
	var total := RM_FADE_S * 2.0 + RM_HOLD_S if _rm else T_END
	_cue(&"alarm", 0.0, alarm, "controller_alarm")
	_cue(&"burst", 0.0 if _rm else T_BURST, burst, "controller_sting")
	_cue(&"hit", 0.0 if _rm else T_HIT, hit, "stamp_hit")
	if _t >= T_HIT:
		_tex.erase(&"controller_fly")  # lot skończony – ok. 60 MB karty wolne
	_cue(&"forms", RM_FADE_S + RM_HOLD_S if _rm else T_FORMS, forms_due, "")
	if _t >= total:
		_t = -1.0
		visible = false
		_block.mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_process(false)
		finished.emit()
		return
	_apply()


func _cue(id: StringName, at: float, sig: Signal, sfx: String) -> void:
	if _t < at or _sent.has(id):
		return
	_sent[id] = true
	if sfx != "":
		AudioHub.play(sfx)
	sig.emit()


# --- stan w chwili _t ---

func _span(a: float, b: float) -> float:
	return clampf((_t - a) / (b - a), 0.0, 1.0)


## Widoczność całości: „Ogranicz ruch” – przenikanie; zwykle – gaśnie po oddaniu ekranu drukom.
func _fade() -> float:
	if _rm:
		return minf(_span(0.0, RM_FADE_S), 1.0 - _span(RM_FADE_S + RM_HOLD_S, RM_FADE_S * 2.0 + RM_HOLD_S))
	return 1.0 - _span(T_FORMS, T_FORMS + 0.35)


func _frozen() -> bool:
	return not _rm and _t >= ALARM_S and _t < T_BURST


func _apply() -> void:
	var vp := _block.get_viewport_rect().size
	for c: Control in [_block, _light, _glow, _top, _doc]:
		c.size = vp
	var shake := 0.0
	for at: float in [T_BURST, T_HIT]:
		if not _rm and _t >= at:
			shake = maxf(shake, pow(1.0 - _span(at, at + SHAKE_S), 2.0) * (0.6 if at == T_BURST else 1.0))
	offset = Vector2(sin(_t * 71.0) * 0.4, cos(_t * 88.0)) * shake * SHAKE_PX
	var on := _fade() * (0.0 if _frozen() else 1.0) * (1.0 if _rm else _span(0.0, 0.2))
	var m := _light.material as ShaderMaterial
	var y := SIREN_PX * 0.5 + _top_y()
	m.set_shader_parameter(&"rect_px", vp)
	m.set_shader_parameter(&"lamp_a", Vector2(SIREN_X[0], y))
	m.set_shader_parameter(&"lamp_b", Vector2(SIREN_X[1], y))
	m.set_shader_parameter(&"angle", 0.6 if _rm else _t / SIREN_S * TAU)
	m.set_shader_parameter(&"power", on * (0.45 if _t < T_BURST and not _rm else 0.62))
	_place_text()
	for c: Control in [_block, _glow, _top, _doc]:
		c.queue_redraw()


func _top_y() -> float:
	return roundf((_block.size.y - FRAME.y) * 0.5)


func _place_text() -> void:
	var k := 1.0 if _rm else _span(T_HIT, T_HIT + 0.11)
	var a := _fade()
	for l: Label in [_title, _sub]:
		l.visible = k > 0.0
		l.size = Vector2(_field_w(), l.get_minimum_size().y)
		l.position = Vector2(0, _top_y() + (TITLE_Y if l == _title else SUB_Y) - l.size.y * 0.5)
		l.pivot_offset = l.size * 0.5
		l.modulate.a = a * k
	_title.scale = Vector2.ONE * lerpf(2.2, 1.0, k * k)
	_title.add_theme_color_override(&"font_color", Pal.ALARM if _blink() and not _rm else Pal.BONE)


func _field_w() -> float:
	return maxf(0.0, _block.size.x - float(SidePanelJ4.frame_width()))


## Miganie znaków i napisu: true = zapalone.
func _blink(phase := 0.0) -> bool:
	return fposmod(_t - T_HIT + phase * BLINK_S, BLINK_S) < BLINK_S * 0.5


# --- rysowanie ---

func _draw_back() -> void:
	var a := _fade()
	var vp := _block.size
	var w := _field_w()
	var into := 1.0 if _rm else _span(0.0, 0.35)
	var field := DIM_FIELD * into
	var mach := DIM_MACHINE * into
	if _frozen():
		field = DIM_FREEZE
		mach = DIM_FREEZE
	_block.draw_rect(Rect2(-40, -40, w + 40, vp.y + 80), Color(Pal.VOID_DEEP, field * a))
	_block.draw_rect(Rect2(w, -40, vp.x - w + 40, vp.y + 80), Color(Pal.VOID_DEEP, mach * a))
	_draw_symbol(a)
	if _rm or _t >= T_HIT:
		_draw_tapes(a, w)


## Pole kontrolera nad przygaszonym automatem: pulsuje, w ciszy drga, po wybuchu zostaje osmalone.
func _draw_symbol(a: float) -> void:
	var r := _cell_rect()
	var mid := r.get_center()
	var tex := _grid.sym_texture(_grid._cell_sym(_cell))
	var gone := not _rm and _t >= T_BURST
	_block.draw_texture_rect(_grid.tile(_cell), r, false, Color(Color.WHITE.darkened(0.55 if gone else 0.0), a))
	if gone:
		_block.draw_texture_rect(tex, Rect2(mid - tex.get_size() * 0.5, tex.get_size()), false,
			Color(Color.WHITE.darkened(0.82), a))
		return
	var p := 0.5 if _rm else _pulse()
	_block.draw_rect(r, Color(Pal.VOID, 0.75 * a))  # ciemne pole – czerwony symbol musi się od niego odcinać
	_block.draw_rect(r, Color(Pal.SCAB_DARK, 0.8 * p * a))
	_block.draw_rect(r.grow(1.0), Color(Pal.ALARM, (0.35 + 0.65 * p) * a), false, 4.0)
	var s := tex.get_size() * (1.0 + PULSE_GROW * p)
	if _frozen():
		mid.x += 3.0 if fposmod(_t, 0.066) < 0.033 else -3.0
	_block.draw_texture_rect(tex, Rect2(mid - s * 0.5, s), false, Color(Color.WHITE, a))


func _pulse() -> float:
	return 1.0 if _frozen() else 0.5 - 0.5 * cos(_t / ALARM_S * PULSES * TAU)


func _cell_rect() -> Rect2:
	return _grid.get_global_transform_with_canvas() * _grid.cell_rect(_cell)


func _draw_tapes(a: float, w: float) -> void:
	var tex: Texture2D = _tex.get(&"controller_tape")
	if tex == null:
		return
	for i in TAPES.size():
		var k := 1.0 if _rm else 1.0 - pow(1.0 - _span(T_HIT + 0.05 * i, T_HIT + 0.26 + 0.05 * i), 3.0)
		var t := TAPES[i]
		var side := -1.0 if i == 0 else 1.0
		var ang := deg_to_rad(t.z)
		var x := t.x + side * (1.0 - k) * (w + 600.0)
		# koniec taśmy na krawędzi pola: długość tak dobrana, żeby nie wchodziła na automat
		var half := w * 0.5 / cos(ang)
		var h := float(tex.get_height())
		_block.draw_set_transform(Vector2(x, t.y + _top_y()), ang)
		var src := Rect2(tex.get_width() * 0.5 - half, 0, half * 2.0, h)
		if x + half > w + 1.0:
			var cut := x + half - w
			src.size.x = maxf(0.0, src.size.x - cut)
		_block.draw_rect(Rect2(-half, -h * 0.5 + 34.0, src.size.x, h - 50.0), Color(Pal.VOID_DEEP, 0.5 * a))
		_block.draw_texture_rect_region(tex, Rect2(-half, -h * 0.5, src.size.x, h), src, Color(Color.WHITE, a))
	_block.draw_set_transform(Vector2.ZERO)


## Czerwona poświata pola i błysk wybuchu.
func _draw_glow() -> void:
	var tex: Texture2D = _tex.get(&"big_event_glow")
	var mid := _cell_rect().get_center()
	var a := _fade()
	if tex != null and (_rm or _t < ALARM_S):
		var r := 150.0 + 70.0 * _pulse()
		_glow.draw_texture_rect(tex, Rect2(mid - Vector2(r, r), Vector2(r, r) * 2.0), false,
			Color(Pal.ALARM, (0.5 if _rm else 0.25 + 0.6 * _pulse()) * a))
	if _rm or _t < T_BURST:
		return
	var u := _span(T_BURST, T_BURST + 0.30)
	if u >= 1.0:
		return
	if tex != null:
		var big := lerpf(260.0, 620.0, u)
		_glow.draw_texture_rect(tex, Rect2(mid - Vector2(big, big), Vector2(big, big) * 2.0), false,
			Color(Pal.ALARM, 0.9 * (1.0 - u)))
	var n := 15
	var grow := 1.0 - pow(1.0 - u, 3.0)
	for i in n:  # kolce wybuchu
		var an := TAU * (float(i) + 0.35 * sin(float(i) * 7.3)) / float(n)
		var d := Vector2.from_angle(an)
		var far := (230.0 + 150.0 * absf(sin(float(i) * 4.1))) * (0.45 + 0.75 * grow)
		var near := far * grow * 0.85
		var hw := 17.0 * (1.0 - u)
		_glow.draw_colored_polygon(PackedVector2Array([mid + d * near + d.orthogonal() * hw, mid + d * far,
			mid + d * near - d.orthogonal() * hw]), Color(Pal.BONE if i % 2 == 0 else Pal.ALARM, 1.0 - u))


## Kolor × alfa: rysunki mają kolor przemnożony, więc gaśnięcie mnoży wszystkie kanały.
static func _mul(k: float, a: float) -> Color:
	return Color(k * a, k * a, k * a, a)


func _draw_props() -> void:
	var a := _fade()
	var y0 := _top_y()
	var siren: Texture2D = _tex.get(&"controller_siren")
	if siren != null:
		var down := 1.0 if _rm else 1.0 - pow(1.0 - _span(0.0, 0.28), 3.0)
		var f := 0 if _rm else int(fposmod(_t / SIREN_S, 1.0) * 24.0)
		var lit := 0.28 if _frozen() else 1.0
		for i in SIREN_X.size():
			var g := f if i == 0 else 23 - f
			# koguty wiszą pod sufitem – klatka odwrócona w pionie
			_top.draw_set_transform(Vector2(SIREN_X[i], y0 - 8.0 - (1.0 - down) * SIREN_PX), 0.0, Vector2(1, -1))
			_top.draw_texture_rect_region(siren, Rect2(-SIREN_PX * 0.5, -SIREN_PX, SIREN_PX, SIREN_PX),
				Rect2(g % 6 * 300, g / 6 * 300, 300, 300), _mul(lit, a))
		_top.draw_set_transform(Vector2.ZERO)
	var sign_tex: Texture2D = _tex.get(&"controller_sign")
	if sign_tex == null or (not _rm and _t < T_HIT):
		return
	var half := _title.get_minimum_size().x * 0.5 + SIGN_PX.x * 0.5 + 26.0
	for i in 2:
		var at := T_HIT + 0.06 + 0.07 * i
		var k := 1.0 if _rm else _span(at, at + 0.10)
		if k <= 0.0:
			continue
		var on := _rm or _blink(0.0 if i == 0 else 0.5)
		var sz := SIGN_PX * lerpf(1.9, 1.0, k)
		var c := Vector2(_field_w() * 0.5 + half * (-1.0 if i == 0 else 1.0), y0 + TITLE_Y - 4.0)
		_top.draw_texture_rect(sign_tex, Rect2(c - sz * 0.5, sz), false, _mul(1.25 if on else 0.42, a * k))


func _draw_doc() -> void:
	if _rm:
		_draw_frame("hit_" + _lang, _frames["hit_" + _lang].size() - 1, Vector2.ZERO, _mul(1.0, _fade()))
		return
	if _t < T_BURST:
		return
	var hits := "hit_" + _lang
	var t := _t - T_BURST
	if t < FLY_S:
		var f := t * TAPE_FPS
		var k := 1.0 - smoothstep(0.0, 1.0, minf(1.0, f / LAND_F))
		_draw_frame("fly", mini(int(f), FLY_N - 1), (_cell_rect().get_center() - CELL_REF - Vector2(0, _top_y())) * k)
		return
	t -= FLY_S
	var still := AFTER_N + RIP_N
	if t < HIT_STOP_S:
		_draw_frame(hits, still, Vector2.ZERO)
		return
	t -= HIT_STOP_S
	if t < SETTLE_S:
		_draw_frame(hits, mini(int(t * TAPE_FPS * 0.5), AFTER_N - 1), Vector2.ZERO)
	elif t < SETTLE_S + HOLD_S:
		_draw_frame(hits, still + 1, Vector2.ZERO)
	elif _t < T_LAND:
		_draw_frame(hits, AFTER_N + mini(int((_t - T_RIP) * TAPE_FPS), RIP_N - 1), Vector2.ZERO)
	else:
		for i in 3:  # pasy gasną kolejno, gdy pod nimi stoi już druk rozporządzenia
			var at := T_LAND + STRIP_FADE.x + STRIP_FADE.y * i
			var a := 1.0 - _span(at, at + STRIP_FADE.z)
			_draw_frame(hits, AFTER_N + RIP_N - 1, Vector2.ZERO, _mul(1.0, a), STRIP_X[i], STRIP_X[i + 1])


## Klatka `i` zestawu `set_id` na ekranie; `x0…x1` – tylko pionowy pas (px ekranu).
func _draw_frame(set_id: String, i: int, off: Vector2, col := Color.WHITE, x0 := -1.0, x1 := -1.0) -> void:
	var tex: Texture2D = _tex.get(StringName("controller_" + set_id))
	if tex == null or col.a <= 0.0:
		return
	var f: Array = (_frames[set_id] as Array)[i]
	var k := float(f[6])
	var src := Rect2(f[0], f[1], f[2], f[3])
	var dst := Rect2(Vector2(f[4], f[5]), src.size * k)
	if x1 > 0.0:
		var cut := dst.intersection(Rect2(x0, 0, x1 - x0, FRAME.y))
		src = Rect2(src.position + (cut.position - dst.position) / k, cut.size / k)
		dst = cut
	dst.position += off + Vector2(0, _top_y())
	_doc.draw_texture_rect_region(tex, dst, src, col)
