# Kamerka pani z Kadr w trakcie zlecenia (29.12.2026): kafelek w lewym górnym rogu, odsunięty od krawędzi jak pasek
# trasy, a przy nim, z odstępem, druk z tekstem
# punktu. Kamerka stoi w rogu przez całe szkolenie; schodzi niżej tylko, gdy róg zajmuje napis ekranu (raport)
# albo wskazany element. Druk staje pod kamerką albo z jej prawej, a gdy tam zasłaniałby wskazane elementy (`avoid`)
# lub klikalne rzeczy (`soft`) – w najbliższym wolnym miejscu. Między kwestiami zostaje sama kamerka.
# Zielona lampka mruga, gdy pani mówi. Nic nie decyduje.
extends Control

signal next_pressed

const ART := preload("res://scripts/ui/tutorial/tut_art.gd")
const PORTRAIT := preload("res://scripts/ui/tutorial/tut_portrait.gd")
const NOTE := preload("res://scripts/ui/tutorial/tut_note.gd")
const WIN := &"tut_frame_small"
const WIN_SIZE := Vector2(156, 156)
const CORNER := Vector2(24, 24)  # rama grafiki zaczyna się 6 px dalej
const DOWN := 24.0  # krok w dół, gdy róg zajęty
const DOWN_MAX := 14
const NOTE_W := 312.0  # mieści się przed paskiem trasy
const NOTE_PX := 20
const SLIM_W := 224.0  # wąski druk obok dużych druków
const SLIM_PX := 18
const GAP := 14.0  # między kamerką a drukiem (z cieniem ramki ok. 20 px)
const GRID := 32.0  # siatka szukania wolnego miejsca
const FAR := 12.0  # koszt oddalenia druku od kamerki za px
const APART := 4000.0  # druk odklejony od kamerki
const NEAR := 20.0  # tyle miejsca na kółko
const TOUCH := 8.0  # bliżej już zasłania
const COVERED := 1e6  # zasłonięty cel przegrywa z każdym innym miejscem
const OUTSIDE := 1e8
const IN_S := 0.18
const IN_DY := 14.0
const NOTE_S := 0.2  # nowy druk wsuwa się
const NOTE_DY := 22.0
const BLINK_S := 0.14

enum Mode { NONE, FULL, MINI }

var mode := Mode.NONE
var bubble: Control
var portrait: Control
var _wide: Control
var _slim: Control
var _win: Control
var _frame: TextureRect
var _home := CORNER
var _t := 1.0
var _note_t := 1.0
var _note_at := Vector2.ZERO
var _lamp_t := 0.0


func _init() -> void:
	name = "LiveWindow"
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	_wide = _note(NOTE_W, NOTE_PX)
	_slim = _note(SLIM_W, SLIM_PX)
	bubble = _wide
	_win = Control.new()
	_win.name = "Window"
	_win.size = WIN_SIZE
	_win.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_win)
	portrait = PORTRAIT.new(ART.field(WIN, "portrait"))
	_win.add_child(portrait)
	_frame = LevelPaper.art(ART.cell(WIN, 0), Rect2(Vector2.ZERO, WIN_SIZE))
	_win.add_child(_frame)


func _notes() -> Array[Control]:
	return [_wide, _slim]


func _note(w: float, px: int) -> Control:
	var b := NOTE.new(w, px)
	b.next_pressed.connect(func() -> void: next_pressed.emit())
	b.visible = false
	add_child(b)
	return b


func hide_all() -> void:
	mode = Mode.NONE
	visible = false


## Nowa kwestia. `d` – run.tutorial (numer kroku i DALEJ), `area` – gdzie wolno stanąć.
func say(text: String, d: Dictionary, area: Rect2, avoid: Array, soft: Array) -> void:
	for b in _notes():
		b.set_code(NOTE.code(d), tr("UI_TUT_ASIDE") if str(d.get("aside", "")) != "" else "")
		b.set_next(bool(d["next_enabled"]), str(d["next_key"]))
		b.say(text)
	if mode == Mode.NONE:
		_t = 0.0
	_note_t = 0.0
	if Settings.reduce_motion:
		_t = 1.0
		_note_t = 1.0
	mode = Mode.FULL
	visible = true
	place(area, avoid, soft)


