# Druk opcji na „Co dalej?” (RoomChoiceScreen): wymiar, papier i pole stempla jak druk Pasera (crystal_trade_card.gd),
# treść: kod, znak pokoju ten sam co na pasku trasy, nazwa, liczba stworów (albo firma) i opis. Wskazany unosi się
# i jaśnieje, po wyborze pozostałe gasną (jak sheet_button.gd). Stempel i dźwięki – ChoiceSheet.
extends ChoiceSheet

const Bits := preload("res://scripts/ui/encounter/encounter_bits.gd")
const Card := preload("res://scripts/ui/encounter/sheet_button.gd")
const StampField := preload("res://scripts/ui/paper_stamp_field.gd")
const BOX := Bits.TRADE_BOX
const PAD := 28.0
const ROW_W := BOX.x - PAD * 2.0
const SIGN := Rect2(BOX.x * 0.5 - 44.0, 57, 88, 77)
const SIGN_CUT := Rect2(8, 46, 112, 98)  # okienko węzła paska trasy bez szyny
const NAME := Rect2(PAD, 139, ROW_W, 38)
const NAME_PX := 32
const NAME_MIN_PX := 20
const NOTE := Rect2(PAD, 176, ROW_W, 24)
const NOTE_PX := 20
const NOTE_MIN_PX := 14
const RULE_Y := 204.0
const ABOUT := Rect2(PAD, 209, ROW_W, 72)
const ABOUT_PX := 20
const ABOUT_MIN_PX := 17
const SEAL := Rect2(BOX.x * 0.5 - 100.0, 284, 200, 78)  # pole stempla


func setup(offer: Dictionary, no: int) -> void:
	opt = offer
	name = "Choice_%d" % no
	size = BOX
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_sheet = Bits.paper(Card.PAPER, Rect2(Vector2.ZERO, BOX), true)
	add_child(_sheet)
	Bits.head(_sheet, str(opt["doc"]).format({"n": no}))
	var cut := AtlasTexture.new()
	cut.atlas = UiAssets.texture(opt["sign"])
	cut.region = SIGN_CUT
	_sheet.add_child(LevelPaper.art(cut, SIGN))
	_line(str(opt["name"]).to_upper(), NAME, NAME_PX, NAME_MIN_PX, Pal.INK)
	_line(str(opt["kind"]), NOTE, NOTE_PX, NOTE_MIN_PX, Pal.BLOOD)
	_sheet.add_child(LevelPaper.rect(Rect2(PAD, RULE_Y, ROW_W, 2), Pal.SCAB))
	_about(str(opt["desc"]))
	var box := StampField.new(SEAL, Rect2(), Bits.HEAD_PX, Rect2(), Bits.HEAD_PX, true)
	box.name = "StampField"
	box.focus_mode = FOCUS_NONE
	box.mouse_filter = MOUSE_FILTER_IGNORE
	_sheet.add_child(box)
	_print = LevelPaper.stamp(SEAL.grow(Card.STAMP_GROW), STAMP_DEG, STAMP)
	_print.name = "Stamp"
	_sheet.add_child(_print)
	_tool = UiAssets.boxed(&"undevil_stamp_tool", TOOL)
	_tool.size = TOOL
	_tool.visible = false
	add_child(_tool)
	_apply()


func _line(s: String, r: Rect2, px: int, min_px: int, col: Color) -> void:
	while px > min_px and ChoiceChange.text_w(s, px, true) > r.size.x:
		px -= 1
	_sheet.add_child(Bits.line(s, px, col, r, true, HORIZONTAL_ALIGNMENT_CENTER))


func _about(s: String) -> void:
	var px := ABOUT_PX
	while px > ABOUT_MIN_PX and not fits(DocFont.REGULAR, s, px, ABOUT.size):
		px -= 1
	var l := Bits.wrapped(s, px, ABOUT)
	l.name = "Desc"
	_sheet.add_child(l)


func _place_tool() -> void:
	super()
	_tool.position += (SEAL.get_center() - FIELD.get_center()).round()


func _apply() -> void:
	if _print == null:
		return
	_print.visible = _stamped
	var on := _lit or _stamped
	_sheet.position.y = -Card.LIFT if on else 0.0
	_sheet.modulate = LevelPaper.shade(0.0 if on else (Card.OFF_DIM if _muted and not enabled else Card.REST_DIM))
