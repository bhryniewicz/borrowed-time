# AlembicDistillKeys – jedyne dwa przyciski panelu destylacji, obok siebie w gniazdach pod zegarem (autor 24.12.2026):
# dłoń z kryształem (bierz – kamień w miedzi) i alembik (destyluj – zielona emalia w miedzi). Bez napisów; co robi
# przycisk, mówi dymek (`tooltip_text`, wygląd UiTip), także gdy jest niedostępny. Grafika z three.js, cztery stany:
# spoczynek, wskazany, wciśnięty, niedostępny (`distill_key_<id>_<stan>`). W czasie losowania niedostępne, po
# zatrzymaniu zapalają się. Klik, klawisze 1 / 2 albo strzałki i zatwierdzenie. Sam wygląd i wybór – decyzję wykonuje
# AlembicDistillFlow (`chosen`).
class_name AlembicDistillKeys
extends Control

signal chosen(id: String)

const IDS: Array[String] = ["take", "more"]
const TEXTS: Array[String] = ["UI_DISTILL_KEY_TAKE_TIP", "UI_DISTILL_KEY_MORE_TIP"]
const KEY_SIZE := Vector2(160, 112)  # grafika z cieniem
const HIT := Rect2(11, 10, 138, 92)  # klikalne gniazdo w grafice
const KEY_AT: Array[Vector2] = [Vector2(181, 771), Vector2(338, 771)]  # środki gniazd (px panelu)
const ART: Array[String] = ["distill_key_take_", "distill_key_go_"]
const ICONS: Array[StringName] = [&"distill_ico_take", &"distill_ico_go"]
const ICON_AT := Rect2(15, 10, 108, 72)  # komórka 3 px (układ gniazda)
const PRESS_S := 0.16
const PRESS_PX := 3.0
const OFF_DIM := 0.62

var _on := false
var _cursor := -1
var _keys: Array[Pad] = []


func _init() -> void:
	name = "Keys"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in 2:
		var pad := Pad.new()
		pad.setup(IDS[i], TEXTS[i], ART[i], ICONS[i])
		pad.position = KEY_AT[i] - KEY_SIZE * 0.5 + HIT.position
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
	var _states: Dictionary = {}
	var _art: TextureRect
	var _icon: TextureRect

	func setup(id: String, text: String, art: String, icon: StringName) -> void:
		_id = id
		name = "Key_%s" % id
		size = AlembicDistillKeys.HIT.size
		for st: String in ["idle", "hover", "down", "off"]:
			_states[st] = UiAssets.texture(StringName(art + st))
		_art = LevelPaper.art(null, Rect2(-AlembicDistillKeys.HIT.position, AlembicDistillKeys.KEY_SIZE))
		add_child(_art)
		_icon = LevelPaper.art(UiAssets.texture(icon), AlembicDistillKeys.ICON_AT)
		_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		add_child(_icon)
		tooltip_text = text
		mouse_entered.connect(func() -> void:
			if on:
				AudioHub.play("ui_hover")
				pointed.emit(self))
		mouse_exited.connect(func() -> void: lit = false)
		_look()

	func state() -> String:
		if _down > 0.0:
			return "down"
		return "off" if not on else ("hover" if lit else "idle")

	func _look() -> void:
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if on else Control.CURSOR_ARROW
		if _icon == null:
			return
		var st := state()
		var dy := AlembicDistillKeys.PRESS_PX if st == "down" else 0.0
		_art.texture = _states[st]
		_art.position.y = dy - AlembicDistillKeys.HIT.position.y
		_icon.position.y = AlembicDistillKeys.ICON_AT.position.y + dy
		_icon.modulate = LevelPaper.shade(AlembicDistillKeys.OFF_DIM) if st == "off" else Color.WHITE

	func press() -> void:
		if not on:
			return
		_down = AlembicDistillKeys.PRESS_S
		pressed.emit(_id)
		_look()

	func _process(delta: float) -> void:
		if _down > 0.0:
			_down -= delta
			if _down <= 0.0:
				_look()

	func _gui_input(e: InputEvent) -> void:
		var mb := e as InputEventMouseButton
		if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			accept_event()
			press()
