# SummaryGambleField – jedno pole decyzji na aneksie raportu (propozycja, 23.12.2026): duże słowo, pod nim skutek
# liczbami. Klik w całe pole (albo Enter przy fokusie) wybiera; wskazane pole dostaje ramkę i blady ślad pieczęci jak
# druki wyboru, a po wyborze spada na nie stempel firmy. Tylko wygląd – wybór zgłasza sygnał.
class_name SummaryGambleField
extends Control

signal pressed
signal hit  # stempel uderzył

const WORD_PX := 34
const SUB_PX := 21
const WORD := Rect2(0, 21, 254, 44)
const SUB := Rect2(0, 63, 254, 30)
const TILT := -5.0
const PAD := 5.0
const FALL_S := 0.14
const FALL_FROM := 2.2
const GHOST_A := 0.2
const OFF_A := 0.4  # pole, którego nie wybrano
const UNDER_A := 0.16  # napis pod pieczęcią

var active := false:
	set(v):
		active = v
		focus_mode = Control.FOCUS_ALL if v else Control.FOCUS_NONE
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if v else Control.CURSOR_ARROW
		_refresh()
var _hover := false
var _stamped := false
var _stamp: TextureRect
var _words := Control.new()


func _init(r: Rect2, word: String, sub: String) -> void:
	position = r.position
	size = r.size
	_words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_words)
	for d: Array in [[word, WORD_PX, true, Pal.INK, WORD], [sub, SUB_PX, false, Pal.SCAB, SUB]]:
		var l := LevelPaper.ink(d[0], d[1], d[3], d[4], HORIZONTAL_ALIGNMENT_CENTER)
		DocFont.apply(l, d[1], d[2])
		_words.add_child(l)
	_stamp = LevelPaper.stamp(Rect2(Vector2.ZERO, r.size).grow(-PAD), TILT)
	_stamp.visible = false
	add_child(_stamp)
	mouse_entered.connect(_point.bind(true))
	mouse_exited.connect(_point.bind(false))
	focus_entered.connect(_refresh)
	focus_exited.connect(_refresh)


func _point(on: bool) -> void:
	_hover = on
	if on and active:
		AudioHub.play("ui_hover")
	_refresh()


func _lit() -> bool:
	return active and (_hover or has_focus())


func _refresh() -> void:
	if not _stamped and _stamp != null:
		_stamp.visible = _lit()
		_stamp.modulate.a = GHOST_A
	queue_redraw()


func _draw() -> void:
	if _lit():
		SurvivorForm.draw_field(self)


func _gui_input(e: InputEvent) -> void:
	var mb := e as InputEventMouseButton
	var click := mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT
	if active and (click or e.is_action_pressed(&"ui_accept")):
		accept_event()
		pressed.emit()


## Wybrane: pieczęć spada na pole.
func stamp() -> void:
	_stamped = true
	_stamp.visible = true
	fall(_stamp, func() -> void:
		_words.modulate.a = UNDER_A
		hit.emit())


func reject() -> void:
	create_tween().tween_property(self, "modulate:a", OFF_A, 0.0 if Settings.reduce_motion else 0.2)


## Odcisk (pivot w środku) spada na papier; `done` w chwili uderzenia.
static func fall(n: Control, done: Callable) -> void:
	n.visible = true
	n.modulate.a = 1.0
	if Settings.reduce_motion:
		done.call()
		return
	n.scale = Vector2.ONE * FALL_FROM
	n.modulate.a = 0.0
	var tw := n.create_tween()
	tw.tween_property(n, "scale", Vector2.ONE, FALL_S).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(n, "modulate:a", 1.0, FALL_S * 0.6)
	tw.tween_callback(func() -> void:
		AudioHub.play("stamp_hit")
		done.call())
