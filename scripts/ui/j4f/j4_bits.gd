# Drobne klocki Piwnicy J4 (pakiet J4-F): etykiety, kwadracik „coś czeka”.
# Nic nie liczy reguł.
class_name J4Bits
extends RefCounted


static func label(text: String, variation: StringName = &"LabelLabel", color: Variant = null) -> Label:
	var l := UiBits.label(text, variation, color)
	l.uppercase = true
	return l


## Kwadracik „coś czeka” (6×6 w ramce ink 2) – tylko kształt + kolor `blood` (alarm zostaje dla zagrożenia).
static func waiting_dot() -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(10, 10)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var o := ColorRect.new()
	o.color = Pal.INK
	o.size = Vector2(10, 10)
	o.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(o)
	var i := ColorRect.new()
	i.color = Pal.BLOOD
	i.position = Vector2(2, 2)
	i.size = Vector2(6, 6)
	i.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(i)
	return c


## Klik lewym przyciskiem w kontrolkę (bez Button – kontrolka ma swój wygląd).
static func clickable(c: Control, on_click: Callable) -> void:
	RoomBits.clickable(c, on_click)
