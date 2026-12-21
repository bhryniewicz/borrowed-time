# LevelEnterStamp – wejście do poziomu (21.12.2026, życzenie autora): ekran ciemnieje, wjeżdża kartka zlecenia
# Undevil Inc., stempel spada i UDERZA (zatrzymanie HIT_STOP, wstrząs, rozbryzg tuszu), odcisk zostaje, chwila
# pauzy i pełna czerń (~1,75 s) → `finished`. Wołający podmienia scenę pod czernią i woła `reveal()`.
# Samodzielna nakładka (CanvasLayer) – dodaj do węzła, który przeżyje podmianę sceny (np. get_tree().root).
#
# API:  var s := LevelEnterStamp.new(); root.add_child(s)
#       s.play("UI_LEVEL_1_NAME", "UI_LEVEL_CIRCLE_TITLE")   # klucze tłumaczeń albo gotowy tekst
#       await s.finished; …podmiana sceny…; s.reveal()       # po rozjaśnieniu `revealed` i queue_free()
# Dźwięk: hak `stamp_hit` (chwila uderzenia) – komponent sam niczego nie gra.
# „Ogranicz ruch”: bez stempla, wstrząsu i kropel – odcisk pojawia się od razu; zostają tylko przyciemnienia.
# Grafika robocza: art/v3/gen_undevil_stamp.py (do podmiany po wyborze logo). Bez GameAPI.
class_name LevelEnterStamp
extends CanvasLayer

signal stamp_hit
signal finished
signal revealed

const LAYER := 120
const CARD := Vector2(880, 600)
const STAMP_C := Vector2(622, 366)  # środek odcisku na kartce
const STAMP_S := 0.86
const STAMP_ROT := -8.0
const TOOL_S := 1.3
const TOOL_DY := 60.0               # stopa stempla poniżej środka odcisku (widok lekko z góry)
const DIM_A := 0.78
# oś czasu (s)
const CARD_S := 0.24
const FALL_AT := 0.42
const HIT_AT := 0.62
const HIT_STOP := 0.08
const LIFT_S := 0.2
const REST_S := 0.4
const BLACK_S := 0.42
const REVEAL_S := 0.5
const FALL_SCALE := 3.4
const FALL_DY := 620.0
const SHAKE: Array[Vector2] = [Vector2(0, 12), Vector2(-8, -7), Vector2(6, 5), Vector2(-4, 3), Vector2(2, -2),
	Vector2(-1, 1)]
const SHAKE_STEP := 0.028
const DROPS := 26
const DROP_LIFE := 0.42
const DROP_GRAV := 2600.0

var _root: Control
var _dim: ColorRect
var _card: Control
var _imprint: TextureRect
var _splat: TextureRect
var _tool: TextureRect
var _fx: Control
var _black: ColorRect
var _t := 0.0
var _mode := &""  # play / black / reveal
var _hit := false
var _drops: Array = []  # [pozycja startu, prędkość, bok, kolor]


func _init() -> void:
	name = "LevelEnterStamp"
	layer = LAYER
	visible = false
	set_process(false)


## `level_name`, `circle_name` – klucze tłumaczeń albo gotowy tekst.
func play(level_name: String, circle_name: String) -> void:
	_build(tr(level_name), tr(circle_name))
	_t = 0.0
	_hit = false
	_mode = &"play"
	visible = true
	set_process(true)
	_apply_play()


## Rozjaśnia z czerni i usuwa nakładkę (sygnał `revealed`).
func reveal() -> void:
	if _root == null or _mode == &"reveal":
		return
	_dim.visible = false
	_card.visible = false
	_black.color.a = 1.0
	_t = 0.0
	_mode = &"reveal"
	set_process(true)


## Łączny czas od `play()` do pełnej czerni.
static func total_s() -> float:
	return HIT_AT + HIT_STOP + LIFT_S + REST_S + BLACK_S


# --- budowa ---

