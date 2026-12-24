# GearSheet – druk „Wykaz wyposażenia” (WYKAZ W-1) na środku ekranu: lista posiadanych przedmiotów (GearItems) –
# ikona, nazwa, działanie, dopisek „na to piętro” / „do końca zlecenia”, sztuki. Najechanie na wiersz – dymek. Druk
# niczego nie zmienia. Zamyka: klik w tło, X w rogu druku, Esc, a także inny ekran, wybór w automacie i koniec życia.
# Rozgrywka pod spodem widoczna i przyciemniona; ekran jest od razu, bez malowania tła. Druk NIE zatrzymuje
# czasu (decyzja autora): piasek leci także podczas czytania wykazu.
# Papier: `form_gear` / `form_gear_tall` (art/v3/gen_gear_list.py).
class_name GearSheet
extends Control

signal closed

const Z := 60  # nad wszystkim w Piwnicy (automat w panelu ma własne z_index)
const W := 880.0
const PAPERS := [[&"form_gear", 720.0], [&"form_gear_tall", 1000.0]]  # [grafika, wysokość]
const HEAD := Rect2(36, 31, 814, 24)
const TITLE := Rect2(36, 84, 814, 48)
const TITLE_PX := 46
const ROWS := Vector2(150, 40)  # od góry, margines dolny
const PITCH := 88.0
const PITCH_MIN := 46.0  # więcej pozycji – ciaśniej
const BIG := 66.0  # od tej wysokości wiersza pełne litery
const X := Rect2(852, -34, 64, 64)  # „×” zamknięcia na prawym górnym rogu papieru, lekko poza nim
const SHADOW := Vector2(8, 10)
const SHADOW_A := 0.6
const DIM_A := 0.72
const OPEN_S := 0.16
const DROP := 36.0
const TIP_W := 380.0

var close_button: CloseX
var rows: Array[Row] = []
var _dim: ColorRect
var _sheet: Control
var _tip: PanelContainer
var _t := 0.0
var _h := 720.0


func _init() -> void:
	name = "GearSheet"
	z_index = Z
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP


func _ready() -> void:
	_dim = LevelPaper.rect(Rect2(), Color(Pal.VOID, DIM_A))
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_dim)
	_build(GearItems.list())
	resized.connect(_place)
	for sig: Signal in [EventBus.screen_opened, EventBus.life_started, EventBus.life_ended, EventBus.menu_opened]:
		sig.connect(func(_p: Dictionary) -> void: close())
	AudioHub.play("papyrus_unroll")
	_t = 1.0 if Settings.reduce_motion else 0.0
	_place()


func close() -> void:
	if is_queued_for_deletion():
		return
	AudioHub.play("ui_back")
	queue_free()
	closed.emit()


# --- budowa ---------------------------------------------------------------------------------------------------------

func _build(items: Array[Dictionary]) -> void:
	var paper: Array = PAPERS[0]
	if items.size() * PITCH > float(paper[1]) - ROWS.x - ROWS.y:
		paper = PAPERS[1]
	_h = float(paper[1])
	_sheet = Control.new()
	_sheet.name = "Sheet"
	_sheet.size = Vector2(W, _h)
	_sheet.mouse_filter = Control.MOUSE_FILTER_STOP  # klik w papier nie zamyka
	add_child(_sheet)
	var tex := UiAssets.texture(paper[0], Vector2i(_sheet.size))
	var shade := LevelPaper.art(tex, Rect2(SHADOW, _sheet.size))
	shade.self_modulate = Color(Pal.VOID, SHADOW_A)
	_sheet.add_child(shade)
	_sheet.add_child(LevelPaper.art(tex, Rect2(Vector2.ZERO, _sheet.size)))
	_band(tr("UI_FORM_COMPANY"), HORIZONTAL_ALIGNMENT_LEFT)
	_band(tr("UI_GEAR_NO"), HORIZONTAL_ALIGNMENT_RIGHT)
	text(_sheet, tr("UI_GEAR_TITLE"), TITLE_PX, Pal.INK, TITLE)
	if items.is_empty():
		_build_empty()
	var pitch := PITCH
	if not items.is_empty():
		pitch = clampf(floorf((_h - ROWS.x - ROWS.y) / items.size()), PITCH_MIN, PITCH)
	for i in items.size():
		var r := Row.new(items[i], Rect2(TITLE.position.x, ROWS.x + i * pitch, TITLE.size.x, pitch))
		r.mouse_entered.connect(point.bind(i))
		r.mouse_exited.connect(point.bind(-1))
		_sheet.add_child(r)
		rows.append(r)
	close_button = CloseX.new(X)
	close_button.pressed.connect(close)
	_sheet.add_child(close_button)


