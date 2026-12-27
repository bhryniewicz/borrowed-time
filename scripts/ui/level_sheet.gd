# LevelSheet – jeden druk poziomu trudności w oknie wyboru (LevelModal): papier `form_level_<n>`
# (art/v3/gen_level_forms.py), pasek firmy, nazwa, trzy liczby (życie stworów, czas piętra, Udziały) i pole stempla.
# Wybrany ma odcisk firmy; `hit()` podbija go stemplem (czasy SurvivorForm). Niewybrane są lekko przygaszone, wskazane –
# pełne światło i gruba ramka pola. Zamknięty dla postaci: w polu stempla kłódka i powód, papier zawsze przygaszony,
# klik – odmowa. Dane z StartFlow.difficulties(postać), nic nie liczy.
extends Control

signal picked

const SIZE := Vector2(440, 560)
const HEAD := Rect2(36, 31, 372, 24)
const NAME := Rect2(36, 70, 372, 60)
const ROW_X := 36.0
const ROW_W := 372.0
const ROW_Y := 138.0
const ROW_H := 54.0
const FIELD := Rect2(36, 334, 372, 186)  # gen_level_forms.py: FIELD
const NAME_PX := 44
const NAME_MIN_PX := 26
const LABEL_PX := 25
const NUM_PX := 36
const NUM_W := 130.0
const HINT_PX := 26
const SHADOW := Vector2(8, 10)
const SHADOW_A := 0.6
const DIM := 0.3  # przygaszenie niewybranego druku
const STAMP_PAD := 16.0
const STAMP_DEG: Array[float] = [-6.0, 4.0, -3.0]
const TOOL := Vector2(190, 261)
const TOOL_FOOT := 28.0
const TOOL_FALL := 230.0
const LOCK_PX := 84
const LOCK_Y := 12.0
const WHY := Rect2(12, 98, 348, 80)  # powód pod kłódką, w polu
const WHY_PX := 22
const PLAIN := 100  # wartość bez zmiany – czarnym tuszem, inne czerwonym
const ROWS: Array = [["UI_LEVEL_HP", "hp"], ["UI_LEVEL_TIME", "time"], ["UI_LEVEL_SHARES", "shares"]]

var id := ""
var chosen := false
var locked := false
var _hover := false
var _paper: Control
var _field: Control
var _imprint: TextureRect
var _tool: TextureRect
var _stamp_t := -1.0  # < 0 – stempel nie pracuje
var _landed := false


func _init(level: Dictionary) -> void:
	id = str(level.get("id", ""))
	chosen = bool(level.get("selected", false))
	locked = bool(level.get("locked", false))
	name = "Level_%s" % id
	size = SIZE
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_FORBIDDEN if locked else Control.CURSOR_POINTING_HAND
	_build(level)
	mouse_entered.connect(_point.bind(true))
	mouse_exited.connect(_point.bind(false))
	focus_entered.connect(_refresh)
	focus_exited.connect(_refresh)


func _build(level: Dictionary) -> void:
	var n := int(level.get("index", 0))
	_paper = Control.new()
	_paper.size = SIZE
	_paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_paper)
	var tex := UiAssets.texture(StringName("form_level_%d" % (n % STAMP_DEG.size() + 1)), Vector2i(SIZE))
	var shade := LevelPaper.art(tex, Rect2(SHADOW, SIZE))
	shade.self_modulate = Color(Pal.VOID, SHADOW_A)
	_paper.add_child(shade)
	_paper.add_child(LevelPaper.art(tex, Rect2(Vector2.ZERO, SIZE)))
	_line(tr("UI_FORM_COMPANY"), 16, Pal.BONE, HEAD, HORIZONTAL_ALIGNMENT_LEFT)
	_line(tr("UI_LEVEL_NO_FMT").format({"n": n + 1}), 16, Pal.BONE, HEAD, HORIZONTAL_ALIGNMENT_RIGHT)
	var title := _line(tr(str(level.get("name_key", ""))), NAME_PX, Pal.INK, NAME, HORIZONTAL_ALIGNMENT_LEFT)
	fit(title, NAME_PX, NAME_MIN_PX, NAME.size.x)
	var nums: Dictionary = level.get("desc_args", {})
	for i in ROWS.size():
		var r := Rect2(ROW_X, ROW_Y + ROW_H * i, ROW_W, ROW_H)
		var v := int(nums.get(ROWS[i][1], PLAIN))
		var l := _line(tr(ROWS[i][0]), LABEL_PX, Pal.INK, r, HORIZONTAL_ALIGNMENT_LEFT)
		fit(l, LABEL_PX, 18, ROW_W - NUM_W)
		var num := _line("%d%%" % v, NUM_PX, Pal.INK if v == PLAIN else Pal.BLOOD, r, HORIZONTAL_ALIGNMENT_RIGHT)
		DocFont.apply(num, NUM_PX, true)
	_field = Control.new()
	_field.position = FIELD.position
	_field.size = FIELD.size
	_field.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_field.draw.connect(_draw_field)
	_paper.add_child(_field)
	if locked:
		_lock(tr(str(level["locked_key"])).format(level["locked_args"]))
	_imprint = LevelPaper.stamp(FIELD.grow(-STAMP_PAD), STAMP_DEG[n % STAMP_DEG.size()])
	_imprint.name = "Stamp"
	_paper.add_child(_imprint)
	_tool = UiAssets.boxed(&"undevil_stamp_tool", TOOL)
	_tool.size = TOOL
	_tool.visible = false
	_tool.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_paper.add_child(_tool)
	_refresh()


