# Wspólne klocki UI (dawniej ekrany Zaplecza – usunięte 22.12.2026): cena z ikoną waluty, mała tabliczka-przycisk,
# czas `m:ss`, klikalna kontrolka. Kolory tylko Pal / Theme; teksty podaje wołający (tr()). Nic nie liczy.
class_name RoomBits
extends RefCounted

## Cena (ikona waluty + liczba) w wierszu; `poor` → liczba `alarm` (F9: zawsze liczbą).
static func price_row(currency: String, price: int, variation: StringName = &"LabelLabel", poor := false,
		dark := false, icon_scale := 2) -> HBoxContainer:
	var row := UiBits.hbox(6)
	row.add_child(UiBits.currency_icon(currency, false, icon_scale))
	var l := UiBits.label(str(price), variation)
	if poor:
		l.add_theme_color_override(&"font_color", Pal.ALARM)
	elif dark:
		l.add_theme_color_override(&"font_color", Pal.VOID)
	row.add_child(l)
	return row


## Przycisk w dymkach (Maszyna, pomocnik) = PlaqueButton 64 px (15.11: nowa tabliczka
## wszędzie); `primary` – wyróżniona (lampka świeci).
static func small_button(text: String, primary := false) -> PlaqueButton:
	var b := PlaqueButton.make(text, Vector2(0, 64), primary)
	b.focus_mode = Control.FOCUS_NONE
	return b


## Czas `m:ss` z sekund (wyświetlanie wartości z snapshotu).
static func mmss(s: float) -> String:
	return Hourglass.format_seconds(maxi(0, ceili(s)))


## Wskaźnik myszy „ręka” i odbieranie kliknięć na kontrolce-obrazku.
static func clickable(c: Control, on_click: Callable) -> void:
	c.mouse_filter = Control.MOUSE_FILTER_STOP
	c.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	c.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and (e as InputEventMouseButton).pressed \
				and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			c.accept_event()
			on_click.call())
