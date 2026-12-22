# StaffFilePage – jedna kartka segregatora w AKTACH PRACOWNIKA = jeden dział: bordowy pasek UNDEVIL INC. z numerem
# druku, nazwa działu, do sześciu wierszy (StaffFileRow) na nadrukowanych linijkach, w stopce informacja, że są
# jeszcze utajnione pozycje (zagięty róg), albo że dział jest kompletny. Bez przewijania.
class_name StaffFilePage
extends Control

const SIZE := Vector2(1298, 892)  # art/v3/gen_staff_file.py: PAGE
const ROWS := Rect2(52, 104, 1224, 696)
const PITCH := 116.0
const MAX_ROWS := 6
const FOOT_Y := 826.0
const VISIBLE_END := Vector2(1294, 880)  # prawy dolny róg papieru (px kartki)
const CORNER := 58.0

var key := ""
var rows: Dictionary = {}  # id → StaffFileRow
var shown: Array[String] = []  # widoczne wiersze od góry
var _foot: Label
var _corner: Control
var _shade: ColorRect


func _init(tab_key: String, no: int, list: Array[StaffFileRow]) -> void:
	key = tab_key
	name = "Page_" + tab_key
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(StaffFileBits.paper(&"staff_file_sheet", SIZE, false))
	StaffFileBits.band(self, SIZE.x, tr("UI_FILE_NO_FMT").format({"n": no}))
	StaffFileBits.put(self, StaffFileBits.silk(StaffFileBits.branch_name(tab_key), 32, Pal.VOID),
		Rect2(60, 54, 700, 38))
	var cell_x := ROWS.end.x - StaffFileRow.CELL.x
	StaffFileBits.put(self, StaffFileBits.silk(tr("UI_FILE_COL_PRICE"), 16, Pal.SCAB),
		Rect2(cell_x - 16 - StaffFileRow.PRICE_W, 62, StaffFileRow.PRICE_W, 24), HORIZONTAL_ALIGNMENT_RIGHT)
	StaffFileBits.put(self, StaffFileBits.silk(tr("UI_FILE_COL_STAMP"), 16, Pal.SCAB),
		Rect2(cell_x, 62, StaffFileRow.CELL.x, 24), HORIZONTAL_ALIGNMENT_CENTER)
	for r in list:
		rows[r.id] = r
		add_child(r)
	_foot = StaffFileBits.put(self, StaffFileBits.silk("", 16, Pal.SCAB), Rect2(60, FOOT_Y, 1100, 28))
	_corner = Control.new()
	_corner.name = "Corner"
	_corner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_corner.draw.connect(_draw_corner)
	add_child(_corner)
	_shade = ColorRect.new()
	_shade.name = "Shade"
	_shade.position = Vector2(4, 12)
	_shade.size = VISIBLE_END - _shade.position
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_shade)
	set_shade(0.0)


## Układa wiersze `ids` (kolejność danych); wariant „kariera” – od dołu do góry. Zwraca wiersze nowe na kartce.
func arrange(ids: Array[String], more: bool, complete: bool) -> Array[String]:
	var fresh: Array[String] = []
	for id in ids:
		if not shown.has(id):
			fresh.append(id)
	shown = ids.duplicate()
	var ladder := StaffFileVeil.style == StaffFileVeil.LADDER
	if ladder:
		shown.reverse()
	for id: String in rows:
		var r: StaffFileRow = rows[id]
		var i := shown.find(id)
		r.visible = i >= 0
		if i >= 0:
			r.position = ROWS.position + Vector2(0, PITCH * (i + (MAX_ROWS - shown.size() if ladder else 0)))
			r.fit()
	_corner.visible = more
	_foot.text = tr("UI_FILE_MORE") if more else (tr("UI_FILE_COMPLETE") if complete else "")
	return fresh


## Cień na kartce (obrót, kartka pod spodem): 0 – pełne światło.
func set_shade(a: float) -> void:
	_shade.color = Color(Pal.INK, a)
	_shade.visible = a > 0.0


## Zagięty prawy dolny róg – pod spodem kolejna kartka.
func _draw_corner() -> void:
	var e := VISIBLE_END
	var a := e - Vector2(CORNER, 0)
	var b := e - Vector2(0, CORNER)
	_corner.draw_colored_polygon(PackedVector2Array([a, b, e]), Pal.BONE_SHADE)
	_corner.draw_colored_polygon(PackedVector2Array([a, b, e - Vector2(CORNER, CORNER)]), Pal.FLESH)
	_corner.draw_polyline(PackedVector2Array([a, e - Vector2(CORNER, CORNER), b, a]), Pal.VOID, 2.0)
	var f := get_theme_font(&"font", &"LabelPlaque")
	_corner.draw_string(f, e - Vector2(22, 8), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Pal.SCAB)