func _build(level_name: String, circle_name: String) -> void:
	if _root != null:
		_root.queue_free()
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)
	_dim = _full(Color(Pal.INK, 0.0))
	_card = Control.new()
	_card.name = "Card"
	_card.size = CARD
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_card)
	_card.add_child(_art(&"undevil_work_order", CARD))
	_build_text(level_name, circle_name)
	var ink := Vector2(480, 480) * STAMP_S
	_splat = _art(&"undevil_stamp_splat", Vector2(640, 640) * STAMP_S)
	_splat.position = STAMP_C - _splat.size * 0.5
	_imprint = _art(&"undevil_stamp", ink)
	_imprint.position = STAMP_C - ink * 0.5
	_imprint.pivot_offset = ink * 0.5
	_imprint.rotation_degrees = STAMP_ROT
	_fx = Control.new()
	_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fx.draw.connect(_draw_fx)
	_tool = _art(&"undevil_stamp_tool", Vector2(320, 440))
	_tool.pivot_offset = Vector2(160, 416)
	for n: CanvasItem in [_splat, _imprint, _fx, _tool]:
		_card.add_child(n)
	_splat.visible = false
	_imprint.visible = false
	_tool.visible = false
	_black = _full(Color(Pal.INK, 0.0))
	_roll_drops()


func _full(col: Color) -> ColorRect:
	var c := ColorRect.new()
	c.color = col
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(c)
	return c


func _art(id: StringName, px: Vector2) -> TextureRect:
	var r := TextureRect.new()
	r.texture = UiAssets.texture(id, Vector2i(px))
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.size = px
	r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


func _build_text(level_name: String, circle_name: String) -> void:
	var col := UiBits.vbox(0)
	col.position = Vector2(56, 44)
	col.custom_minimum_size = Vector2(CARD.x - 112, 0)
	_card.add_child(col)
	col.add_child(_line(tr("UI_STAMP_ORDER"), 32, Pal.VOID))
	col.add_child(_gap(14))
	var rule := ColorRect.new()
	rule.color = Pal.SCAB
	rule.custom_minimum_size = Vector2(0, 4)
	col.add_child(rule)
	for row: Array in [["UI_STAMP_PLACE", circle_name, 24], ["UI_STAMP_JOB", level_name, 48]]:
		col.add_child(_gap(30))
		col.add_child(_line(tr(row[0]), 16, Pal.SCAB))
		col.add_child(_gap(4))
		col.add_child(_line(row[1], row[2], Pal.VOID))
	var note := UiBits.label(tr("UI_STAMP_NOTE"), &"LabelBody", Pal.PANEL)
	note.position = Vector2(56, CARD.y - 124)
	note.size = Vector2(300, 84)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_card.add_child(note)


func _line(text: String, px: int, col: Color) -> Label:
	var l := UiBits.label(text, &"LabelPlaque", col)
	l.add_theme_font_size_override(&"font_size", px)
	l.add_theme_constant_override(&"shadow_offset_x", 0)
	l.add_theme_constant_override(&"shadow_offset_y", 0)
	l.add_theme_color_override(&"font_shadow_color", Color(Pal.INK, 0.0))
	l.uppercase = true
	return l


func _gap(h: int) -> Control:
	var g := Control.new()
	g.custom_minimum_size = Vector2(0, h)
	return g


## Krople: stały układ (indeksy, bez losowania – tylko wygląd).
func _roll_drops() -> void:
	_drops.clear()
	for i in DROPS:
		var a := TAU * (float(i) * 0.618 + 0.07)
		var v := 620.0 + float((i * 37) % 11) * 78.0
		var dir := Vector2(cos(a), sin(a) * 0.7)
		_drops.append([STAMP_C + dir * 170.0, dir * v + Vector2(0, -420), 4.0 + float((i * 5) % 4) * 3.0,
			Pal.SCAB if i % 3 == 0 else Pal.BLOOD])


# --- oś czasu ---