## Kłódka i pod nią powód, w miejscu na stempel.
func _lock(why: String) -> void:
	var px := Vector2(LOCK_PX, LOCK_PX)
	var icon := LevelPaper.art(LevelPaper.scaled(&"level_glyph_locked", Vector2i(px)),
		Rect2(Vector2(roundf((FIELD.size.x - px.x) * 0.5), LOCK_Y), px))
	icon.name = "Lock"
	_field.add_child(icon)
	var l := LevelPaper.body(why, Pal.SCAB_DEEP, WHY)
	l.name = "Why"
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	DocFont.apply(l, WHY_PX, true)
	_field.add_child(l)


func _line(t: String, px: int, col: Color, r: Rect2, align: HorizontalAlignment) -> Label:
	var l := LevelPaper.ink(t, px, col, r, align)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_paper.add_child(l)
	return l


## Pismo maszynowe zmniejszane, aż wejdzie w `room` px.
static func fit(l: Label, px: int, min_px: int, room: float) -> void:
	while DocFont.apply(l, px).get_string_size(l.text.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > room \
			and px > min_px:
		px -= 1


# --- stan ---

## Zaznacza druk; `play` – z uderzeniem stempla.
func choose(on: bool, play := false) -> void:
	chosen = on
	_landed = false
	_stamp_t = 0.0 if on and play and not Settings.reduce_motion else -1.0
	if on and play and Settings.reduce_motion:
		AudioHub.play("stamp_hit")
	_refresh()


func lit() -> bool:
	return has_focus() if MenuItemButton.by_keys else _hover


## Odcisk na papierze (stempel już się odsunął albo nie pracował).
func stamped() -> bool:
	return _imprint.visible


func _point(on: bool) -> void:
	_hover = on
	if on and not chosen:
		AudioHub.play("ui_hover")
	_refresh()


func _refresh() -> void:
	_paper.modulate = Color.WHITE if chosen or (lit() and not locked) else LevelPaper.shade(DIM)
	_imprint.visible = chosen and (_stamp_t < 0.0 or _stamp_t >= SurvivorForm.FALL_S + SurvivorForm.HOLD_S)
	_field.queue_redraw()
	if _stamp_t < 0.0:
		_tool.visible = false
		_paper.position = Vector2.ZERO


func _gui_input(e: InputEvent) -> void:
	var mb := e as InputEventMouseButton
	var click := mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT
	if click or e.is_action_pressed(&"ui_accept"):
		accept_event()
		picked.emit()


func _process(delta: float) -> void:
	if _stamp_t < 0.0:
		return
	_stamp_t += delta
	_move_tool()
	if _stamp_t >= SurvivorForm.FALL_S + SurvivorForm.HOLD_S + SurvivorForm.LIFT_S:
		_stamp_t = -1.0
	_refresh()


## Stempel jak na innych drukach: spada, stoi, odskakuje; papier drga po uderzeniu.
func _move_tool() -> void:
	var up_at := SurvivorForm.FALL_S + SurvivorForm.HOLD_S
	if not _landed and _stamp_t >= SurvivorForm.FALL_S:
		_landed = true
		AudioHub.play("stamp_hit")
	var i := int((_stamp_t - SurvivorForm.FALL_S) / CreditHourForm.SHAKE_STEP_S)
	_paper.position = CreditHourForm.SHAKE[i] if _landed and i < CreditHourForm.SHAKE.size() and ScreenFX.enabled() \
		else Vector2.ZERO
	var dy := 0.0
	var a := 1.0
	if _stamp_t < SurvivorForm.FALL_S:
		dy = -TOOL_FALL * (1.0 - pow(_stamp_t / SurvivorForm.FALL_S, 2.2))
		a = clampf(_stamp_t / 0.05, 0.0, 1.0)
	elif _stamp_t > up_at:
		var g := minf(1.0, (_stamp_t - up_at) / SurvivorForm.LIFT_S)
		dy = -TOOL_FALL * 0.7 * g
		a = 1.0 - g * g
	_tool.visible = true
	_tool.position = (FIELD.get_center() - Vector2(TOOL.x * 0.5, TOOL.y - TOOL_FOOT) + Vector2(0, dy)).round()
	_tool.modulate.a = a


## Pole stempla: wskazane – gruba ramka; bez odcisku – blady napis, co się tu robi.
func _draw_field() -> void:
	if lit() and not locked:
		SurvivorForm.draw_field(_field)
	if chosen or locked:
		return
	var f := DocFont.BOLD
	var s := tr("UI_LEVEL_PICK")
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, HINT_PX).x
	var at := Vector2(FIELD.size.x - w, FIELD.size.y + f.get_ascent(HINT_PX) - f.get_descent(HINT_PX)) * 0.5
	_field.draw_string(f, at.round(), s, HORIZONTAL_ALIGNMENT_LEFT, -1, HINT_PX, Pal.BLOOD if lit() else Pal.FLESH_DARK)
