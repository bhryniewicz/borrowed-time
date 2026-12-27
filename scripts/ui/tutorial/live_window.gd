# Małe okno rozmowy w trakcie zlecenia: malowane ostrołukowe okienko z panią z Kadr, a przy nim druk
# z tekstem punktu (obok – `wide`, pod drukiem wtedy rynienka z flamastrem; nad okienkiem – `tall`; wąski – `slim`).
# Stoi na dole z lewej; miejsce zmienia samo: róg, w którym najmniej zasłania wskazane elementy
# (`avoid`) i klikalne rzeczy na ekranie (`soft`). Między kwestiami zostaje samo małe okienko.
# Zielona lampka mruga, gdy pani mówi. Nic nie decyduje.
extends Control

signal next_pressed

const ART := preload("res://scripts/ui/tutorial/tut_art.gd")
const PORTRAIT := preload("res://scripts/ui/tutorial/tut_portrait.gd")
const NOTE := preload("res://scripts/ui/tutorial/tut_note.gd")
const WIN := &"tut_frame_small"
const MASK := &"tut_frame_mask"
const WIN_SIZE := Vector2(232, 268)
const MINI_K := 0.5
const MINI_SIZE := WIN_SIZE * MINI_K
const PEN := &"tut_marker"
const TRAY := &"tut_marker_tray"
const TRAY_GAP := 14.0
const TRAY_X := 96.0  # od lewej druku
const TALL_W := 380.0
const TALL_X := 132.0  # okienko pod drukiem, obok teczki z przedmiotami
const WIDE_W := 540.0
const SLIM_W := 250.0  # wąski druk obok dużych druków (tylko ekrany wyboru)
const SLIM_PX := 18
const SLIM_X := 9.0
const TALL_LAP := 16.0  # druk zachodzi na ramę
const WIDE_LAP := 16.0
const MARGIN := 20.0
const HARD := 12.0  # waga zasłonięcia wskazanego elementu
const IN_S := 0.18
const IN_DY := 14.0
const NOTE_S := 0.2  # nowy druk wsuwa się
const NOTE_DY := 22.0
const BLINK_S := 0.14

enum Mode { NONE, FULL, MINI }

var mode := Mode.NONE
var bubble: Control
var portrait: Control
var _tall: Control  # druk nad okienkiem
var _wide: Control  # druk obok
var _slim: Control  # wąska, gdy obok druków nie ma miejsca
var _screen := false
var _win: Control
var _mini: Control
var _tray: Control
var _pen: Control
var _frame: TextureRect
var _home := Vector2.ZERO
var _t := 1.0
var _note_t := 1.0
var _note_at := Vector2.ZERO
var _lamp_t := 0.0


func _init() -> void:
	name = "LiveWindow"
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	_win = Control.new()
	_win.name = "Window"
	_win.size = WIN_SIZE
	_win.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_win)
	portrait = PORTRAIT.new(ART.field(WIN, "portrait"), true, MASK)
	_win.add_child(portrait)
	_frame = LevelPaper.art(ART.cell(WIN, 0), Rect2(Vector2.ZERO, WIN_SIZE))
	_win.add_child(_frame)
	_tall = _note(TALL_W)
	_wide = _note(WIDE_W)
	_slim = _note(SLIM_W, SLIM_PX)
	bubble = _wide
	_tray = ART.pic(TRAY, Vector2.ZERO)
	_tray.name = "Tray"
	_tray.visible = false
	add_child(_tray)
	_pen = ART.pic(PEN, ART.vec(UiAssets.entry(TRAY)["rest"]))
	_tray.add_child(_pen)
	_mini = Control.new()
	_mini.name = "Mini"
	_mini.size = MINI_SIZE
	_mini.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_mini)
	var small := Control.new()
	small.scale = Vector2.ONE * MINI_K
	small.mouse_filter = Control.MOUSE_FILTER_IGNORE
	small.add_child(PORTRAIT.new(ART.field(WIN, "portrait"), true, MASK))
	small.add_child(LevelPaper.art(ART.cell(WIN, 0), Rect2(Vector2.ZERO, WIN_SIZE)))
	_mini.add_child(small)


func _notes() -> Array[Control]:
	return [_tall, _wide, _slim]


func _note(w: float, px := 22) -> Control:
	var b := NOTE.new(w, px)
	b.next_pressed.connect(func() -> void: next_pressed.emit())
	b.visible = false
	add_child(b)
	return b


func hide_all() -> void:
	mode = Mode.NONE
	visible = false


## Nowa kwestia. `d` – run.tutorial, `task` – co ma zrobić gracz ("" = nic), `area` – gdzie wolno stanąć.
func say(text: String, d: Dictionary, task: String, area: Rect2, avoid: Array, soft: Array) -> void:
	var head := ""  # pożegnanie: bez napisu w rogu
	if str(d.get("aside", "")) != "":
		head = tr("UI_TUT_ASIDE")
	elif int(d["total"]) > 0:
		head = tr("UI_TUT_PROGRESS_FMT").format({"i": int(d["index"]), "n": int(d["total"])})
	for b in _notes():
		b.set_plan(head, task)
		b.set_next(bool(d["next_enabled"]), str(d["next_key"]))
		b.say(text)
	portrait.mood = str(d["face"])
	if mode != Mode.FULL:
		_t = 0.0
	_note_t = 0.0
	if Settings.reduce_motion:
		_t = 1.0
		_note_t = 1.0
	mode = Mode.FULL
	visible = true
	_win.visible = true
	_mini.visible = false
	place(area, avoid, soft)