func _band(s: String, align: HorizontalAlignment) -> void:
	var l := LevelPaper.ink(s, 16, Pal.BONE, HEAD, align)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_sheet.add_child(l)


func _build_empty() -> void:
	var mid := ROWS.x + (_h - ROWS.x - ROWS.y) * 0.5
	var a := text(_sheet, tr("UI_GEAR_EMPTY"), 32, Pal.BLOOD, Rect2(TITLE.position.x, mid - 60, TITLE.size.x, 48), true)
	var b := text(_sheet, tr("UI_GEAR_EMPTY_DESC"), 24, Pal.SCAB_DEEP, Rect2(TITLE.position.x, mid, TITLE.size.x, 40))
	a.name = "Empty"
	for l: Label in [a, b]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


## Pismo maszynowe w polu `r`, w pionie na środku.
static func text(to: Control, s: String, px: int, col: Color, r: Rect2, bold := false, wrap := false) -> Label:
	var l := LevelPaper.body(s, col, r) if wrap else LevelPaper.ink(s, px, col, r)
	DocFont.apply(l, px, bold)
	l.uppercase = false
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	to.add_child(l)
	return l


# --- ruch i dymek ---------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if PanelTabs.blocked() != "":  # wybór w automacie ma pierwszeństwo
		close()
	elif _t < 1.0:
		_t = minf(1.0, _t + delta / OPEN_S)
		_place()


func _place() -> void:
	var e := 1.0 - pow(1.0 - _t, 3.0)
	_dim.color.a = DIM_A * e
	_sheet.modulate.a = e
	_sheet.position = ((size - _sheet.size) * 0.5 - Vector2(0, DROP * (1.0 - e))).round()


## Dymek wiersza `i` (-1 – żaden).
func point(i: int) -> void:
	if _tip != null:
		_tip.queue_free()
		_tip = null
	for k in rows.size():
		rows[k].lit = k == i
	if i < 0:
		return
	_tip = GearItems.tip(rows[i].item, TIP_W)
	add_child(_tip)
	_tip.reset_size()
	var r := Rect2(_sheet.position + rows[i].position, rows[i].size)
	_tip.position = Vector2(_sheet.position.x + W + UiTip.GAP * 2.0, r.get_center().y - _tip.size.y * 0.5).round()
	_tip.position.y = clampf(_tip.position.y, UiTip.EDGE, size.y - _tip.size.y - UiTip.EDGE)


# --- wejście --------------------------------------------------------------------------------------------------------

func _gui_input(e: InputEvent) -> void:
	var mb := e as InputEventMouseButton
	if mb != null and mb.pressed:
		accept_event()
		if mb.button_index == MOUSE_BUTTON_LEFT or mb.button_index == MOUSE_BUTTON_RIGHT:
			close()


func _input(e: InputEvent) -> void:
	var k := e as InputEventKey
	if e.is_action_pressed(&"ui_cancel") and not e.is_echo():
		get_viewport().set_input_as_handled()
		close()
	elif k != null and k.keycode == KEY_SPACE:  # Spacja nie pociąga wajchy pod drukiem
		get_viewport().set_input_as_handled()


