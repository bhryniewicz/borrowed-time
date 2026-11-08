# Przycisk Ręki na dolnym pasku Piwnicy (Piwnica v4 §5: (44, 974), od lewej pierwszy; E4): ikona `icon_hand` ×2 +
# `HAND n/m` (24) w ramce `scab`; pełna Ręka – ramka `bone` (nie `alarm` – to nie zagrożenie).
# Klik → `pressed` (Piwnica woła `open_hand` / `close_hand`). Stan `HAND n/m` ze snapshotu `run.hand`. Nic nie liczy.
class_name HandButton
extends PanelContainer

signal pressed

const AT := Vector2(16, 6)  # w BottomBar (x 28 + 16 = 44)

var _label: Label


func _ready() -> void:
	TutorialHint.tag(self, "hand_button")
	position = AT
	custom_minimum_size = Vector2(176, 68)
	var row := UiBits.hbox(8)
	row.add_child(UiBits.icon(&"icon_hand", 2))
	_label = UiBits.label("", &"LabelTitle")
	_label.uppercase = true
	row.add_child(_label)
	add_child(row)
	RoomBits.clickable(self, func() -> void: pressed.emit())
	show_count(0, 2)


func show_count(n: int, slots: int) -> void:
	_label.text = tr("UI_HAND_BTN_FMT").format({"n": n, "m": slots})
	var full := n >= slots and slots > 0
	add_theme_stylebox_override(&"panel",
		SchemBits.flat(Pal.VOID, 4, Vector4(10, 8, 12, 8), Pal.BONE if full else Pal.SCAB))
