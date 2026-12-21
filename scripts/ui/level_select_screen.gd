# Wybór poziomu (ScreenLevelSelect) – MAKIETA DO DECYZJI AUTORA (21.12.2026): jedno piętro (Krąg I) i trzy poziomy
# trudności. Niepodpięta do menu ani GameAPI – tylko wygląd; sygnały `chosen(level)` i `back_pressed` dla przyszłego
# przepływu. Język ekranu wyboru postaci: ilustracja na cały ekran, sztandar ScreenBanner z nazwą piętra w lewym
# górnym rogu, pod nim tabliczka (nazwa poziomu, opis, co się zmienia liczbami, wypłata, pieczątka Undevil Inc.),
# PlaqueButton startu w prawym dolnym rogu, powrót w lewym dolnym.
# Tło (gen_level_select.py, ROBOCZE): lej Kręgu I z trzema bramami; wybrany poziom zapala swoją bramę (mapa światła
# `level_select_glow_<n>`, blend ADD) – nastrój od bladego fioletu (1) do krwi (3), płynne przenikanie MOOD_S.
# Zablokowany poziom: tło przygaszone, kłódka, w tabliczce warunek odblokowania.
# Cztery układy wyboru (`layout`):
#   a – trzy kamienie w rzędzie na dole (CharStoneRow jak postacie; glify 1 / 2 / 3 czaszki, kłódka),
#   b – klik w same bramy na ilustracji (LevelGateSpots: narożniki zaznaczenia + tabliczka pod bramą),
#   c – winda firmy po prawej (LevelLift: szyb, kabina zjeżdża do przystanku, niższe Kręgi zaplombowane).
#   d – dwa kroki: tablica 9 Kręgów → trzy druki zleceń obok siebie (LevelOrdersView; własne tło i przyciski).
# „Ogranicz ruch”: nastrój i treść bez przenikania, kabina windy od razu na przystanku.
# Liczby poziomów (LEVELS) – TREŚĆ PRZYKŁADOWA / ROBOCZA do makiety; docelowo z danych Mechanika (DB / balance).
class_name LevelSelectScreen
extends Control

signal chosen(level: int)
signal back_pressed
signal resume_pressed  # tylko układ d (pasek wznowienia)

const GEO_PATH := "res://assets/sprites/v3/level_select/level-select.json"
const MARGIN := 32
const INFO_POS := Vector2(32, 150)
const INFO_W := 520
const INFO_PAD := 20
const INFO_A := 0.86
const BEGIN_SIZE := Vector2(400, 75)
const BACK_SIZE := Vector2(240, 75)
const STONES_BOTTOM := 24
const MOOD_S := 0.5
const SWAP_S := 0.22
const LOCKED_DIM := 0.55  # przyciemnienie tła przy zablokowanym poziomie
const LOCKED_GLOW := 0.18  # słabe światło bramy zablokowanego poziomu (tylko zarys)
const STAMP_SIZE := Vector2(200, 72)

# ROBOCZE – treść przykładowa makiety (due = Próg lat jak circles.json Kręgi I–III; sand, wave, pay – wymyślone).
const LEVELS: Array[Dictionary] = [
	{"n": 1, "due": 100, "sand": 1.0, "wave": 0, "pay": 1.0},
	{"n": 2, "due": 125, "sand": 1.2, "wave": 1, "pay": 1.5},
	{"n": 3, "due": 150, "sand": 1.4, "wave": 2, "pay": 2.0},
]

var args: Dictionary = {}
var layout := "a"
var _sel := 0
var _locked: Array[int] = []  # numery poziomów 1..3
var _stage: Control
var _glows: Array[TextureRect] = []
var _dim: ColorRect
var _banner: ScreenBanner
var _info: PanelContainer
var _body: VBoxContainer
var _begin_btn: PlaqueButton
var _back_btn: PlaqueButton
var _stones: CharStoneRow
var _gates: LevelGateSpots
var _lift: LevelLift
var _orders: LevelOrdersView
var _mood_tw: Tween
var _swap_tw: Tween