## Krótkie pożegnanie bez przycisków.
func farewell(text: String, mood: String, area: Rect2, soft: Array) -> void:
	for b in _notes():
		b.no_buttons()
	say(text, {"next_enabled": false, "next_key": "", "face": mood, "index": 0, "total": 0}, "", area, [], soft)


func set_next(on: bool, key: String) -> void:
	for b in _notes():
		b.set_next(on, key)


func set_task(task: String) -> void:
	for b in _notes():
		b.set_task(task)


## Czynność zrobiona – ptaszek w kratce.
func tick() -> void:
	for b in _notes():
		b.tick()


func mini(area: Rect2, soft: Array) -> void:
	if mode != Mode.MINI:
		mode = Mode.MINI
		visible = true
		_win.visible = false
		for b in _notes():
			b.visible = false
		_mini.visible = true
		_tray.visible = false
		_t = 0.0 if not Settings.reduce_motion else 1.0
	_home = _best([[MINI_SIZE, _mini]], area, [], soft)[0]
	_apply()


## Flamaster w rynience [koniec filcu, kąt]; pusta – rynienki nie widać.
func pen_home() -> Array:
	if not visible or not _tray.visible:
		return []
	return [_pen.get_global_rect().position + ART.vec(UiAssets.entry(PEN)["nib"]), 0.0]


## `away` – flamaster właśnie rysuje.
func set_pen(away: bool) -> void:
	_pen.visible = not away


## Prostokąt okienka na ekranie (cel zmniejszania dużego okna rozmowy).
func window_rect(area: Rect2) -> Rect2:
	return Rect2(area.position.x + MARGIN + TALL_X, area.end.y - MARGIN - WIN_SIZE.y, WIN_SIZE.x, WIN_SIZE.y)


func rects() -> Array[Rect2]:
	var out: Array[Rect2] = []
	var parts: Array[Control] = [_mini]
	if mode == Mode.FULL:
		parts = [_win, bubble]
		if _tray.visible:
			parts.append(_tray)
	for c in parts:
		out.append(c.get_global_rect())
	return out


## Pole na cały ekran (druki wyboru, raport) dopuszcza wąski druk.
func on_screen(on: bool) -> void:
	_screen = on


func place(area: Rect2, avoid: Array, soft: Array) -> void:
	if mode != Mode.FULL:
		return
	var tall := Vector2(TALL_W, _tall.size.y - TALL_LAP + WIN_SIZE.y)
	var low := TRAY_GAP + _tray.size.y
	var wide := Vector2(WIN_SIZE.x + _wide.size.x - WIDE_LAP, maxf(WIN_SIZE.y, _wide.size.y + low))
	var shapes := [[wide, _wide], [tall, _tall]]
	if _screen:
		shapes.append([Vector2(SLIM_W, _slim.size.y - TALL_LAP + WIN_SIZE.y), _slim])
	var got := _best(shapes, area, avoid, soft)
	_home = got[0]
	bubble = got[1]
	for b in _notes():
		b.visible = b == bubble
	_tray.visible = bubble == _wide
	if bubble != _wide:
		_note_at = Vector2.ZERO
		_win.position = Vector2(TALL_X if bubble == _tall else SLIM_X, bubble.size.y - TALL_LAP)
	else:
		_win.position = Vector2(0, wide.y - WIN_SIZE.y)
		_note_at = Vector2(WIN_SIZE.x - WIDE_LAP, 0)
		_tray.position = Vector2(_note_at.x + TRAY_X, wide.y - _tray.size.y)
	_apply()


## [miejsce, druk]: najmniej zasłonięte; przy remisie wcześniejsze na liście (dół z lewej, układ `wide`).
func _best(shapes: Array, area: Rect2, avoid: Array, soft: Array) -> Array:
	var best := INF
	var out: Array = [area.position, shapes[0][1]]
	for s: Array in shapes:
		var sz: Vector2 = s[0]
		var x1 := area.end.x - MARGIN - sz.x
		var y1 := area.end.y - MARGIN - sz.y
		for y: float in [y1, y1 - 100.0, y1 - 300.0, area.position.y + (area.size.y - sz.y) * 0.5, area.position.y + MARGIN]:
			var x0 := area.position.x
			for x: float in [x0 + MARGIN + TALL_X, x0 + MARGIN, x0 + 4.0, x1, x0 + (area.size.x - sz.x) * 0.5]:
				var r := Rect2(Vector2(x, y), sz)
				var cost := 0.0
				for a: Rect2 in avoid:
					cost += r.intersection(a.grow(30.0)).get_area() * HARD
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
	var n := 1.0 - pow(1.0 - _note_t, 3.0)
	bubble.position = _note_at - Vector2(0, roundf(NOTE_DY * (1.0 - n)))
	bubble.modulate.a = n


func _process(delta: float) -> void:
	if not visible:
		return
	if _t < 1.0 or _note_t < 1.0:
		_t = minf(1.0, _t + delta / IN_S)
		_note_t = minf(1.0, _note_t + delta / NOTE_S)
		_apply()
	var talks: bool = mode == Mode.FULL and bubble.typing()
	portrait.talking = talks
	_lamp_t = _lamp_t + delta if talks else 0.0
	var lit := mode == Mode.FULL and (not talks or Settings.reduce_motion or int(_lamp_t / BLINK_S) % 3 != 2)
	(_frame.texture as AtlasTexture).region.position.x = WIN_SIZE.x if lit else 0.0
