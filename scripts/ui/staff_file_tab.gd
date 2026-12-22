# StaffFileTab – wąski języczek działu przy prawej krawędzi teczki (AKTA PRACOWNIKA): sama ikona. Nazwa, opis i postęp
# w dymku ekranu (`pointed`). Otwarty języczek jest z papieru i łączy się z kartką.
class_name StaffFileTab
extends Control

signal picked(key: String)
signal pointed(key: String, on: bool)

const EDGE := 3.0
const HIDDEN := 24.0  # część wsunięta pod teczkę
const ICON := 48.0

var key := ""
var active := false
var _hot := false


func _init(tab_key: String, tab_size: Vector2) -> void:
	key = tab_key
	name = "Tab_" + tab_key
	size = tab_size
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var ic := UiAssets.boxed(StringName("staff_tab_" + tab_key), Vector2(ICON, ICON))
	ic.position = Vector2(HIDDEN + (tab_size.x - HIDDEN - ICON) * 0.5, (tab_size.y - ICON) * 0.5).round()
	add_child(ic)
	mouse_entered.connect(_point.bind(true))
	mouse_exited.connect(_point.bind(false))


func _point(on: bool) -> void:
	_hot = on
	if on:
		AudioHub.play("ui_hover")
	queue_redraw()
	pointed.emit(key, on)


func set_active(on: bool) -> void:
	active = on
	z_index = 1 if on else 0
	queue_redraw()


func _gui_input(e: InputEvent) -> void:
	var mb := e as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		picked.emit(key)


func _draw() -> void:
	draw_rect(Rect2(6, 6, size.x, size.y), Pal.INK)
	draw_rect(Rect2(Vector2.ZERO, size), Pal.INK)
	var fill: Color = Pal.BONE if active else (Pal.BLOOD if _hot else Pal.SCAB_DARK)
	# otwarta – bez lewej krawędzi (ciąg dalszy kartki)
	var l := 0.0 if active else EDGE
	draw_rect(Rect2(l, EDGE, size.x - l - EDGE, size.y - EDGE * 2.0), fill)
