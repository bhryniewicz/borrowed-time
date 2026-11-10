# Drobne klocki Piwnicy J4 (pakiet J4-F): faza demona (D183, `run.demon_phase`), etykiety, kwadracik „coś czeka”.
# Nic nie liczy reguł.
class_name J4Bits
extends RefCounted


## Faza demona 1–3 ze snapshotu (`run.demon_phase`, API.md §4.11 – mapowanie z etapu Niepokoju robi DemonSystem).
static func demon_phase(snap: Dictionary) -> int:
	return clampi(int(snap.get("demon_phase", 1)), 1, 3)


## Id grafiki awatara: miniatura fazy v7 (`j4f_demon_mini_<nastrój>_p<n>`); krew ograniczona – `_reduced`
## (krwawe dziąsła fazy 2–3, F4), gdy jest.
static func demon_mini(phase: int, speaking := false) -> StringName:
	return UiAssets.blood_variant(StringName("j4f_demon_mini_%s_p%d" % ["speaking" if speaking else "neutral",
		clampi(phase, 1, 3)]))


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
