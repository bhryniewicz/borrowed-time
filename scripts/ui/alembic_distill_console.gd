# AlembicDistillConsole – PROPOZYCJA (23.12.2026), wariant B: pulpit pod wielkim bębnem. Wysuwa się spod belki na
# miejsce liczników i ma dwa klawisze: „ODBIERZ: <kamień>” i „DALEJ · <szansa>%”. Klik, klawisze 1 / 2 albo strzałki i
# zatwierdzenie. Sam wygląd i wybór – decyzję wykonuje rodzic (`chosen`).
class_name AlembicDistillConsole
extends Control

signal chosen(key: String)

const SIZE := Vector2(336, 136)
const AT := Vector2(259, 751)  # środek pulpitu (współrzędne panelu)
const CLIP_TOP := 682.0  # spod tej belki wyjeżdża
const KEY_SIZE := Vector2(300, 56)
const KEY_DY := 27.0
const SLIDE_S := 0.34
const PRESS_S := 0.22
const PRESS_PX := 3.0

var _open := false
var _k := 0.0
var _busy := false
var _cursor := -1
var _body: Control
var _keys: Array[Pad] = []


func setup(panel_x: float) -> void:
	name = "DistillConsole"
	var top := AT.y - SIZE.y * 0.5
	position = Vector2(roundf(panel_x + AT.x - SIZE.x * 0.5), CLIP_TOP)
	size = Vector2(SIZE.x, SIZE.y + top - CLIP_TOP)
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_body = Control.new()
	_body.mouse_filter = Control.MOUSE_FILTER_STOP
	_body.size = SIZE
	add_child(_body)
	_body.add_child(LevelPaper.art(UiAssets.texture(&"distill_console"), Rect2(Vector2.ZERO, SIZE)))
	for i in 2:
		var key := Pad.new()
		key.setup(["take", "more"][i], [&"distill_key_take", &"distill_key_go"][i])
		key.position = (SIZE * 0.5 - KEY_SIZE * 0.5 + Vector2(0, KEY_DY * (1.0 if i == 1 else -1.0))).round()
		key.pressed.connect(_on_key)
		key.pointed.connect(func(k: Pad) -> void: _point(_keys.find(k)))
		_body.add_child(key)
		_keys.append(key)


## `more_text` puste = nie ma już czego destylować (najwyższy kamień): klawisz zgaszony z napisem `none_text`.
func open(take_text: String, more_text: String, none_text: String) -> void:
	_keys[0].fill(take_text, true)
	_keys[1].fill(more_text if more_text != "" else none_text, more_text != "")
	_busy = false
	_open = true
	visible = true
	_point(-1)
	AudioHub.play("stone_press", {"pitch": 1.2, "volume_db": -4.0})


func close() -> void:
	_open = false


func key_node(id: String) -> Control:
	return _keys[0 if id == "take" else 1]


func _process(delta: float) -> void:
	if not visible:
		return
	_k = move_toward(_k, 1.0 if _open else 0.0, delta / SLIDE_S if not Settings.reduce_motion else 1.0)
	var e := 1.0 - pow(1.0 - _k, 3.0)
	_body.position = Vector2(0, roundf(lerpf(-SIZE.y, size.y - SIZE.y, e)))
	if _k <= 0.0 and not _open:
		visible = false


func _point(i: int) -> void:
	_cursor = i
	for k in _keys.size():
		_keys[k].lit = k == i


func _on_key(id: String) -> void:
	if _busy or not _open or _k < 1.0:
		return
	_busy = true
	AudioHub.play("ui_click")
	await get_tree().create_timer(PRESS_S).timeout
	chosen.emit(id)


func _unhandled_input(e: InputEvent) -> void:
	if not _open or _busy:
		return
	var k := e as InputEventKey
	if k != null and k.pressed and not k.echo and k.keycode in [KEY_1, KEY_2]:
		_keys[k.keycode - KEY_1].press()
	elif e.is_action_pressed(&"ui_down") or e.is_action_pressed(&"ui_up"):
		_point(1 if e.is_action_pressed(&"ui_down") and _keys[1].on else 0)
	elif e.is_action_pressed(&"ui_accept") and _cursor >= 0:
		_keys[_cursor].press()
	else:
		return
	get_viewport().set_input_as_handled()


class Pad:
	extends Control

	signal pressed(id: String)
	signal pointed(pad: Pad)

	const ROOM := 268.0

	var on := true
	var lit := false:
		set(v):
			lit = v and on
			_look()

	var _id := ""
	var _down := 0.0
	var _face: Control
	var _art: TextureRect
	var _text: Label

	func setup(id: String, art: StringName) -> void:
		_id = id
		name = "Key_%s" % id
		size = AlembicDistillConsole.KEY_SIZE
		_face = Control.new()
		_face.size = size
		_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_face)
		_art = LevelPaper.art(UiAssets.texture(art), Rect2(Vector2.ZERO, size))
		_face.add_child(_art)
		_text = AlembicDistillLadder._label("", 24, Pal.BONE, Rect2(Vector2.ZERO, size))
		_text.add_theme_color_override(&"font_shadow_color", Pal.INK)
		_text.add_theme_constant_override(&"shadow_offset_x", 2)
		_text.add_theme_constant_override(&"shadow_offset_y", 2)
		_face.add_child(_text)
		mouse_entered.connect(func() -> void:
			if on:
				AudioHub.play("ui_hover")
			pointed.emit(self))
		mouse_exited.connect(func() -> void: lit = false)

	func fill(s: String, enabled: bool) -> void:
		on = enabled
		_text.text = s
		var f := _text.get_theme_font(&"font")
		var fits := f.get_string_size(s.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x <= ROOM
		_text.add_theme_font_size_override(&"font_size", 24 if fits else 16)
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if on else Control.CURSOR_FORBIDDEN
		_look()

	func _look() -> void:
		if _art == null:
			return
		_art.modulate = (Color(1.45, 1.45, 1.45) if lit else Color.WHITE) if on else LevelPaper.shade(0.55)
		var ink := Pal.BONE if lit else Pal.BONE_SHADE
		_text.add_theme_color_override(&"font_color", ink if on else Pal.FLESH_DARK)

	func press() -> void:
		if not on:
			AudioHub.play("ui_error")
			return
		_down = 0.16
		_face.position.y = AlembicDistillConsole.PRESS_PX
		pressed.emit(_id)

	func _process(delta: float) -> void:
		if _down > 0.0:
			_down -= delta
			_face.position.y = AlembicDistillConsole.PRESS_PX if _down > 0.0 else 0.0

	func _gui_input(e: InputEvent) -> void:
		var mb := e as InputEventMouseButton
		if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			accept_event()
			press()
