# Małe okno rozmowy w trakcie zlecenia: rama 300×240 z portretem, dymek z kwestią nad nią (układ `tall`) albo obok
# (`wide`). Miejsce wybiera samo: róg, w którym najmniej zasłania wskazane elementy (`avoid`) i klikalne rzeczy na
# ekranie (`soft`). Między kwestiami zostaje sama miniatura (`mini`) z X = pomiń szkolenie. Nic nie decyduje.
extends Control

signal next_pressed
signal skip_pressed

const ART := preload("res://scripts/ui/tutorial/tut_art.gd")
const BUTTON := preload("res://scripts/ui/tutorial/tut_button.gd")
const PORTRAIT := preload("res://scripts/ui/tutorial/tut_portrait.gd")
const BUBBLE := preload("res://scripts/ui/tutorial/tut_bubble.gd")
const WIN := &"tut_call_small"
const WIN_SIZE := Vector2(300, 240)
const MINI_SIZE := Vector2(160, 128)
const TALL_W := 372.0
const WIDE_W := 470.0
const TALL_LAP := 16.0  # ogonek dymka zachodzi na ramę
const WIDE_LAP := 6.0
const MARGIN := 20.0
const HARD := 12.0  # waga zasłonięcia wskazanego elementu
const IN_S := 0.18
const IN_DY := 14.0

enum Mode { NONE, FULL, MINI }

var mode := Mode.NONE
var bubble: Control
var portrait: Control
var _tall: Control  # dymek nad oknem
var _wide: Control  # dymek obok okna
var _win: Control
var _mini: Control
var _step: Label
var _home := Vector2.ZERO
var _t := 1.0


func _init() -> void:
	name = "LiveWindow"
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	_win = Control.new()
	_win.name = "Window"
	_win.size = WIN_SIZE
	_win.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_win)
	portrait = PORTRAIT.new(ART.field(WIN, "portrait"))
	_win.add_child(portrait)
	_win.add_child(ART.pic(WIN, Vector2.ZERO))
	_step = ART.title("", 18, ART.field(WIN, "title").grow_individual(-8, 0, 0, 0))
	_win.add_child(_step)
	_win.add_child(_close(ART.field(WIN, "close").position))
	_mini = Control.new()
	_mini.name = "Mini"
	_mini.size = MINI_SIZE
	_mini.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_mini)
	var k := MINI_SIZE.x / WIN_SIZE.x
	var hole := ART.field(WIN, "portrait")
	_mini.add_child(PORTRAIT.new(Rect2((hole.position * k).round(), (hole.size * k).round())))
	_mini.add_child(LevelPaper.art(LevelPaper.scaled(WIN, Vector2i(MINI_SIZE)), Rect2(Vector2.ZERO, MINI_SIZE)))
	_mini.add_child(_close(Vector2(MINI_SIZE.x - 34, -6)))
	_tall = _bubble(&"tut_bubble_down", TALL_W)
	_wide = _bubble(&"tut_bubble", WIDE_W)
	bubble = _tall


func _close(at: Vector2) -> Control:
	var x := BUTTON.strip(&"tut_btn_close", at)
	x.name = "Close"
	x.sound = "ui_back"
	x.tooltip_text = tr("UI_TUT_CLOSE_TIP")
	x.pressed.connect(func() -> void: skip_pressed.emit())
	return x


func _bubble(id: StringName, w: float) -> Control:
	var b := BUBBLE.new(id, w, 22)
	b.next_pressed.connect(func() -> void: next_pressed.emit())
	b.skip_pressed.connect(func() -> void: skip_pressed.emit())
	b.visible = false
	add_child(b)
	return b


func hide_all() -> void:
	mode = Mode.NONE
	visible = false


## Nowa kwestia. `d` – run.tutorial, `area` – gdzie wolno stanąć.
func say(text: String, d: Dictionary, area: Rect2, avoid: Array, soft: Array) -> void:
	for b: Control in [_tall, _wide]:
		b.set_next(bool(d["next_enabled"]), str(d["next_key"]))
		b.say(text)
	portrait.mood = str(d["face"])
	_step.text = tr("UI_TUT_PROGRESS_FMT").format({"i": int(d["index"]), "n": int(d["total"])})
	_step.text = ScreenBanner.title_case(_step.text)
	mode = Mode.FULL
	visible = true
	_win.visible = true
	_mini.visible = false
	_t = 0.0 if not Settings.reduce_motion else 1.0
	place(area, avoid, soft)


