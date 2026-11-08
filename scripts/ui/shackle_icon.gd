# ShackleIcon (M9, L6, perki/03 §8 rodzaj `shackle`): kafel ikony Kajdan w rzędzie pod `YEARS n / 100`.
# Zwykłe Kajdany: ikona 16×16 ×2 w ramce 3 px `blood` (tło `void-2`); Ostatnie: 24×24 ×2 w ramce `alarm`
# (większe, pierwsze w rzędzie). Podpowiedź: nazwa, efekt liczbami, `BREAK · 12 YEARS` / `CANNOT BE BROKEN`.
# Dane: słownik Kajdan ze stanu (`id`, `name_key`, `desc_key`, `desc_args`, `icon`, `tag`, `is_final`) – nic nie liczy.
# Zatrzask `shackle_lock_<klucz>` (Animator) – `play_lock()` po założeniu; reduce_motion: od razu statyczna ikona.
class_name ShackleIcon
extends PanelContainer

const LOCK_PAD := Vector2(2, 2)  # kadr zatrzasku = ikona + 2 px (Animator, Q-171)

var data: Dictionary = {}
var break_price := 0
var _icon: TextureRect
var _hold: Control


func _init(d: Dictionary = {}, price := 0) -> void:
	data = d
	break_price = price
	mouse_filter = Control.MOUSE_FILTER_STOP
	var final := bool(d.get("is_final", false))
	add_theme_stylebox_override(&"panel", SchemBits.flat(Pal.VOID_2, 3, Vector4(5, 5, 5, 5),
		Pal.ALARM if final else Pal.BLOOD))
	_icon = UiAssets.sprite(ShackleBits.icon_id(d), ShackleBits.ICON_SCALE)
	_hold = Control.new()  # bez układu – zatrzask leży nad ikoną
	_hold.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hold.custom_minimum_size = _icon.custom_minimum_size
	_hold.add_child(_icon)
	add_child(_hold)


## Zatrzask po założeniu (`shackle_picked`, Q-172): `shackle_lock_<klucz>` – kadr ikona + 2 px z każdej strony, ×2;
## po końcu statyczna ikona. reduce_motion – od razu ikona.
func play_lock() -> void:
	var a := ShackleBits.oneshot(_hold, ShackleBits.lock_anim(data), -LOCK_PAD * ShackleBits.ICON_SCALE,
		ShackleBits.ICON_SCALE, func() -> void: _icon.visible = true)
	if a != null:
		_icon.visible = false


func _ready() -> void:
	TutorialHint.tag(self, "shackles")
	tooltip_text = ShackleBits.tooltip(data, break_price)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		tooltip_text = ShackleBits.tooltip(data, break_price)
