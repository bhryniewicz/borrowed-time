# StayCard – jedna karta ekranu „Co dalej?” (StayScreen, autor 24.12.2026): arkusz ChoiceSheet, na zdjęciu metka
# z numerem piętra, pod nim tytuł i wiersze „podpis … wartość”.
# Oferta: {doc, photo, tag, name, rows: [{head, value}], note?, firm?} – `firm`: pieczęć firmy, z którą
# gracz trzyma, na rogu zdjęcia (bez dymka); teksty gotowe, karta nic nie liczy.
# `paths` [{id, name, boss, pct}] – zejście na dno: na przyciemnionym zdjęciu lista możliwych finałów z szansami
# w procentach, a pieczęć firmy stoi mała w wierszu jej piętra.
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
const PATHS := Rect2(50, 90, 342, 226)  # wnętrze otworu zdjęcia nad metką piętra
const PATHS_OFF := 0.72  # przyciemnienie zdjęcia pod listą
const PATHS_HEAD_H := 26.0
const PATHS_ROW_MAX := 66.0
const PATHS_PCT_W := 86.0
const PATHS_PX := {"head": 18, "name": 17, "boss": 25, "pct": 36}
const PATHS_NAME_K := 0.4  # wysokość nazwy piętra w wierszu, reszta to boss
const PATHS_SEAL := 50.0
const RIGHT := HORIZONTAL_ALIGNMENT_RIGHT


func _fill_text() -> void:
	_tag(TAG_AT)
	if opt.has("paths"):
		_paths(opt["paths"])
	elif opt.has("firm"):
		_firm_seal(str(opt["firm"]), FIRM_AT, FIRM_PX[str(opt["firm"])])
	_say(str(opt.get("name", "")), TITLE, TITLE_PX, TITLE_MIN_PX, Pal.INK, true)
	var rows: Array = opt.get("rows", [])
	var note := str(opt.get("note", ""))
	var h := minf(ROW_H, ROWS_H / maxi(1, rows.size() + int(note != "")))
	for i in rows.size():
		_row(str(rows[i]["head"]), str(rows[i]["value"]), Rect2(X, ROWS_Y + h * i, W, h))
	if note != "":
		_say(note, Rect2(X, ROWS_Y + h * rows.size(), W, h), ROW_HEAD_PX, SMALL_MIN, Pal.SCAB_DEEP)


func _fill_photo(to: Control) -> void:
	super(to)
	if opt.has("paths"):
		to.modulate = LevelPaper.shade(PATHS_OFF)


## Dokąd można trafić: rodzaj piętra, pod nim boss, z prawej szansa.
func _paths(list: Array) -> void:
	_say(tr("UI_STAY_PATHS"), Rect2(PATHS.position, Vector2(PATHS.size.x, PATHS_HEAD_H)), PATHS_PX["head"], SMALL_MIN,
		Pal.BONE_SHADE, true, true)
	var h := minf(PATHS_ROW_MAX, (PATHS.size.y - PATHS_HEAD_H) / list.size())
	for i in list.size():
		var p: Dictionary = list[i]
		var r := Rect2(PATHS.position + Vector2(0, PATHS_HEAD_H + h * i), Vector2(PATHS.size.x, h))
		var line := LevelPaper.rect(Rect2(r.position, Vector2(r.size.x, 1)), Pal.BONE_SHADE)
		line.modulate.a = LINE_A
		_sheet.add_child(line)
		var pct := r.grow_side(SIDE_LEFT, PATHS_PCT_W - r.size.x)
		_say("%d%%" % int(p["pct"]), pct, PATHS_PX["pct"], SMALL_MIN, Pal.BONE, true, true, RIGHT)
		var text := r.grow_side(SIDE_RIGHT, -PATHS_PCT_W)
		if str(opt.get("firm", "")) == str(p["id"]):
			var px := minf(PATHS_SEAL, h)
			text = text.grow_side(SIDE_RIGHT, -px)
			_firm_seal(str(p["id"]), Vector2(text.end.x + px * 0.5, r.get_center().y),
				px * float(FIRM_PX[str(p["id"])]) / float(FIRM_PX.values().min()))
		var top := roundf(h * PATHS_NAME_K)
		_say(str(p["name"]), Rect2(text.position + Vector2(0, 2), Vector2(text.size.x, top)), PATHS_PX["name"],
			SMALL_MIN, Pal.BONE_SHADE, true)
		_say(str(p["boss"]), text.grow_side(SIDE_TOP, -top), PATHS_PX["boss"], SMALL_MIN, Pal.BONE, true, true)


func _firm_seal(firm: String, center: Vector2, px: float) -> void:
	var at := center - Vector2.ONE * px * 0.5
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
