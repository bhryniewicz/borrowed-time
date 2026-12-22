# StaffFilePage – jedna kartka segregatora w AKTACH PRACOWNIKA = jeden dział: bordowy pasek UNDEVIL INC. z numerem
# druku, nazwa działu, do sześciu wierszy (StaffFileRow) na nadrukowanych linijkach. Nagłówki stoją dokładnie nad
# kolumnami wiersza. Bez przewijania i bez stopki.
class_name StaffFilePage
extends Control

const SIZE := Vector2(1298, 860)  # art/v3/gen_staff_file.py: PAGE
## Ten sam papier, inaczej wyrwana góra i dół – kartki biorą je po kolei.
const SHEETS: Array[StringName] = [&"staff_file_sheet", &"staff_file_sheet_2", &"staff_file_sheet_3"]
const ROWS := Rect2(52, 124, 1224, 708)
const PITCH := 118.0
const MAX_ROWS := 6
const HEAD := Vector2(55, 56)  # nagłówek kartki między paskiem a podwójną kreską: góra, wysokość

const DROP := Vector2(-20, 12)  # cień kartki w ruchu: miękki, z kilku warstw
const DROP_STEPS := 5
const DROP_A := 0.12

var key := ""
var rows: Dictionary = {}  # id → StaffFileRow
var shown: Array[String] = []  # widoczne wiersze od góry
var _art: StringName
var _drop: Control  # cień kartki w ruchu
var _shade: Control  # cień w kształcie papieru
var _shade_a := 0.0


func _init(tab_key: String, no: int, list: Array[StaffFileRow]) -> void:
	key = tab_key
	_art = SHEETS[(no - 1) % SHEETS.size()]
	name = "Page_" + tab_key
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_STOP
	_drop = _shadow()
	add_child(_drop)
	add_child(StaffFileBits.paper(_art, SIZE, false))
	StaffFileBits.band(self, SIZE.x, tr("UI_FILE_NO_FMT").format({"n": no}))
	StaffFileBits.put(self, StaffFileBits.typed(StaffFileBits.branch_name(tab_key).to_upper(), 38, Pal.INK, true),
		Rect2(60, HEAD.x + 3.0, 700, HEAD.y))
	var price := StaffFileRow.price_rect(ROWS.size.x)
	StaffFileBits.put(self, StaffFileBits.typed(tr("UI_FILE_COL_PRICE"), 23, Pal.SCAB),
		Rect2(ROWS.position.x + price.position.x, HEAD.x + 3.0, price.size.x - 2.0, HEAD.y), HORIZONTAL_ALIGNMENT_RIGHT)
	var cell := StaffFileRow.cell_rect(ROWS.size.x)
	StaffFileBits.put(self, StaffFileBits.typed(tr("UI_FILE_COL_STAMP"), 23, Pal.SCAB),
		Rect2(ROWS.position.x + cell.position.x, HEAD.x + 3.0, cell.size.x, HEAD.y), HORIZONTAL_ALIGNMENT_CENTER)
	for r in list:
		rows[r.id] = r
		add_child(r)
	_shade = Control.new()
	_shade.name = "Shade"
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shade.draw.connect(func() -> void:
		_shade.draw_texture_rect(UiAssets.texture(_art, Vector2i(SIZE)), Rect2(Vector2.ZERO, SIZE), false,
			Color(Pal.INK, _shade_a)))
	add_child(_shade)
	set_shade(0.0)


## Układa wiersze `ids` (kolejność danych). Zwraca wiersze nowe na kartce.
func arrange(ids: Array[String]) -> Array[String]:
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
	return fresh


## Kartka w ruchu rzuca cień na tę pod spodem.
func set_lifted(on: bool) -> void:
	_drop.visible = on


func _shadow() -> Control:
	var c := Control.new()
	c.name = "Drop"
	c.visible = false
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func() -> void:
		var tex := UiAssets.texture(_art, Vector2i(SIZE))
		for k in DROP_STEPS:
			c.draw_texture_rect(tex, Rect2(DROP * (k + 1.0) / DROP_STEPS, SIZE), false, Color(Pal.INK, DROP_A)))
	return c


## Cień na kartce (kartka pod spodem): 0 – pełne światło.
func set_shade(a: float) -> void:
	_shade_a = a
	_shade.visible = a > 0.0
	_shade.queue_redraw()