## `layout` a|b|c|d, `selected` 1..3, `locked` [numery poziomów]; układ d – także klucze LevelOrdersView.setup().
func setup(p_args: Dictionary) -> void:
	args = p_args


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	layout = str(args.get("layout", "a"))
	for v: Variant in args.get("locked", []):
		_locked.append(int(v))
	_sel = clampi(int(args.get("selected", 1)) - 1, 0, LEVELS.size() - 1)
	var under := ColorRect.new()
	under.color = Pal.INK
	under.size = Vector2(1920, 1080)
	under.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(under)
	if layout == "d":
		_build_orders()
		return
	_build_stage()
	_banner = ScreenBanner.attach(self, "UI_LEVEL_CIRCLE_TITLE")
	_build_info()
	match layout:
		"b":
			_build_gates()
		"c":
			_build_lift()
		_:
			_build_stones()
	_build_buttons()
	_apply_mood(false)
	_fill()
	ScreenFit.attach(self)


## Układ d: cały ekran prowadzi LevelOrdersView, tu tylko przekazanie sygnałów.
func _build_orders() -> void:
	_orders = LevelOrdersView.new()
	_orders.name = "Orders"
	_orders.setup(args)
	_orders.chosen.connect(chosen.emit)
	_orders.back_pressed.connect(back_pressed.emit)
	_orders.resume_pressed.connect(resume_pressed.emit)
	add_child(_orders)


func level() -> int:
	return _orders.level if _orders != null else _sel + 1


## Krąg otwarty w kroku 2 układu d (0 = tablica Kręgów); układy a/b/c pokazują zawsze Krąg I.
func circle() -> int:
	return _orders.circle if _orders != null else 1


## Teczka Kręgu `n` w układzie d (sonda).
func case_target(n: int) -> Control:
	return _orders.case_card(n) if _orders != null else null


func is_locked(n: int) -> bool:
	return _locked.has(n)


## Element do kliknięcia poziomu `n` (sonda: najechanie / klik).
func target(n: int) -> Control:
	match layout:
		"d":
			return _orders.form(n)
		"b":
			return _gates.spot(n - 1)
		"c":
			return _lift.stop(n - 1)
		_:
			return _stones.tiles()[n - 1]


## Wybiera poziom o indeksie `i` (0..2): wskaźnik od razu, nastrój tła i treść tabliczki płynnie.
func pick(i: int) -> void:
	if _orders != null:
		_orders.pick(i + 1)
		return
	i = clampi(i, 0, LEVELS.size() - 1)
	if i == _sel:
		return
	_sel = i
	if _stones != null:
		_stones.select(i)
	if _gates != null:
		_gates.select(i)
	if _lift != null:
		_lift.select(i)
	_apply_mood(true)
	_swap_content()


# --- tło: ilustracja + mapy światła ---

func _build_stage() -> void:
	_stage = Control.new()
	_stage.name = "Stage"
	_stage.size = Vector2(1920, 1080)
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_stage)
	_stage.add_child(_art_rect(&"level_select_bg"))
	for n in LEVELS.size():
		var g := _art_rect(StringName("level_select_glow_%d" % (n + 1)))
		var m := CanvasItemMaterial.new()
		m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		g.material = m
		g.modulate.a = 0.0
		_stage.add_child(g)
		_glows.append(g)
	_dim = ColorRect.new()
	_dim.color = Color(Pal.INK, 0.0)
	_dim.size = Vector2(1920, 1080)
	_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.add_child(_dim)


func _art_rect(id: StringName) -> TextureRect:
	var r := TextureRect.new()
	r.texture = UiAssets.texture(id, Vector2i(1920, 1080))
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.size = Vector2(1920, 1080)
	r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


## Nastrój: światło wybranej bramy (zablokowanej – ledwie zarys) i przyciemnienie tła zablokowanego poziomu.
func _apply_mood(animate: bool) -> void:
	var lock := is_locked(level())
	if _mood_tw != null:
		_mood_tw.kill()
	var d := MOOD_S if animate and not Settings.reduce_motion else 0.0
	if d <= 0.0:
		for n in _glows.size():
			_glows[n].modulate.a = _glow_target(n, lock)
		_dim.color.a = LOCKED_DIM if lock else 0.0
		return
	_mood_tw = create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	for n in _glows.size():
		_mood_tw.tween_property(_glows[n], "modulate:a", _glow_target(n, lock), d)
	_mood_tw.tween_property(_dim, "color:a", LOCKED_DIM if lock else 0.0, d)


