# StayOrderHalf – połowa jednego druku decyzji (StayScreen, układ B): pole wyboru bez własnego papieru, leży na
# wspólnym arkuszu `form_stay_order` (art/v3/gen_stay_order.py). Pole stempla w tym samym miejscu co na ChoiceSheet.
# Zegarek i ostrzeżenie są pośrodku arkusza (StayScreen), więc połówka ich nie powtarza.
class_name StayOrderHalf
extends StaySheet

const FADE := 0.38  # tusz niewybranej połówki
const NAME := Rect2(X, 146, W, 58)
const LINE := Rect2(X, 206, W, 30)
const VIEW := Rect2(X, 250, W, 190)
const ROW_Y := 252.0
const ROW_H := 80.0
const ROW_ICON := Vector2(66, 60)
const ROW_PX := 40
const ROW_NAME_PX := 22
const TAKE_HEAD := Rect2(X, 490, W, 20)
const TAKE_Y := 512.0
const RULE := Rect2(X, 448, W, 28)


func setup(offer: Dictionary, no: int) -> void:
	opt = offer
	name = "Choice_%d" % no
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if available() else Control.CURSOR_FORBIDDEN
	_sheet = _layer(Rect2(Vector2.ZERO, SIZE), "Sheet")
	add_child(_sheet)
	_fill_text()
	_fill_foot()


func _fill_text() -> void:
	_say(str(opt.get("name", "")), NAME, TITLE_PX, TITLE_MIN_PX, Pal.INK, true)
	if opt.has("left"):
		_say(str(opt.get("sub", "")), LINE, SUB_PX, SMALL_MIN, Pal.SCAB_DEEP)
		_rows()
		return
	_say(str(opt.get("tag", "")), LINE, SUB_PX, SMALL_MIN, Pal.SCAB, true, true)
	_sheet.add_child(LevelPaper.rect(VIEW, Pal.VOID))
	var view := LevelPaper.art(UiAssets.texture(StringName(str(opt.get("photo", "")))), VIEW.grow(-3.0))
	view.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_sheet.add_child(view)
	_say(str(opt.get("sub", "")), RULE, SUB_PX, SMALL_MIN, Pal.SCAB_DEEP)
	_say(str(opt.get("head", "")), TAKE_HEAD, HEAD_PX, SMALL_MIN, Pal.SCAB, true, true)
	_cells(TAKE_Y, CELL_ICON, CELL_TEXT_H, CELL_PX)


## Łup następnej fali w wierszach: ikona, duża liczba i nazwa.
func _rows() -> void:
	var cells: Array = opt.get("cells", [])
	for i in cells.size():
		var row := Rect2(X, ROW_Y + ROW_H * i, W, ROW_H)
		_sheet.add_child(money(StringName(str(cells[i]["icon"])), Rect2(row.position, Vector2(ROW_ICON.x, ROW_H)),
			ROW_ICON))
		var at := Rect2(row.position + Vector2(ROW_ICON.x + 18.0, 0), Vector2(130, ROW_H))
		_say(str(cells[i]["text"]), at, ROW_PX, SMALL_MIN, Pal.INK, true, true)
		at = Rect2(at.end.x, row.position.y, row.end.x - at.end.x, ROW_H)
		_say(str(cells[i]["name"]), at, ROW_NAME_PX, SMALL_MIN, Pal.SCAB_DEEP, true)


func _apply() -> void:
	super()
	if _sheet != null:
		_sheet.modulate = Color(1, 1, 1, FADE if _muted or not available() else 1.0)
