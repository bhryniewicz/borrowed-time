# AlembicDistillKeys – dwa klawisze w dolnej belce wielkiego bębna destylacji: dłoń z kryształem (bierz) i alembik
# (destyluj). Bez napisów, tekst tylko w dymku (autor 24.12.2026); część maszyny, nie osobne okno. W czasie losowania
# zgaszone, po zatrzymaniu zapalają się. Klik, klawisze 1 / 2 albo strzałki i zatwierdzenie. Sam wygląd i wybór –
# decyzję wykonuje AlembicDistillFlow (`chosen`).
class_name AlembicDistillKeys
extends Control

signal chosen(id: String)

const IDS: Array[String] = ["take", "more"]
const TEXTS: Array[String] = ["UI_DISTILL_KEY_TAKE", "UI_DISTILL_KEY_MORE"]
const KEY_SIZE := Vector2(160, 64)  # grafika z cieniem
const KEY_AT: Array[Vector2] = [Vector2(-82, 159), Vector2(82, 159)]  # środki gniazd od środka bębna
const ICONS: Array[StringName] = [&"distill_ico_take", &"distill_ico_go"]
const ICON_AT := Rect2(44, 8, 72, 48)  # komórka 2 px
const PRESS_S := 0.16
const PRESS_PX := 3.0
const OFF_DIM := 0.6

var _on := false
var _cursor := -1
var _keys: Array[Pad] = []


func _init() -> void:
	name = "Keys"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in 2:
		var pad := Pad.new()
		pad.setup(IDS[i], TEXTS[i], [&"distill_key_take", &"distill_key_go"][i], ICONS[i])
		pad.position = KEY_AT[i] - KEY_SIZE * 0.5
		pad.pressed.connect(_on_key)
		pad.pointed.connect(func(k: Pad) -> void: _point(_keys.find(k)))
		add_child(pad)
		_keys.append(pad)


func is_open() -> bool:
	return _on


## Zapala klawisze i czeka na wybór.
func open() -> void:
	_on = true
	for k in _keys:
		k.on = true
	_point(-1)
	AudioHub.play("stone_press", {"pitch": 1.2, "volume_db": -4.0})


func close() -> void:
	_on = false
	for k in _keys:
		k.on = false


## Zatwierdzenie wskazanego klawisza.
func accept() -> void:
	if _on and _cursor >= 0:
		_keys[_cursor].press()


func key(id: String) -> Pad:
	return _keys[IDS.find(id)]


func _point(i: int) -> void:
	_cursor = i
	for k in _keys.size():
		_keys[k].lit = k == i


func _on_key(id: String) -> void:
	if not _on:
		return
	close()
	AudioHub.play("ui_click")
	await get_tree().create_timer(PRESS_S).timeout
	chosen.emit(id)


func _unhandled_input(e: InputEvent) -> void:
	if not _on or not is_visible_in_tree():
		return
	var k := e as InputEventKey
	if k != null and k.pressed and not k.echo and k.keycode in [KEY_1, KEY_2]:
		_keys[k.keycode - KEY_1].press()
	elif e.is_action_pressed(&"ui_right") or e.is_action_pressed(&"ui_left"):
		_point(1 if e.is_action_pressed(&"ui_right") else 0)
	elif e.is_action_pressed(&"ui_accept") and _cursor >= 0:
		accept()
	else:
		return
	get_viewport().set_input_as_handled()


class Pad:
	extends Control

	signal pressed(id: String)
	signal pointed(pad: Pad)

	var on := false:
		set(v):
			on = v
			_look()
	var lit := false:
		set(v):
			lit = v
			_look()

	var _id := ""
	var _down := 0.0
	var _face: Control
	var _art: TextureRect
	var _icon: TextureRect

	func setup(id: String, text: String, art: StringName, icon: StringName) -> void:
		_id = id
		name = "Key_%s" % id
		size = AlembicDistillKeys.KEY_SIZE
		_face = Control.new()
		_face.size = size
		_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_face)
		_art = LevelPaper.art(UiAssets.texture(art), Rect2(Vector2.ZERO, size))
		_face.add_child(_art)
		_icon = LevelPaper.art(UiAssets.texture(icon), AlembicDistillKeys.ICON_AT)
		_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_face.add_child(_icon)
		tooltip_text = text
		mouse_entered.connect(func() -> void:
			if on:
				AudioHub.play("ui_hover")
				pointed.emit(self))
		mouse_exited.connect(func() -> void: lit = false)
		_look()

	func _look() -> void:
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if on else Control.CURSOR_ARROW
		if _icon == null:
			return
		_art.modulate = LevelPaper.shade(AlembicDistillKeys.OFF_DIM) if not on \
			else (Color(1.45, 1.45, 1.45) if lit else Color.WHITE)
		_icon.modulate = Color.WHITE if on else LevelPaper.shade(AlembicDistillKeys.OFF_DIM)

	func press() -> void:
		if not on:
			return
		_down = AlembicDistillKeys.PRESS_S
		_face.position.y = AlembicDistillKeys.PRESS_PX
		pressed.emit(_id)

	func _process(delta: float) -> void:
		if _down > 0.0:
			_down -= delta
			_face.position.y = AlembicDistillKeys.PRESS_PX if _down > 0.0 else 0.0

	func _gui_input(e: InputEvent) -> void:
		var mb := e as InputEventMouseButton
		if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			accept_event()
			press()