func _glow_target(n: int, lock: bool) -> float:
	if n != _sel:
		return 0.0
	return LOCKED_GLOW if lock else 1.0


# --- wybór: kamienie / bramy / winda ---

func _items() -> Array:
	var items: Array = []
	for lv: Dictionary in LEVELS:
		var n := int(lv["n"])
		items.append({"id": str(n), "unlocked": not is_locked(n), "n": n})
	return items


func _build_stones() -> void:
	_stones = CharStoneRow.new()
	_stones.name = "Stones"
	_stones.glyph_prefix = "level_glyph_"
	_stones.locked_glyph = &"level_glyph_locked"
	add_child(_stones)
	_stones.set_items(_items(), _sel)
	_stones.position = Vector2(roundf((1920.0 - _stones.size.x) * 0.5),
		1080.0 - STONES_BOTTOM - CharStoneRow.row_height())
	_stones.picked.connect(pick)
	ScreenFit.mark(_stones, &"center", &"end")


func _build_gates() -> void:
	_gates = LevelGateSpots.new()
	_gates.name = "Gates"
	var geo: Variant = JSON.parse_string(FileAccess.get_file_as_string(GEO_PATH))
	var rects: Array = (geo as Dictionary).get("gates", []) if geo is Dictionary else []
	_stage.add_child(_gates)
	_gates.set_items(_items(), rects, _sel, _names())
	_gates.picked.connect(pick)


func _build_lift() -> void:
	_lift = LevelLift.new()
	_lift.name = "Lift"
	add_child(_lift)
	_lift.set_items(_items(), _sel, _names())
	_lift.position = Vector2(1920 - MARGIN - _lift.size.x, 112)
	_lift.picked.connect(pick)
	ScreenFit.mark(_lift, &"end", &"start")


func _names() -> Array[String]:
	var out: Array[String] = []
	for lv: Dictionary in LEVELS:
		out.append(tr("UI_LEVEL_%d_NAME" % int(lv["n"])))
	return out


# --- przyciski ---

func _build_buttons() -> void:
	_begin_btn = PlaqueButton.make("", BEGIN_SIZE, true)
	_begin_btn.name = "Begin"
	_begin_btn.focus_mode = Control.FOCUS_NONE
	_begin_btn.pressed.connect(_begin)
	ScreenFit.mark(_begin_btn, &"end", &"end")
	add_child(_begin_btn)
	_back_btn = PlaqueButton.make(tr("UI_BACK"), BACK_SIZE)
	_back_btn.name = "Back"
	_back_btn.seal = false
	_back_btn.focus_mode = Control.FOCUS_NONE
	_back_btn.pressed.connect(func() -> void: back_pressed.emit())
	_back_btn.size = _back_btn.get_combined_minimum_size().max(BACK_SIZE)
	_back_btn.position = Vector2(MARGIN, 1080 - MARGIN - _back_btn.size.y)
	ScreenFit.mark(_back_btn, &"start", &"end")
	add_child(_back_btn)


func _fill_begin() -> void:
	var on := not is_locked(level())
	_begin_btn.text = tr("UI_LEVEL_BEGIN") if on else tr("UI_LOCKED")
	_begin_btn.disabled = not on
	_begin_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if on else Control.CURSOR_ARROW
	_begin_btn.size = _begin_btn.get_combined_minimum_size().max(BEGIN_SIZE)
	_begin_btn.position = Vector2(1920 - MARGIN, 1080 - MARGIN) - _begin_btn.size


func _begin() -> void:
	if not is_locked(level()):
		chosen.emit(level())  # makieta – bez GameAPI


func _input(event: InputEvent) -> void:
	if _orders != null or not is_visible_in_tree() or event.is_echo() or not event.is_pressed():
		return
	var k := event as InputEventKey
	if k == null:
		return
	match k.keycode:
		KEY_LEFT, KEY_UP, KEY_A, KEY_W:
			pick(_sel - 1)
		KEY_RIGHT, KEY_DOWN, KEY_D, KEY_S:
			pick(_sel + 1)
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			_begin()
		KEY_ESCAPE:
			back_pressed.emit()
		_:
			return
	get_viewport().set_input_as_handled()


