# Pasek przejść ekranów pomieszczeń M6 (.rm-nav makiet ScreenChoir/ScreenAlembic): `< BACKROOM · THE CHOIR ·
# THE ALEMBIC · HOOKS & FURNACE · CHAPEL · ESC`, bieżący `primary`. Klik innego: `close` (→ close_screen, powrót na
# mapę), potem `open_room {room}` z available_actions, gdy włączona (jak Kaplica). Nic nie liczy.
class_name M6Nav
extends RefCounted


## Dodaje pasek do `owner` (pole 1416×960) wyśrodkowany 22 px nad dolną krawędzią.
static func build(owner: Control, current: StringName, nav: Array, close: Callable) -> Control:
	var row := UiBits.hbox(8)
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	for n: Array in nav:
		var id: StringName = n[0]
		var b := RoomBits.small_button(TranslationServer.translate(n[1]), id == current)
		if id != current:
			b.pressed.connect(func() -> void:
				close.call()
				if id != &"backroom":
					SurvivorBits.decide(SurvivorBits.find(SurvivorBits.actions(), ["open_room"], {"room": String(id)})))
		row.add_child(b)
	row.add_child(UiBits.label(TranslationServer.translate("UI_ESC"), &"LabelLabel", Pal.FLESH_DARK))
	owner.add_child(row)
	row.reset_size()
	row.position = Vector2(roundf((RoomBits.FIELD.x - row.size.x) * 0.5),
		RoomBits.FIELD.y - RoomBits.NAV_BOTTOM - row.size.y)
	return row
