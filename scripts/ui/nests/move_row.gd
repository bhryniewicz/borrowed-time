# Pozycja MIEJSCE na druku stojącej Maszyny, nad rozbiórką (27.12.2026): pole PRZENIEŚ (akcja `move_machine`, za darmo).
# Klik = `asked` – karta się zamyka, a gniazdo wskazuje się w sali (place_mode.gd). Poza przygotowaniami szare pole
# z powodem z logiki. Wygląd pól jak w MachineSheetDismantle.
extends MachineSheetDismantle

const ROW := Vector2(474, 50)
const MOVE_FIELD := Rect2(316, 9, 158, 36)
const HEAD_AT := Rect2(0, 6, 300, 24)
const LINE_AT := Rect2(0, 28, 300, 18)


func _init() -> void:
	super._init()
	name = "Move"
	size = ROW


func _rebuild() -> void:
	UiBits.clear(self)
	_hot = null
	visible = not _act.is_empty()
	add_child(LevelPaper.rect(RULE, Color(Pal.SCAB, RULE_A)))
	_label(tr("UI_NEST_SHEET_HEAD"), HEAD_PX, true, Pal.INK, HEAD_AT)
	_label(tr("UI_NEST_SHEET_FREE"), LINE_PX, false, Pal.SCAB_DEEP, LINE_AT)
	var why := tr("WHY_%s" % str(_act.get("why_disabled", "busy")).to_upper())
	_field("Field", tr("UI_NEST_SHEET_MOVE") if enabled() else why, MOVE_FIELD, false, asked.emit)
