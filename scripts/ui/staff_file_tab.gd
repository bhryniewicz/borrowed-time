# StaffFileTab – zakładka działu wystająca z prawej strony teczki (AKTA PRACOWNIKA): nazwa gałęzi, `n/max` kupionych
# i kwadrat `blood`, gdy coś w niej można kupić od razu. Otwarta zakładka jest z papieru i łączy się z arkuszem.
class_name StaffFileTab
extends Control

signal picked(key: String)

const EDGE := 3.0

var key := ""
var active := false
var _name: Label
var _count: Label
var _can_buy := false
var _hot := false


func _init(tab_key: String, tab_size: Vector2, pad_l: float) -> void:
	key = tab_key
	name = "Tab_" + tab_key
	size = tab_size
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_name = StaffFileBits.silk(StaffFileBits.branch_name(tab_key), 16, Pal.FLESH)
	_name.position = Vector2(pad_l, 0)
	_name.size = Vector2(tab_size.x - pad_l - 8, tab_size.y * 0.5 - 6)
	_name.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	add_child(_name)
	_count = StaffFileBits.silk("", 24, Pal.BONE_SHADE)
	_count.position = Vector2(pad_l, tab_size.y * 0.5)
	_count.size = Vector2(tab_size.x - pad_l - 8, tab_size.y * 0.5 - 4)
	_count.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	add_child(_count)
	mouse_entered.connect(func() -> void:
		_hot = true
		AudioHub.play("ui_hover")
		queue_redraw())
	mouse_exited.connect(func() -> void:
		_hot = false
		queue_redraw())
	gui_input.connect(func(e: InputEvent) -> void:
		var mb := e as InputEventMouseButton
		if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			accept_event()
			picked.emit(key))


func apply(owned: int, total: int, can_buy: bool, is_active: bool) -> void:
	active = is_active
	_can_buy = can_buy
	_count.text = "%d/%d" % [owned, total]
	_name.add_theme_color_override(&"font_color", Pal.SCAB if active else Pal.FLESH)
	_count.add_theme_color_override(&"font_color", Pal.VOID if active else Pal.BONE_SHADE)
	z_index = 1 if active else 0
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(6, 6, size.x, size.y), Pal.INK)
	draw_rect(Rect2(Vector2.ZERO, size), Pal.INK)
	var fill: Color = Pal.BONE_SHADE if active else (Pal.SCAB if _hot else Pal.SCAB_DARK)
	# otwarta – bez lewej krawędzi (ciąg dalszy arkusza)
	var l := 0.0 if active else EDGE
	draw_rect(Rect2(l, EDGE, size.x - l - EDGE, size.y - EDGE * 2.0), fill)
	if _can_buy:
		var m := Rect2(size.x - 34, size.y * 0.5 + 6, 16, 16)
		draw_rect(m.grow(2), Pal.INK)
		draw_rect(m, Pal.BLOOD if active else Pal.ALARM)