func _process(delta: float) -> void:
	_t += delta
	match _mode:
		&"play":
			_apply_play()
		&"black":
			# klatka pełnej czerni jest już na ekranie – można podmieniać scenę
			_mode = &""
			set_process(false)
			finished.emit()
		&"reveal":
			_black.color.a = 1.0 - clampf(_t / REVEAL_S, 0.0, 1.0)
			if _t >= REVEAL_S:
				set_process(false)
				revealed.emit()
				queue_free()


func _apply_play() -> void:
	var calm := Settings.reduce_motion
	var k := clampf(_t / CARD_S, 0.0, 1.0)
	var out := 1.0 - pow(1.0 - k, 3.0)
	_dim.color.a = DIM_A * k
	_card.modulate.a = k
	var base := ((_root.get_viewport_rect().size - CARD) * 0.5).round()
	_card.position = base + (Vector2.ZERO if calm else Vector2(0, roundf(120.0 * (1.0 - out))) + _shake())
	if not _hit and _t >= HIT_AT:
		_hit = true
		_splat.visible = true
		stamp_hit.emit()
	# odcisk widać dopiero, gdy stempel się podnosi
	_imprint.visible = _t >= HIT_AT + (0.0 if calm else HIT_STOP)
	if not calm:
		_apply_tool()
		_fx.queue_redraw()
	var b := clampf((_t - (total_s() - BLACK_S)) / BLACK_S, 0.0, 1.0)
	_black.color.a = b
	if b >= 1.0:
		_mode = &"black"


## Stempel: spada z dużej skali (przyspieszając), stoi HIT_STOP, odskakuje w górę odsłaniając odcisk.
func _apply_tool() -> void:
	var up_at := HIT_AT + HIT_STOP
	_tool.visible = _t >= FALL_AT and _t < up_at + LIFT_S
	if not _tool.visible:
		return
	var foot := STAMP_C + Vector2(0, TOOL_DY)
	var s := TOOL_S
	var dy := 0.0
	var a := 1.0
	if _t < HIT_AT:
		var f := pow((_t - FALL_AT) / (HIT_AT - FALL_AT), 2.4)
		s = lerpf(FALL_SCALE, TOOL_S, f)
		dy = -FALL_DY * (1.0 - f)
		a = clampf((_t - FALL_AT) / 0.05, 0.0, 1.0)
	elif _t >= up_at:
		var u := (_t - up_at) / LIFT_S
		s = lerpf(TOOL_S, TOOL_S * 1.5, u * u)
		dy = -FALL_DY * 1.15 * u * u
		a = 1.0 - smoothstep(0.55, 1.0, u)
	_tool.scale = Vector2(s, s)
	_tool.position = foot + Vector2(0, dy) - _tool.pivot_offset
	_tool.modulate.a = a


## Wstrząs dopiero po zatrzymaniu klatki.
func _shake() -> Vector2:
	var i := int((_t - HIT_AT - HIT_STOP) / SHAKE_STEP)
	if _t < HIT_AT:
		return Vector2.ZERO
	return SHAKE[i] if _t >= HIT_AT + HIT_STOP and i < SHAKE.size() else Vector2.ZERO


## Cień stempla na kartce przed uderzeniem i lecące krople tuszu po nim.
func _draw_fx() -> void:
	if _t >= FALL_AT and _t < HIT_AT:
		var f := pow((_t - FALL_AT) / (HIT_AT - FALL_AT), 2.4)
		_fx.draw_set_transform(STAMP_C + Vector2(0, 30), 0.0, Vector2(1.0, 0.8))
		_fx.draw_circle(Vector2.ZERO, lerpf(300.0, 200.0, f), Color(Pal.INK, 0.35 * f))
		_fx.draw_set_transform(Vector2.ZERO)
	var d := _t - HIT_AT - HIT_STOP
	if d < 0.0 or d > DROP_LIFE:
		return
	for q: Array in _drops:
		var p: Vector2 = q[0] + q[1] * d + Vector2(0, DROP_GRAV * 0.5 * d * d)
		var side := roundf(float(q[2]) * (1.0 - d / DROP_LIFE * 0.6))
		_fx.draw_rect(Rect2((p - Vector2(side, side) * 0.5).round(), Vector2(side, side)), q[3])
