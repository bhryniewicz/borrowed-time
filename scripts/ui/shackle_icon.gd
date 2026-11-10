# ShackleIcon (M9, L6, perki/03 §8 rodzaj `shackle`): kafel ikony Kajdan w rzędzie pod `YEARS n / 100`.
# Zwykłe Kajdany: kafel v3 (192×192, `icon_shackle_<id>`) w kadrze 32 px w ramce 3 px `blood` (tło `void-2`);
# Ostatnie: 48 px w ramce `alarm` (większe, pierwsze w rzędzie). Filtr liniowy na kaflu (ilustracja v3).
# Podpowiedź: nazwa, efekt liczbami, `BREAK · 12 YEARS` / `CANNOT BE BROKEN`.
# Dane: słownik Kajdan ze stanu (`id`, `name_key`, `desc_key`, `desc_args`, `icon`, `tag`, `is_final`) – nic nie liczy.
# Zatrzask `shackle_lock_<klucz>` (Animator) – `play_lock()` po założeniu; reduce_motion: od razu statyczna ikona.
class_name ShackleIcon
extends PanelContainer

## Kadr zatrzasku = ikona + 2 px starego rysunku z każdej strony (Animator, Q-171) – ułamek kadru ikony 16 / 24.
const LOCK_PAD := 2.0 / 16.0
const LOCK_PAD_FINAL := 2.0 / 24.0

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
	var px := float(ShackleBits.HUD_FINAL_PX if final else ShackleBits.HUD_PX)
	_icon = UiAssets.boxed(ShackleBits.icon_id(d), Vector2(px, px))
	_hold = Control.new()  # bez układu – zatrzask leży nad ikoną
	_hold.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hold.custom_minimum_size = _icon.custom_minimum_size
	_hold.add_child(_icon)
	add_child(_hold)


## Zatrzask po założeniu (`shackle_picked`, Q-172): `shackle_lock_<klucz>` – kadr ikona + 1/8 z każdej strony;
## po końcu statyczna ikona. reduce_motion – od razu ikona.
func play_lock() -> void:
	var px := _icon.size
	var pad := LOCK_PAD_FINAL if bool(data.get("is_final", false)) else LOCK_PAD
	var a := ShackleBits.oneshot(_hold, ShackleBits.lock_anim(data), -px * pad, ShackleBits.ICON_SCALE,
		func() -> void: _icon.visible = true, px * (1.0 + 2.0 * pad))
	if a != null:
		_icon.visible = false


func _ready() -> void:
	TutorialHint.tag(self, "shackles")
	tooltip_text = ShackleBits.tooltip(data, break_price)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		tooltip_text = ShackleBits.tooltip(data, break_price)