## Krótkie pożegnanie bez przycisków.
func farewell(text: String, area: Rect2, soft: Array) -> void:
	for b in _notes():
		b.no_buttons()
	say(text, {"next_enabled": false, "next_key": ""}, area, [], soft)


func set_next(on: bool, key: String) -> void:
	for b in _notes():
		b.set_next(on, key)


## Sama kamerka.
func mini(area: Rect2, soft: Array) -> void:
	if mode == Mode.NONE and not Settings.reduce_motion:
		_t = 0.0
	mode = Mode.MINI
	visible = true
	for b in _notes():
		b.visible = false
	_home = _corner(area, [], soft)
	_apply()


## Kamerka w rogu (cel zmniejszania dużego okna rozmowy).
func window_rect(area: Rect2) -> Rect2:
	return Rect2(area.position + CORNER, WIN_SIZE)


func rects() -> Array[Rect2]:
	var out: Array[Rect2] = [_win.get_global_rect()]
	if mode == Mode.FULL:
		out.append(bubble.get_global_rect())
	return out


## Kamerka albo druk (tam, gdzie staną po wjeździe) zasłania któreś z miejsc.
func covers(spots: Array[Rect2]) -> bool:
	var cam := Rect2(_home, WIN_SIZE)
	var note := Rect2(_note_at, bubble.size) if mode == Mode.FULL else cam
	return spots.any(func(r: Rect2) -> bool: return r.intersects(note) or r.intersects(cam))


func place(area: Rect2, avoid: Array, soft: Array) -> void:
	if mode != Mode.FULL:
		return
	_home = _corner(area, avoid, soft)
	var best := INF
	for b in _notes():
		for at: Vector2 in _beside():
			var cost := _cost(Rect2(at, b.size), area, avoid, soft)
			if cost < best - 1.0:
				best = cost
				bubble = b
				_note_at = at
	if best > 0.0:
		_search(best, area, avoid, soft)
	for b in _notes():
		b.visible = b == bubble
	_apply()


## Pod kamerką (tak stoi zawsze, gdy może), a gdy tam zasłania – z jej prawej.
func _beside() -> Array[Vector2]:
	return [_home + Vector2(0, WIN_SIZE.y + GAP), _home + Vector2(WIN_SIZE.x + GAP, 0)]


## Róg pola; niżej tylko, gdy coś ważnego by zasłaniał.
func _corner(area: Rect2, avoid: Array, soft: Array) -> Vector2:
	var best := INF
	var out := area.position + CORNER
	for i in DOWN_MAX:
		var at := area.position + CORNER + Vector2(0, DOWN * i)
		var cost := _cost(Rect2(at, WIN_SIZE), area, avoid, soft)
		if cost < best - 1.0:
			best = cost
			out = at
	return out


func _cost(r: Rect2, area: Rect2, avoid: Array, soft: Array) -> float:
	var cost := 0.0 if area.encloses(r) else OUTSIDE
	for a: Rect2 in avoid:
		cost += r.intersection(a.grow(NEAR)).get_area()
		if r.intersects(a.grow(TOUCH)):
			cost += COVERED
	for a: Rect2 in soft:
		cost += r.intersection(a).get_area()
	return cost


## Przy kamerce ciasno: całe pole siatką, im bliżej kamerki, tym lepiej.
func _search(best: float, area: Rect2, avoid: Array, soft: Array) -> void:
	var cam := Rect2(_home, WIN_SIZE)
	var from := cam.get_center()
	for b in _notes():
		var end := area.end - b.size - CORNER
		for y: float in range(int(area.position.y + CORNER.y), int(end.y) + 1, int(GRID)):
			for x: float in range(int(area.position.x + CORNER.x), int(end.x) + 1, int(GRID)):
				var r := Rect2(Vector2(x, y), b.size)
				var gap := from.distance_to(from.clamp(r.position, r.end))
				var cost := APART + gap * FAR
				if cost >= best or r.intersects(cam.grow(GAP)):
					continue
				cost += _cost(r, area, avoid, soft)
				if cost < best - 1.0:
					best = cost
					bubble = b
					_note_at = r.position


func _apply() -> void:
	var e := 1.0 - pow(1.0 - _t, 3.0)
	_win.position = _home - Vector2(0, roundf(IN_DY * (1.0 - e)))
	_win.modulate.a = e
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
