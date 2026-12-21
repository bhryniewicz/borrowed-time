# LevelOrderForm – druk zlecenia jednego poziomu trudności (wybór poziomu, układ D, krok 2). Trzy druki leżą obok
# siebie i każdy od razu pokazuje wszystko: nazwę, kwadraty trudności, co się zmienia (3 liczby), wypłatę
# `SCARS ×m`, rekord i pole pieczątki (zamknięty poziom = odcisk `undevil_stamp` + CLOSED).
# Stany: zwykły – lekko przygaszony; najechany – +6 px, obrys `bone-shade` 3; wybrany – pełne światło, +14 px, obrys
# `bone` 5; zablokowany – papier ściemniony, treść dalej czytelna, w miejscu rekordu i pieczątki pas z kłódką
# i warunkiem. Klik w zablokowany nie wybiera – szarpie pasem. Liczby – treść przykładowa (LevelSelectScreen.LEVELS).
class_name LevelOrderForm
extends Control

signal picked(level: int)

const SIZE := Vector2(540, 780)
const PAD := 38.0
const W := SIZE.x - PAD * 2.0
const MOVE_S := 0.12
const DIM_IDLE := 0.80
const DIM_LOCKED := 0.40
const STAMP := 156.0

var level := 1
var locked := false
var _body: Control
var _sheet: Control
var _edge: Control
var _plate: Control
var _selected := false
var _hover := false
var _tw: Tween


## `lv` – wpis LEVELS; `opts`: circle, locked, closed (bool), best ({t, wave}; puste = brak rekordu).
func setup(lv: Dictionary, opts: Dictionary) -> void:
	level = int(lv["n"])
	locked = bool(opts.get("locked", false))
	name = "Order_%d" % level
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_ARROW if locked else Control.CURSOR_POINTING_HAND
	_body = _layer(self)
	_sheet = _layer(_body)
	_sheet.add_child(LevelPaper.backing(&"level_order_sheet", SIZE))
	_fill_head(int(opts.get("circle", 1)))
	_fill_mods(lv)
	_fill_pay(lv)
	if locked:
		_fill_lock()
	else:
		_fill_foot(bool(opts.get("closed", false)), opts.get("best", {}))
	_edge = _layer(_body)
	_edge.draw.connect(_draw_edge)
	mouse_entered.connect(_set_hover.bind(true))
	mouse_exited.connect(_set_hover.bind(false))
	_apply(false)


func select(on: bool) -> void:
	if on != _selected:
		_selected = on
		_apply(true)


func _layer(parent: Node) -> Control:
	var c := Control.new()
	c.size = SIZE
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(c)
	return c


# --- treść druku ---

func _fill_head(circle: int) -> void:
	_put(tr("UI_LEVEL_STAMP"), 16, Pal.SCAB, 34)
	_put(tr("UI_LEVEL_FORM_FMT").format({"n": CharBits.to_roman(circle)}), 16, Pal.SCAB, 34, true)
	_rule(58, 4, Pal.SCAB)
	_rule(65, 1, Pal.SCAB)
	_put("%s %03d-%d" % [tr("UI_LEVEL_ORDER"), circle, level], 16, Pal.PANEL, 84)
	for k in 3:
		var r := Rect2(PAD + W - (3 - k) * 28 + 6, 82, 22, 22)
		_sheet.add_child(LevelPaper.rect(r, Pal.VOID))
		if k >= level:
			_sheet.add_child(LevelPaper.rect(r.grow(-3), Pal.BONE_SHADE))
		elif level == 3:
			_sheet.add_child(LevelPaper.rect(r.grow(-3), Pal.BLOOD))
	_put(tr("UI_LEVEL_%d_NAME" % level), 48, Pal.INK, 112)
	_sheet.add_child(LevelPaper.body(tr("UI_LEVEL_%d_DESC" % level), Pal.PANEL, Rect2(PAD, 176, W, 60)))


## Trzy zmiany liczbami; to, co trudniejsze niż na poziomie 1, ma pasek `blood` i liczbę `scab`.
func _fill_mods(lv: Dictionary) -> void:
	var base: Dictionary = LevelSelectScreen.LEVELS[0]
	var rows: Array = [
		[str(int(lv["due"])), "UI_LEVEL_DUE", "due"],
		["×%s" % DB.whole_num(float(lv["sand"])), "UI_LEVEL_SAND", "sand"],
		["+%d" % int(lv["wave"]), "UI_LEVEL_WAVE", "wave"],
	]
	_rule(246, 2, Pal.FLESH_DARK)
	for k in rows.size():
		var y := 262.0 + k * 62.0
		var harder := float(lv[rows[k][2]]) > float(base[rows[k][2]])
		var key := String(rows[k][1])
		_sheet.add_child(LevelPaper.rect(Rect2(PAD, y, 6, 46), Pal.BLOOD if harder else Pal.FLESH))
		_sheet.add_child(LevelPaper.ink(String(rows[k][0]), 40, Pal.SCAB if harder else Pal.VOID,
			Rect2(PAD + 20, y, 150, 46)))
		_sheet.add_child(LevelPaper.ink(tr(key + "_LBL"), 16, Pal.VOID, Rect2(PAD + 184, y, W - 184, 20)))
		_sheet.add_child(LevelPaper.body(tr(key + "_SUB"), Pal.ASH_LIGHT, Rect2(PAD + 184, y + 19, W - 184, 28)))


