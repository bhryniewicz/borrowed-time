# StaffFileTab – zakładka działu przy prawej krawędzi okładki (AKTA PRACOWNIKA): sama ikona. Nazwa, opis i postęp
# w dymku ekranu (`pointed`). Otwarta jest z tego samego arkusza co kartka (ciąg dalszy, bez szwu, naddarty skraj)
# i nachodzi na brzeg okładki; pozostałe wystają spod niej, z tej samej tkaniny w barwie sztandaru, z postrzępionym
# końcem. Atlas `staff_file_tabs` (gen_staff_file.py: tabs): kolumna = kształt (`shape`, numer zakładki – papier
# pasuje do jej wysokości na kartce), wiersz = stan.
class_name StaffFileTab
extends Control

signal picked(key: String)
signal pointed(key: String, on: bool)

const HIDDEN := 22.0  # część wsunięta pod okładkę
const ICON := 52.0
const ICON_X := 54.0  # środek ikony: połowa papieru między okładką a postrzępionym skrajem
const CELL := Vector2(144, 96)  # pole atlasu i zakładka w nim (gen_staff_file.py: CELL, CELL_AT)
const CELL_AT := Vector2(16, 6)
const SHAPES := 8

var key := ""
var active := false
var shape := 0
var _hot := false
var _icon: TextureRect


func _init(tab_key: String, tab_size: Vector2) -> void:
	key = tab_key
	name = "Tab_" + tab_key
	size = tab_size
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_icon = UiAssets.boxed(StringName("staff_tab_" + tab_key), Vector2(ICON, ICON))
	_icon.position = Vector2(ICON_X - ICON * 0.5, (tab_size.y - ICON) * 0.5).round()
	add_child(_icon)
	mouse_entered.connect(_point.bind(true))
	mouse_exited.connect(_point.bind(false))
	_paint()


func _point(on: bool) -> void:
	_hot = on
	if on:
		AudioHub.play("ui_hover")
	_paint()
	pointed.emit(key, on)


func set_active(on: bool) -> void:
	active = on
	z_index = 1 if on else 0
	_paint()


func _paint() -> void:
	_icon.self_modulate = Color.WHITE if active or _hot else Pal.BONE_SHADE
	queue_redraw()


func _gui_input(e: InputEvent) -> void:
	var mb := e as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		picked.emit(key)


func _draw() -> void:
	var row := 2 if active else (1 if _hot else 0)
	var src := Rect2(Vector2(shape % SHAPES, row) * CELL, CELL)
	draw_texture_rect_region(UiAssets.texture(&"staff_file_tabs"), Rect2(-CELL_AT, CELL), src)
