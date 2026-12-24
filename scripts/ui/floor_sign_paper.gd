# FloorSignPaper – podpis lokacji, wariant C: druk firmowy UNDEVIL INC. (papier `shop_note_wide`) na pinezce, lekko
# przekrzywiony: rubryka PIĘTRO z numerem i duża nazwa. Wpada z góry i kiwa się na pinezce; na koniec pinezka wypada,
# kartka zsuwa się i odlatuje w górę.
class_name FloorSignPaper
extends FloorSignLook

const SHEET := &"shop_note_wide"
const PAPER := Vector2(620, 204)
const BAR := Rect2(40, 23, 548, 24)  # napisy na bordowym pasku
const BOX := Rect2(40, 70, 128, 104)  # rubryka numeru
const WORD_H := 34.0
const NAME := Rect2(192, 66, 396, 112)
const NAME_PX := 72
const NAME_MIN_PX := 40
const NO_PX := 56
const WORD_PX := 20
const PIN := &"share_pin"
const PIN_TIP := Vector2(6, 45)
const PIN_AT := Vector2(310, 20)
const TILT := -2.5  # stopnie
const SHADOW := Vector2(8, 10)
const SHADOW_A := 0.6
const SLIP := 26.0

var _card: Control
var _pin: TextureRect


func setup(no: String, title: String) -> void:
	size = PAPER
	_card = Control.new()
	_card.size = PAPER
	_card.pivot_offset = PIN_AT
	_card.rotation_degrees = TILT
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_card)
	var paper := UiAssets.texture(SHEET, Vector2i(PAPER))
	var shadow := LevelPaper.art(paper, Rect2(SHADOW, PAPER))
	shadow.modulate = Color(Pal.VOID, SHADOW_A)
	_card.add_child(shadow)
	_card.add_child(LevelPaper.art(paper, Rect2(Vector2.ZERO, PAPER)))
	var firm := LevelPaper.ink(tr("UI_FORM_COMPANY"), 16, Pal.BONE, BAR)
	firm.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_card.add_child(firm)
	var box := Control.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.draw.connect(func() -> void:  # wygładzone brzegi – kartka wisi krzywo
		box.draw_rect(BOX, Pal.SCAB, true, -1.0, true)
		box.draw_rect(Rect2(BOX.position + Vector2(3, WORD_H), BOX.size - Vector2(6, WORD_H + 3)), Pal.BONE, true,
			-1.0, true))
	_card.add_child(box)
	_text(tr("UI_FLOOR_WORD"), Rect2(BOX.position, Vector2(BOX.size.x, WORD_H)), WORD_PX, WORD_PX, true, Pal.BONE)
	_text(no, BOX.grow_side(SIDE_TOP, -WORD_H), NO_PX, 30, true, Pal.BLOOD)
	_text(title.to_upper(), NAME, NAME_PX, NAME_MIN_PX, false, Pal.INK)
	_pin = UiAssets.boxed(PIN, Vector2(UiAssets.frame_size(PIN)))
	_pin.position = PIN_AT - PIN_TIP
	add_child(_pin)


func _text(s: String, r: Rect2, px: int, min_px: int, bold: bool, col: Color) -> void:
	var fs := fit_px(DocFont.BOLD if bold else DocFont.REGULAR, s, px, min_px, r.size.x - 8.0)
	var l := LevelPaper.ink(s, fs, col, r, HORIZONTAL_ALIGNMENT_CENTER)
	DocFont.apply(l, fs, bold)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_card.add_child(l)


func pose(into: float, out: float) -> void:
	var fall := clampf(into / 0.4, 0.0, 1.0)  # spada na miejsce, potem kiwa się i cichnie
	var sway := clampf((into - 0.4) / 0.6, 0.0, 1.0)
	var y := -(PAPER.y + 60.0) * (1.0 - fall * fall)
	var deg := TILT + 7.0 * (1.0 - fall) - 5.0 * sin(sway * TAU * 1.25) * pow(1.0 - sway, 1.5)
	var x := 0.0
	if out > 0.0:
		var slip := clampf(out / 0.35, 0.0, 1.0)
		var fly := clampf((out - 0.35) / 0.65, 0.0, 1.0)
		fly *= fly
		y = SLIP * slip * slip - (PAPER.y + 130.0) * fly
		x = 190.0 * fly
		deg = TILT + 6.0 * slip + 12.0 * fly
	_card.position = Vector2(x, y).round()
	_card.rotation_degrees = deg
	_pin.position = PIN_AT - PIN_TIP + Vector2(0, minf(0.0, y))
	_pin.visible = out <= 0.0


func top() -> float:
	return 34.0


func in_s() -> float:
	return 0.7


func out_s() -> float:
	return 0.55


func sound() -> String:
	return "card_flip"
