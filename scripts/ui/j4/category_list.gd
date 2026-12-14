# CategoryListJ4 (Piwnica J4, prawy panel – pakiet J4-P, 09.11.2026): lista otwartej kategorii w miejscu siatki kart.
# Wzorzec: Screens/cellar-j4/flow-02-cellar-build.webp i helpers.webp – nagłówek: przycisk `‹ BACK` (15.11:
# PlaqueButton 64 px bez lampki, napis 16 – wyjątek panelu 372 px) i tytuł kategorii z prawej (Silkscreen 24
# bone); pod spodem przewijana lista = dotychczasowa zawartość zakładek prawego panelu (MachinesTab, CrystalsTab,
# HelpersTab, EnvelopesTab, DemonTab) – węzły instancjonowane bez zmian. UI tylko czyta – listy same wołają GameAPI.
class_name CategoryListJ4
extends Control

signal back_pressed

const W := 300  # domyślna szerokość; w panelu = obszar slotów kart ramy (rama 19.11.2026), rozmiar ustawia rodzic
const HEAD_H := 70

var _back: PlaqueButton
var _title: Label
var _scroll: ScrollContainer
var _box: VBoxContainer
var _title_key := ""


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_back = PlaqueButton.make_plain("", Vector2(0, 64))
	_back.name = "Back"
	_back.text_style = &"LabelLabel"
	_back.focus_mode = Control.FOCUS_NONE
	_back.pressed.connect(func() -> void: back_pressed.emit())
	add_child(_back)
	_title = UiBits.label("", &"LabelTitle", Pal.BONE)
	_title.uppercase = true
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_title.position = Vector2(0, 0)
	_title.size = Vector2(W, HEAD_H - PlaqueButton.SHADOW)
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
	_back.text = "‹ " + tr("UI_BACK")
	resized.connect(_fit)
	_fit()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and _back != null:
		_back.text = "‹ " + tr("UI_BACK")
		if _title_key != "":
			_title.text = tr(_title_key)


func _fit() -> void:
	var w := size.x if size.x > 0.0 else float(W)
	_title.size = Vector2(w, HEAD_H - PlaqueButton.SHADOW)
	_scroll.size = Vector2(w, maxf(0.0, size.y - _scroll.position.y))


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
