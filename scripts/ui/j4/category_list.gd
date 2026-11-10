# CategoryListJ4 (Piwnica J4, prawy panel – pakiet J4-P, 09.11.2026): lista otwartej kategorii w miejscu siatki kart.
# Wzorzec: Screens/cellar-j4/flow-02-cellar-build.webp i helpers.webp – nagłówek y 444…487: przycisk `‹ BACK`
# (91×37: ink 3, ramka flesh-dark 2, wnętrze void-2, cień 6; Silkscreen 16) i tytuł kategorii z prawej (Silkscreen 24
# bone); pod spodem przewijana lista = dotychczasowa zawartość zakładek prawego panelu (MachinesTab, CrystalsTab,
# HelpersTab, EnvelopesTab, DemonTab) – węzły instancjonowane bez zmian. UI tylko czyta – listy same wołają GameAPI.
class_name CategoryListJ4
extends Control

signal back_pressed

const W := 324
const HEAD_H := 44
const BACK := Vector2(91, 37)

var _back: Control
var _back_label: Label
var _title: Label
var _scroll: ScrollContainer
var _box: VBoxContainer
var _title_key := ""
var _hover := false


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_back = Control.new()
	_back.name = "Back"
	_back.custom_minimum_size = BACK + Vector2(6, 6)
	_back.size = _back.custom_minimum_size
	_back.mouse_filter = Control.MOUSE_FILTER_STOP
	_back.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_back.draw.connect(_draw_back)
	_back.gui_input.connect(_on_back_input)
	_back.mouse_entered.connect(func() -> void:
		_hover = true
		_back.queue_redraw())
	_back.mouse_exited.connect(func() -> void:
		_hover = false
		_back.queue_redraw())
	add_child(_back)
	_back_label = UiBits.label("", &"LabelLabel", Pal.BONE)
	_back_label.uppercase = true
	_back_label.position = Vector2(30, 0)
	_back_label.size = Vector2(BACK.x - 34, BACK.y)
	_back.add_child(_back_label)
	_title = UiBits.label("", &"LabelTitle", Pal.BONE)
	_title.uppercase = true
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_title.position = Vector2(BACK.x + 12, 0)
	_title.size = Vector2(W - BACK.x - 12, BACK.y)
	add_child(_title)
	_scroll = ScrollContainer.new()
	_scroll.name = "Scroll"
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER  # wzorzec bez paska; kółko myszy
	_scroll.position = Vector2(0, HEAD_H + 12)
	add_child(_scroll)
	_box = UiBits.vbox(12)
	_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_box)


func _ready() -> void:
	_back_label.text = tr("UI_BACK")
	resized.connect(_fit)
	_fit()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and _back_label != null:
		_back_label.text = tr("UI_BACK")
		if _title_key != "":
			_title.text = tr(_title_key)


func _fit() -> void:
	_scroll.size = Vector2(W, maxf(0.0, size.y - _scroll.position.y))


## Pokazuje listę: tytuł (klucz) i węzły zawartości (dzieci przenoszone do listy; poprzednie wracają do `keep`).
func show_list(title_key: String, nodes: Array[Control], keep: Node) -> void:
	_title_key = title_key
	_title.text = tr(title_key)
	for c in _box.get_children():
		_box.remove_child(c)
		keep.add_child(c)
		(c as Control).visible = false
	for n: Control in nodes:
		if n.get_parent() != null:
			n.get_parent().remove_child(n)
		_box.add_child(n)
		n.visible = true
	_scroll.scroll_vertical = 0


func _on_back_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb != null and mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
		_back.accept_event()
		back_pressed.emit()


func _draw_back() -> void:
	var r := Rect2(Vector2.ZERO, BACK)
	_back.draw_rect(Rect2(Vector2(6, 6), BACK), Pal.INK)
	_back.draw_rect(r, Pal.INK)
	_back.draw_rect(r.grow(-3), Pal.BONE_SHADE if _hover else Pal.FLESH_DARK)
	_back.draw_rect(r.grow(-5), Pal.VOID_2)
	# szewron ‹ (pikselowy, kwadraty 2×2) przed napisem: grot w (12, środek)
	var cy := roundf(BACK.y / 2.0) - 1
	for k in 4:
		_back.draw_rect(Rect2(12 + k * 2, cy - k * 2, 2, 2), Pal.BONE)
		_back.draw_rect(Rect2(12 + k * 2, cy + k * 2, 2, 2), Pal.BONE)