# --- tabliczka ---

func _build_info() -> void:
	_info = PanelContainer.new()
	_info.name = "Info"
	_info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.anti_aliasing = false
	sb.bg_color = Color(Pal.VOID, INFO_A)
	sb.border_color = Pal.INK
	sb.set_border_width_all(3)
	sb.set_content_margin_all(INFO_PAD)
	_info.add_theme_stylebox_override(&"panel", sb)
	_info.position = INFO_POS
	_info.custom_minimum_size = Vector2(INFO_W, 0)
	_body = UiBits.vbox(0)
	_body.custom_minimum_size = Vector2(INFO_W - 2 * INFO_PAD, 0)
	_info.add_child(_body)
	ScreenFit.mark(_info, &"start", &"start")
	add_child(_info)


## Treść tabliczki znika i wraca (SWAP_S); podmiana w połowie. „Ogranicz ruch” – od razu.
func _swap_content() -> void:
	if _swap_tw != null:
		_swap_tw.kill()
	if Settings.reduce_motion:
		_info.modulate.a = 1.0
		_fill()
		return
	_swap_tw = create_tween()
	_swap_tw.tween_property(_info, "modulate:a", 0.0, SWAP_S * 0.5)
	_swap_tw.tween_callback(_fill)
	_swap_tw.tween_property(_info, "modulate:a", 1.0, SWAP_S * 0.5)


func _fill() -> void:
	UiBits.clear(_body)
	var lv: Dictionary = LEVELS[_sel]
	var n := int(lv["n"])
	var lock := is_locked(n)
	_body.add_child(_silk("%s · %s" % [tr("UI_LEVEL_WORK_ORDER"), "%03d-%d" % [1, n]], 16, Pal.FLESH))
	_body.add_child(_gap(8))
	var head := UiBits.hbox(16)
	head.alignment = BoxContainer.ALIGNMENT_BEGIN
	var name_l := _silk("???" if lock else tr("UI_LEVEL_%d_NAME" % n), 32, Pal.BONE, true)
	name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(name_l)
	head.add_child(_marks(n, lock))
	_body.add_child(head)
	_body.add_child(_gap(8))
	_body.add_child(_text(tr("UI_LEVEL_LOCKED_DESC") if lock else tr("UI_LEVEL_%d_DESC" % n), Pal.BONE_SHADE))
	_body.add_child(_gap(16))
	_body.add_child(_rule())
	_body.add_child(_gap(14))
	if lock:
		_fill_locked(n)
	else:
		_fill_mods(lv)
	_body.add_child(_gap(16))
	_body.add_child(_rule())
	_body.add_child(_gap(14))
	_body.add_child(_pay_row(lv, lock))
	_info.reset_size()
	_fill_begin()


## Co się zmienia (liczbami): dług demona, tempo piasku, Potępieni na falę. Pasek `scab` – trudniej niż poziom 1.
func _fill_mods(lv: Dictionary) -> void:
	var base: Dictionary = LEVELS[0]
	var rows: Array = [
		[str(int(lv["due"])), "UI_LEVEL_DUE", int(lv["due"]) > int(base["due"])],
		["×%s" % DB.whole_num(float(lv["sand"])), "UI_LEVEL_SAND", float(lv["sand"]) > float(base["sand"])],
		["+%d" % int(lv["wave"]), "UI_LEVEL_WAVE", int(lv["wave"]) > int(base["wave"])],
	]
	for k in rows.size():
		if k > 0:
			_body.add_child(_gap(10))
		var r: Array = rows[k]
		_body.add_child(_mod_row(bool(r[2]), str(r[0]), tr(str(r[1]) + "_LBL"), tr(str(r[1]) + "_SUB")))


func _fill_locked(n: int) -> void:
	_body.add_child(_silk(tr("UI_UNLOCK"), 16, Pal.FLESH))
	_body.add_child(_gap(8))
	var prev := tr("UI_LEVEL_%d_NAME" % (n - 1)) if n > 1 else "?"
	_body.add_child(_silk(tr("UI_LEVEL_UNLOCK_FMT").format({"level": prev}), 24, Pal.BONE_SHADE, true))