func _fill_pay(lv: Dictionary) -> void:
	_put(tr("UI_LEVEL_PAY"), 16, Pal.PANEL, 458)
	var r := Rect2(PAD, 482, W, 62)
	_sheet.add_child(LevelPaper.rect(r, Pal.INK))
	_sheet.add_child(LevelPaper.rect(r.grow(-3), Pal.SCAB))
	_sheet.add_child(LevelPaper.ink(tr("UI_LEVEL_PAY_FMT").format({"m": DB.whole_num(float(lv["pay"]))}), 40,
		Pal.BONE, Rect2(PAD, 489, W, 48), HORIZONTAL_ALIGNMENT_CENTER))


## Stopka: rekord po lewej, pole pieczątki po prawej.
func _fill_foot(closed: bool, best: Dictionary) -> void:
	var box := Rect2(PAD + W - 206, 566, 206, 176)
	var has_best := not best.is_empty()
	_put(tr("UI_LEVEL_BEST"), 16, Pal.PANEL, 570)
	if has_best:
		_put(str(best["t"]), 40, Pal.VOID, 594)
		_put(tr("UI_LEVEL_BEST_FMT").format({"n": best["wave"]}), 16, Pal.PANEL, 646)
	else:
		_put(tr("UI_LEVEL_BEST_NONE"), 16, Pal.FLESH_DARK, 598)
	_dashes(box)
	if not closed:
		var hint := LevelPaper.ink(tr("UI_LEVEL_STAMP_HERE"), 16, Pal.FLESH_DARK,
			Rect2(box.position + Vector2(12, 60), Vector2(182, 56)), HORIZONTAL_ALIGNMENT_CENTER)
		hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_sheet.add_child(hint)
		return
	var s := LevelPaper.art(LevelPaper.scaled(&"undevil_stamp", Vector2i(int(STAMP), int(STAMP))),
		Rect2(box.get_center() - Vector2(STAMP, STAMP) * 0.5, Vector2(STAMP, STAMP)))
	s.pivot_offset = s.size * 0.5
	s.rotation_degrees = -8.0
	_sheet.add_child(s)
	_put(tr("UI_LEVEL_CLOSED"), 32, Pal.BLOOD, 702)


## Zablokowany: pas z kłódką i warunkiem w miejscu stopki – w pełnym świetle nad ściemnionym papierem.
func _fill_lock() -> void:
	_plate = _layer(_body)
	var r := Rect2(-8, 584, SIZE.x + 16, 128)
	_plate.add_child(LevelPaper.rect(Rect2(r.position + Vector2(6, 6), r.size), Pal.INK))
	_plate.add_child(LevelPaper.rect(r, Pal.INK))
	_plate.add_child(LevelPaper.rect(r.grow(-3), Pal.VOID_2))
	var lock := LevelPaper.art(UiAssets.texture(&"level_glyph_locked", Vector2i(84, 84)), Rect2(22, 606, 84, 84))
	lock.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_plate.add_child(lock)
	_plate.add_child(LevelPaper.ink(tr("UI_LEVEL_NO_CLEARANCE"), 16, Pal.FLESH, Rect2(126, 600, 390, 20)))
	var prev := tr("UI_LEVEL_%d_NAME" % maxi(1, level - 1))
	var cond := LevelPaper.ink(tr("UI_LEVEL_UNLOCK_FMT").format({"level": prev}), 24, Pal.BONE,
		Rect2(126, 626, 390, 72))
	cond.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	cond.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_plate.add_child(cond)


func _put(text: String, px: int, col: Color, y: float, right := false) -> void:
	_sheet.add_child(LevelPaper.ink(text, px, col, Rect2(PAD, y, W, px * 1.25),
		HORIZONTAL_ALIGNMENT_RIGHT if right else HORIZONTAL_ALIGNMENT_LEFT))


func _rule(y: float, h: float, col: Color) -> void:
	_sheet.add_child(LevelPaper.rect(Rect2(PAD, y, W, h), col))


## Kreskowana ramka pola pieczątki.
func _dashes(r: Rect2) -> void:
	var c := _layer(_sheet)
	c.draw.connect(func() -> void:
		var p: Array[Vector2] = [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
		for k in 4:
			c.draw_dashed_line(p[k], p[(k + 1) % 4], Pal.FLESH_DARK, 2.0, 10.0, false))


# --- stany ---

func _apply(animate: bool) -> void:
	var hov := _hover and not locked
	var y := -14.0 if _selected else (-6.0 if hov else 0.0)
	var v := DIM_LOCKED if locked else (1.0 if _selected else (0.92 if hov else DIM_IDLE))
	var col := Color(v, v, v)
	if _tw != null:
		_tw.kill()
	if animate and not Settings.reduce_motion and is_inside_tree():
		_tw = create_tween().set_parallel(true).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_tw.tween_property(_body, "position:y", y, MOVE_S)
		_tw.tween_property(_sheet, "modulate", col, MOVE_S)
	else:
		_body.position.y = y
		_sheet.modulate = col
	_edge.queue_redraw()


func _draw_edge() -> void:
	if _selected:
		LevelPaper.outline(_edge, Rect2(Vector2.ZERO, SIZE).grow(5), Pal.BONE, 5.0)
	elif _hover and not locked:
		LevelPaper.outline(_edge, Rect2(Vector2.ZERO, SIZE).grow(5), Pal.BONE_SHADE, 3.0)


func _set_hover(on: bool) -> void:
	_hover = on
	if on and not locked:
		AudioHub.play("ui_hover")
	_apply(true)


func _gui_input(e: InputEvent) -> void:
	var mb := e as InputEventMouseButton
	if mb == null or not mb.pressed or mb.button_index != MOUSE_BUTTON_LEFT:
		return
	accept_event()
	if locked:
		LevelPaper.jolt(_plate)
		return
	AudioHub.play("ui_click")
	picked.emit(level)