## Krótkie pożegnanie bez przycisków.
func farewell(text: String, mood: String, area: Rect2, soft: Array) -> void:
	say(text, {"next_enabled": false, "next_key": "", "face": mood, "index": 0, "total": 0}, area, [], soft)
	_step.text = ScreenBanner.title_case(tr("UI_TUT_APP_TITLE"))
	for b: Control in [_tall, _wide]:
		b.no_buttons()
		b.say(text)
	place(area, [], soft)


func set_next(on: bool, key: String) -> void:
	for b: Control in [_tall, _wide]:
		b.set_next(on, key)


func mini(area: Rect2, soft: Array) -> void:
	if mode != Mode.MINI:
		mode = Mode.MINI
		visible = true
		_win.visible = false
		_tall.visible = false
		_wide.visible = false
		_mini.visible = true
		_t = 0.0 if not Settings.reduce_motion else 1.0
	_home = _best([[MINI_SIZE, _mini]], area, [], soft)[0]
	_apply()


## Prostokąt małego okna na ekranie (cel zmniejszania dużego).
func window_rect(area: Rect2) -> Rect2:
	return Rect2(area.position.x + MARGIN, area.end.y - MARGIN - WIN_SIZE.y, WIN_SIZE.x, WIN_SIZE.y)


func rects() -> Array[Rect2]:
	var out: Array[Rect2] = []
	var parts: Array[Control] = [_mini]
	if mode == Mode.FULL:
		parts = [_win, bubble]
	for c in parts:
		out.append(c.get_global_rect())
	return out


func place(area: Rect2, avoid: Array, soft: Array) -> void:
	if mode != Mode.FULL:
		return
	var tall := Vector2(TALL_W, _tall.size.y - TALL_LAP + WIN_SIZE.y)
	var wide := Vector2(WIN_SIZE.x + _wide.size.x - WIDE_LAP, maxf(WIN_SIZE.y, _wide.size.y))
	var got := _best([[tall, _tall], [wide, _wide]], area, avoid, soft)
	_home = got[0]
	bubble = got[1]
	_tall.visible = bubble == _tall
	_wide.visible = bubble == _wide
	if bubble == _tall:
		_tall.position = Vector2.ZERO
		_win.position = Vector2(20, _tall.size.y - TALL_LAP)
	else:
		_win.position = Vector2(0, wide.y - WIN_SIZE.y)
		_wide.position = Vector2(WIN_SIZE.x - WIDE_LAP, wide.y - _wide.size.y)
	_apply()


## [miejsce, dymek]: najmniej zasłonięte; przy remisie wcześniejsze na liście (dół z lewej, układ `tall`).
func _best(shapes: Array, area: Rect2, avoid: Array, soft: Array) -> Array:
	var best := INF
	var out: Array = [area.position, shapes[0][1]]
	for s: Array in shapes:
		var sz: Vector2 = s[0]
		var x1 := area.end.x - MARGIN - sz.x
		var y1 := area.end.y - MARGIN - sz.y
		for y: float in [y1, y1 - 140.0, area.position.y + (area.size.y - sz.y) * 0.5, area.position.y + MARGIN]:
			for x: float in [area.position.x + MARGIN, x1, area.position.x + (area.size.x - sz.x) * 0.5]:
				var r := Rect2(Vector2(x, y), sz)
				var cost := 0.0
				for a: Rect2 in avoid:
					cost += r.intersection(a.grow(16.0)).get_area() * HARD
				for a: Rect2 in soft:
					cost += r.intersection(a).get_area()
				if not area.encloses(r):
					cost += 1e6
				if cost < best - 1.0:
					best = cost
					out = [Vector2(x, y).round(), s[1]]
	return out


func _apply() -> void:
	var e := 1.0 - pow(1.0 - _t, 3.0)
	position = _home + Vector2(0, roundf(IN_DY * (1.0 - e)))
	modulate.a = e


func _process(delta: float) -> void:
	if not visible:
		return
	if _t < 1.0:
		_t = minf(1.0, _t + delta / IN_S)
		_apply()
	portrait.talking = mode == Mode.FULL and bubble.typing()