## Wypłata (mnożnik Blizn) i pieczątka Undevil Inc. po prawej.
func _pay_row(lv: Dictionary, lock: bool) -> Control:
	var row := UiBits.hbox(12)
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	var col := UiBits.vbox(6)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(_silk(tr("UI_LEVEL_PAY"), 16, Pal.FLESH))
	var pay: String = "?" if lock else str(DB.whole_num(float(lv["pay"])))
	col.add_child(_silk(tr("UI_LEVEL_PAY_FMT").format({"m": pay}), 32, Pal.BONE, true))
	row.add_child(col)
	row.add_child(_stamp())
	return row


## Pieczątka firmy (ROBOCZA – logo niewybrane): podwójna ramka `scab`, napis 16 `flesh`, numer druku `flesh-dark`.
func _stamp() -> Control:
	var s := Control.new()
	s.custom_minimum_size = STAMP_SIZE
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.draw.connect(func() -> void:
		var r := Rect2(Vector2.ZERO, STAMP_SIZE)
		s.draw_rect(r.grow(-1.5), Pal.SCAB, false, 3.0)
		s.draw_rect(r.grow(-6.5), Pal.SCAB, false, 1.0))
	for k in 2:
		var l := _silk(tr("UI_LEVEL_STAMP") if k == 0 else tr("UI_LEVEL_STAMP_SUB"), 16,
			Pal.FLESH if k == 0 else Pal.FLESH_DARK)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.position = Vector2(0, 14 + k * 22)
		l.size = Vector2(STAMP_SIZE.x, 20)
		s.add_child(l)
	return s


## Znaki trudności obok nazwy: `n` kwadratów 16 (`bone`; zablokowany – obrys `flesh-dark`).
func _marks(n: int, lock: bool) -> Control:
	var m := Control.new()
	m.custom_minimum_size = Vector2(3 * 22 - 6, 16)
	m.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.draw.connect(func() -> void:
		for k in 3:
			var r := Rect2(Vector2(k * 22, 0), Vector2(16, 16))
			m.draw_rect(Rect2(r.position + Vector2(2, 2), r.size), Pal.INK)
			if k < n and not lock:
				m.draw_rect(r, Pal.SCAB if n == 3 else Pal.BONE_SHADE)
			m.draw_rect(r.grow(-1), Pal.FLESH_DARK if lock or k >= n else Pal.INK, false, 2.0))
	return m


func _mod_row(harder: bool, val: String, lbl: String, sub: String) -> Control:
	var row := UiBits.hbox(0)
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	var stripe := ColorRect.new()
	stripe.color = Pal.SCAB if harder else Pal.FLESH_DARK
	stripe.custom_minimum_size = Vector2(5, 32)
	stripe.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	stripe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(stripe)
	row.add_child(_hgap(15))
	var v := _silk(val, 32, Pal.BONE, true)
	v.custom_minimum_size = Vector2(140, 0)
	row.add_child(v)
	row.add_child(_hgap(16))
	var col := UiBits.vbox(0)
	col.add_child(_silk(lbl, 16, Pal.BONE_SHADE))
	var s := UiBits.label(sub, &"LabelBody", Pal.FLESH)
	s.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	col.add_child(s)
	row.add_child(col)
	return row


func _silk(text: String, size: int, col: Color, shadow := false) -> Label:
	var l := UiBits.label(text, &"LabelPlaque", col)
	l.add_theme_font_size_override(&"font_size", size)
	l.uppercase = true
	l.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	if shadow:
		CharBits.text_shadow(l, Pal.INK, 3)
	return l


func _text(text: String, col: Color) -> Label:
	var l := UiBits.label(text, &"LabelBody", col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	l.custom_minimum_size = Vector2(INFO_W - 2 * INFO_PAD, 0)
	return l


func _rule() -> Control:
	var r := ColorRect.new()
	r.color = Pal.PANEL
	r.custom_minimum_size = Vector2(0, 2)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


func _gap(h: int) -> Control:
	var g := Control.new()
	g.custom_minimum_size = Vector2(0, h)
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return g


func _hgap(w: int) -> Control:
	var g := Control.new()
	g.custom_minimum_size = Vector2(w, 0)
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return g