## Wiersz wykazu: ikona na ciemnym kwadracie, nazwa, opis z dopiskiem, sztuki; pod spodem linijka.
class Row:
	extends Control

	var item: Dictionary
	var lit := false:
		set(v):
			lit = v
			queue_redraw()

	func _init(it: Dictionary, r: Rect2) -> void:
		item = it
		name = "Row_%s" % str(it["id"])
		position = r.position
		size = r.size
		mouse_filter = Control.MOUSE_FILTER_STOP

	func _ready() -> void:
		var big := size.y >= GearSheet.BIG
		var slot := size.y - (14.0 if big else 6.0)
		var box := Rect2(4, (size.y - slot) * 0.5, slot, slot)
		add_child(LevelPaper.rect(box, Pal.VOID))
		add_child(GearItems.icon(StringName(str(item["icon_id"])), box.grow(-4)))
		var x := box.end.x + 14.0
		var name_w := 232.0
		GearSheet.text(self, str(item["name"]), 24 if big else 19, Pal.INK, Rect2(x, 0, name_w, size.y), true, true)
		x += name_w + 12.0
		var w := size.x - x - 62.0
		var scope := GearItems.scope_text(item)
		var foot := (24.0 if big else 0.0) if scope != "" else 0.0
		var d := GearSheet.text(self, str(item["desc"]), 21 if big else 17, Pal.SCAB_DEEP,
			Rect2(x, 2, w, size.y - 4.0 - foot), false, true)
		d.add_theme_constant_override(&"line_spacing", -2)
		if foot > 0.0:
			GearSheet.text(self, scope, 18, Pal.BLOOD, Rect2(x, size.y - 4.0 - foot, w, foot))
		if int(item["count"]) > 1:
			var c := GearSheet.text(self, "×%d" % int(item["count"]), 26 if big else 20, Pal.INK,
				Rect2(size.x - 66, 0, 60, size.y), true)
			c.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

	func _draw() -> void:
		if lit:
			draw_rect(Rect2(0, 1, size.x, size.y - 2), Color(Pal.FLESH, 0.35))
		draw_rect(Rect2(0, size.y - 1, size.x, 1), Color(Pal.SCAB, 0.5))


## Zamknięcie: sam czerwony „×” w stylu mnożnika serii na automacie (ReelHotView: te same glify, barwy, poświata
## i przechył), na rogu papieru; najechany rośnie i się rozjaśnia, wciśnięty lekko przysiada.
class CloseX:
	extends Button

	const GLYPH := "×"
	const RED: Array[float] = [0.95, 0.80]  # czerwień lica: spoczynek, najechany
	const GLOW: Array[float] = [0.35, 0.80]
	const HOT := 0.22  # rozżarzenie najechanego
	const GROW: Array[float] = [1.0, 1.16]
	const PRESS := 0.92
	const FADE_S := 0.10
	const NUDGE := Vector2(-6, 0)  # środek znaku w wierszu glifów → środek przycisku

	var _word: ReelWinFxText
	var _k := 0.0

	func _init(r: Rect2) -> void:
		name = "Close"
		position = r.position
		size = r.size
		flat = true
		focus_mode = Control.FOCUS_NONE
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		for st: StringName in [&"normal", &"hover", &"pressed", &"focus", &"disabled", &"hover_pressed"]:
			add_theme_stylebox_override(st, StyleBoxEmpty.new())

	func _ready() -> void:
		_word = ReelWinFxText.new()
		_word.colors(Pal.BONE, Pal.BONE_SHADE, Pal.BLOOD, Pal.BLOOD, Pal.ALARM)
		_word.position = size * 0.5
		_word.rotation = ReelHotView.TILT
		add_child(_word)
		ReelHotView._set_text(_word, GLYPH)
		_pose()

	func _process(delta: float) -> void:
		var to := 1.0 if is_hovered() else 0.0
		_k = to if Settings.reduce_motion else move_toward(_k, to, delta / FADE_S)
		_pose()

	func _pose() -> void:
		var sc := lerpf(GROW[0], GROW[1], _k) * (PRESS if get_draw_mode() == DRAW_PRESSED else 1.0)
		_word.main_scale = sc
		_word.main_off = NUDGE * sc
		_word.tint(Pal.ALARM, lerpf(RED[0], RED[1], _k))
		_word.look(HOT * _k, -1.0, lerpf(GLOW[0], GLOW[1], _k))
		_word.place_now()
