# StayCard – jedna karta ekranu „Co dalej?” (StayScreen, autor 24.12.2026): arkusz ChoiceSheet, na zdjęciu metka
# z numerem piętra, pod nim tytuł i wiersze „podpis … wartość”.
# Oferta: {doc, photo, tag, name, rows: [{head, value}], note?} – teksty gotowe, karta nic nie liczy.
class_name StayCard
extends StaySheet

const ROWS_Y := 458.0
const ROW_H := 72.0
const ROW_HEAD_PX := 22
const ROW_VALUE_PX := 38
const ROW_VALUE_MIN_PX := 22
const ROW_GAP := 14.0
const LINE_A := 0.45
const RIGHT := HORIZONTAL_ALIGNMENT_RIGHT


func _fill_text() -> void:
	_tag(TAG_AT)
	_say(str(opt.get("name", "")), TITLE, TITLE_PX, TITLE_MIN_PX, Pal.INK, true)
	var rows: Array = opt.get("rows", [])
	for i in rows.size():
		_row(str(rows[i]["head"]), str(rows[i]["value"]), Rect2(X, ROWS_Y + ROW_H * i, W, ROW_H))
	var note := str(opt.get("note", ""))
	if note != "":
		_say(note, Rect2(X, ROWS_Y + ROW_H * rows.size(), W, ROW_H), ROW_HEAD_PX, SMALL_MIN, Pal.SCAB_DEEP)


func _row(head: String, value: String, r: Rect2) -> void:
	var line := LevelPaper.rect(Rect2(r.position, Vector2(r.size.x, 1)), Pal.SCAB)
	line.modulate.a = LINE_A
	_sheet.add_child(line)
	_say(head, r, ROW_HEAD_PX, SMALL_MIN, Pal.SCAB, true)
	var left := ChoiceChange.text_w(head.to_upper(), ROW_HEAD_PX, false) + ROW_GAP
	_say(value, r.grow_side(SIDE_LEFT, -left), ROW_VALUE_PX, ROW_VALUE_MIN_PX, Pal.INK, true, true, RIGHT)
