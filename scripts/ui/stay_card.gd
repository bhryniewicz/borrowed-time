# StayCard – jedna karta ekranu „Co dalej?” (StayScreen, autor 24.12.2026): arkusz ChoiceSheet, na zdjęciu metka
# z numerem piętra, pod nim tytuł i wiersze „podpis … wartość”.
# Oferta: {doc, photo, tag, name, rows: [{head, value}], note?, firm?} – `firm`: pieczęć firmy, z którą
# gracz trzyma, na rogu zdjęcia (bez dymka); teksty gotowe, karta nic nie liczy.
class_name StayCard
extends StaySheet

const Bits := preload("res://scripts/ui/side_deal/side_deal_bits.gd")
const FIRM_AT := Vector2(344, 240)  # środek pieczęci, nad plakietką z nazwą piętra
const FIRM_PX := {"nimbus": 132.0, "sulphur": 172.0}  # klatka Siarki ma szerszy margines
const FIRM_FRAME := 2  # gotowy odcisk
const ROWS_Y := 458.0
const ROW_H := 72.0
const ROWS_H := ROW_H * 2.0  # niżej jest pole stempla: trzy wiersze i więcej są niższe
const ROW_VALUE_K := 0.66  # pismo wartości do wysokości niskiego wiersza
const ROW_HEAD_PX := 22
const ROW_VALUE_PX := 38
const ROW_VALUE_MIN_PX := 22
const ROW_GAP := 14.0
const LINE_A := 0.45
const RIGHT := HORIZONTAL_ALIGNMENT_RIGHT


func _fill_text() -> void:
	_tag(TAG_AT)
	if opt.has("firm"):
		_firm_seal(str(opt["firm"]))
	_say(str(opt.get("name", "")), TITLE, TITLE_PX, TITLE_MIN_PX, Pal.INK, true)
	var rows: Array = opt.get("rows", [])
	var note := str(opt.get("note", ""))
	var h := minf(ROW_H, ROWS_H / maxi(1, rows.size() + int(note != "")))
	for i in rows.size():
		_row(str(rows[i]["head"]), str(rows[i]["value"]), Rect2(X, ROWS_Y + h * i, W, h))
	if note != "":
		_say(note, Rect2(X, ROWS_Y + h * rows.size(), W, h), ROW_HEAD_PX, SMALL_MIN, Pal.SCAB_DEEP)


func _firm_seal(firm: String) -> void:
	var px: float = FIRM_PX[firm]
	var at := FIRM_AT - Vector2.ONE * px * 0.5
	var seal := LevelPaper.art(Bits.frame(Bits.art(firm, "seal"), FIRM_FRAME), Rect2(at, Vector2.ONE * px))
	seal.name = "FirmSeal"
	_sheet.add_child(seal)


func _row(head: String, value: String, r: Rect2) -> void:
	var line := LevelPaper.rect(Rect2(r.position, Vector2(r.size.x, 1)), Pal.SCAB)
	line.modulate.a = LINE_A
	_sheet.add_child(line)
	_say(head, r, ROW_HEAD_PX, SMALL_MIN, Pal.SCAB, true)
	var left := ChoiceChange.text_w(head.to_upper(), ROW_HEAD_PX, false) + ROW_GAP
	_say(value, r.grow_side(SIDE_LEFT, -left), mini(ROW_VALUE_PX, int(r.size.y * ROW_VALUE_K)), ROW_VALUE_MIN_PX,
		Pal.INK, true, true, RIGHT)
