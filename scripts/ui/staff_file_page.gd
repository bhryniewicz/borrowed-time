# StaffFilePage – jedna kartka segregatora w AKTACH PRACOWNIKA = jeden dział: bordowy pasek UNDEVIL INC. z numerem
# druku, nazwa działu, do sześciu wierszy (StaffFileRow) na nadrukowanych linijkach. Nagłówki stoją dokładnie nad
# kolumnami wiersza. Zagięty róg = w dziale coś jest jeszcze utajnione. Bez przewijania i bez stopki.
class_name StaffFilePage
extends Control

const SIZE := Vector2(1298, 836)  # art/v3/gen_staff_file.py: PAGE
const ROWS := Rect2(52, 104, 1224, 696)
const PITCH := 116.0
const MAX_ROWS := 6
const VISIBLE_END := Vector2(1294, 824)  # prawy dolny róg papieru (px kartki)
const CORNER_BOX := Vector2(80, 88)  # obrazek zagiętego rogu, do prawego dolnego rogu grafiki kartki

var key := ""
var rows: Dictionary = {}  # id → StaffFileRow
var shown: Array[String] = []  # widoczne wiersze od góry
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
	var price := StaffFileRow.price_rect(ROWS.size.x)
	StaffFileBits.put(self, StaffFileBits.silk(tr("UI_FILE_COL_PRICE"), 16, Pal.SCAB),
		Rect2(ROWS.position.x + price.position.x, 62, price.size.x - 2.0, 24), HORIZONTAL_ALIGNMENT_RIGHT)
	var cell := StaffFileRow.cell_rect(ROWS.size.x)
	StaffFileBits.put(self, StaffFileBits.silk(tr("UI_FILE_COL_STAMP"), 16, Pal.SCAB),
		Rect2(ROWS.position.x + cell.position.x, 62, cell.size.x, 24), HORIZONTAL_ALIGNMENT_CENTER)
	for r in list:
		rows[r.id] = r
		add_child(r)
	_corner = StaffFileBits.paper(&"staff_file_corner", CORNER_BOX, false)
	_corner.name = "Corner"
	_corner.position = SIZE - CORNER_BOX
	add_child(_corner)
	_shade = ColorRect.new()
	_shade.name = "Shade"
	_shade.position = Vector2(4, 12)
	_shade.size = VISIBLE_END - _shade.position
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_shade)
	set_shade(0.0)


## Układa wiersze `ids` (kolejność danych); `more` – zagięty róg. Zwraca wiersze nowe na kartce.
func arrange(ids: Array[String], more: bool) -> Array[String]:
	var fresh: Array[String] = []
	for id in ids:
		if not shown.has(id):
			fresh.append(id)
	shown = ids.duplicate()
	for id: String in rows:
		var r: StaffFileRow = rows[id]
		var i := shown.find(id)
		r.visible = i >= 0
		if i >= 0:
			r.position = ROWS.position + Vector2(0, PITCH * i)
			r.fit()
	_corner.visible = more
	return fresh


## Cień na kartce (obrót, kartka pod spodem): 0 – pełne światło.
func set_shade(a: float) -> void:
	_shade.color = Color(Pal.INK, a)
	_shade.visible = a > 0.0
