# FloorChoiceSheet – druk przejścia na niższe piętro (makieta 24.12.2026): ten sam arkusz co ChoiceSheet, pod
# zdjęciem miejsca nazwa, zasada piętra, dodatek za wyjazd (ikona + liczba) i gospodarz; numer piętra na metce zdjęcia.
# Oferta: {doc, name, photo, floor, rule, gain_icon, gain, host} – teksty gotowe, druk nic nie liczy.
class_name FloorChoiceSheet
extends ChoiceSheet

const TAG := Rect2(24, 322, 196, 46)
const TAG_PX := 28
const RULE := Rect2(X, 455, W, 30)
const RULE_PX := 23
const RULE_MIN_PX := 17
const GAIN := Rect2(X, 490, W, 80)
const GAIN_ICON := 80.0
const GAIN_X := 92.0
const GAIN_HEAD_H := 24.0
const GAIN_HEAD_PX := 18
const GAIN_PX := 40
const HOST := Rect2(X, 574, W, 28)
const HOST_ICON := Vector2(23, 25)
const HOST_PX := 21


func _fill_text() -> void:
	_sheet.add_child(LevelPaper.rect(TAG.grow(3), Pal.VOID))
	_sheet.add_child(LevelPaper.rect(TAG, Pal.SCAB))
	_one_line(str(opt.get("floor", "")), TAG, TAG_PX, TAG_PX, true, Pal.BONE)
	_last().horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_one_line(str(opt.get("name", "")).to_upper(), TITLE, TITLE_PX, TITLE_MIN_PX, false, Pal.INK)
	_one_line(str(opt.get("rule", "")), RULE, RULE_PX, RULE_MIN_PX, false, Pal.SCAB_DEEP)
	_last().uppercase = false
	_sheet.add_child(_icon(CurrencySkin.icon(StringName(str(opt.get("gain_icon", "")))),
		Rect2(GAIN.position, Vector2(GAIN_ICON, GAIN.size.y))))
	var text := Rect2(GAIN.position + Vector2(GAIN_X, 4), Vector2(W - GAIN_X, GAIN_HEAD_H))
	_one_line(tr("UI_FLOOR_GAIN"), text, GAIN_HEAD_PX, 14, false, Pal.SCAB_DEEP)
	text.position.y += GAIN_HEAD_H
	text.size.y = GAIN.size.y - GAIN_HEAD_H - 8.0
	_one_line(str(opt.get("gain", "")), text, GAIN_PX, 24, true, CurrencySkin.paper_color())
	_sheet.add_child(_icon(&"icon_kill", Rect2(HOST.position, Vector2(HOST_ICON.x, HOST.size.y))))
	var host := HOST.grow_side(SIDE_LEFT, -HOST_ICON.x - 10.0)
	_one_line(str(opt.get("host", "")), host, HOST_PX, 16, false, Pal.SCAB_DEEP)
	_last().uppercase = false


## Napis dodany przed chwilą przez `_one_line`.
func _last() -> Label:
	return _sheet.get_child(-1) as Label


## Grafika na środku `box`, najwyżej w swoim rozmiarze.
static func _icon(id: StringName, box: Rect2) -> TextureRect:
	var tex := UiAssets.texture(id, Vector2i(box.size))
	var src := tex.get_size()
	var px := (src * minf(1.0, minf(box.size.x / src.x, box.size.y / src.y))).round()
	return LevelPaper.art(tex, Rect2((box.get_center() - px * 0.5).round(), px))
