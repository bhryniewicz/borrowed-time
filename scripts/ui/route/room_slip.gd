# Mała tabliczka opcji pod portalem na „Co dalej?” (RoomChoiceScreen): papier firmy z kodem, znak pokoju ten sam co na
# pasku trasy, nazwa, liczba stworów (albo firma) i opis. Wskazanie, przygaszenie i stempel jak w ChoiceSheet.
extends ChoiceSheet

const Bits := preload("res://scripts/ui/encounter/encounter_bits.gd")
const PAPER := &"form_worker_card"
const BOX := Vector2(336, 250)
const PAD := 26.0
const SIGN := Rect2(24, 58, 92, 80)
const SIGN_CUT := Rect2(8, 46, 112, 98)  # okienko węzła paska trasy bez szyny
const TEXT_X := 128.0
const TEXT_W := BOX.x - TEXT_X - 18.0
const NAME := Rect2(TEXT_X, 62, TEXT_W, 42)
const NAME_PX := 32
const NAME_MIN_PX := 20
const NOTE := Rect2(TEXT_X, 106, TEXT_W, 26)
const NOTE_PX := 20
const NOTE_MIN_PX := 14
const RULE_Y := 148.0
const ABOUT := Rect2(PAD, 154, BOX.x - PAD * 2.0, 76)
const ABOUT_PX := 21
const ABOUT_MIN_PX := 17
const PRINT := Rect2(146, 142, 168, 84)
const RISE := 8.0  # wskazana tabliczka jest wyżej


func setup(offer: Dictionary, no: int) -> void:
	opt = offer
	name = "Choice_%d" % no
	size = BOX
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_sheet = Bits.paper(PAPER, Rect2(Vector2.ZERO, BOX), true)
	add_child(_sheet)
	Bits.head(_sheet, str(opt["doc"]).format({"n": no}))
	var cut := AtlasTexture.new()
	cut.atlas = UiAssets.texture(opt["sign"])
	cut.region = SIGN_CUT
	_sheet.add_child(LevelPaper.art(cut, SIGN))
	_line(str(opt["name"]).to_upper(), NAME, NAME_PX, NAME_MIN_PX, Pal.INK)
	_line(str(opt["kind"]), NOTE, NOTE_PX, NOTE_MIN_PX, Pal.BLOOD)
	_sheet.add_child(LevelPaper.rect(Rect2(PAD, RULE_Y, BOX.x - PAD * 2.0, 2), Pal.SCAB))
	_about(str(opt["desc"]))
	_print = LevelPaper.stamp(PRINT, STAMP_DEG, STAMP)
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
	_sheet.add_child(Bits.line(s, px, col, r, true))


func _about(s: String) -> void:
	var l := LevelPaper.body(s, Pal.SCAB_DEEP, ABOUT)
	l.name = "Desc"
	var px := ABOUT_PX
	var f := DocFont.apply(l, px)
	while px > ABOUT_MIN_PX and not fits(f, s, px, ABOUT.size):
		px -= 1
	l.add_theme_font_size_override(&"font_size", px)
	l.add_theme_constant_override(&"line_spacing", DESC_LEAD)
	l.size = ABOUT.size
	_sheet.add_child(l)


func _place_tool() -> void:
	super()
	_tool.position += (PRINT.get_center() - FIELD.get_center()).round()


func _apply() -> void:
	if _print == null:
		return
	_print.visible = _stamped
	_sheet.position.y = -RISE if _lit else 0.0
	_sheet.modulate = LevelPaper.shade(MUTED if _muted else 0.0)
