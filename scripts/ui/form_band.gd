# FormBand – napisy na wyraźniejszym bordowym pasku druku (autor 22.12.2026: „pasek może być bardziej wyraźny”):
# firma po lewej, oznaczenie dokumentu po prawej, Silkscreen 24 `bone` z twardym cieniem `void-deep`. Sam pasek (34
# px, kolor `scab`) jest na arkuszu: art/v3/gen_char_forms.py `strong_band`. Przeniesienie na inny druk =
# `strong_band` w jego generatorze i `FormBand.add` zamiast dwóch napisów Silkscreen 16.
class_name FormBand
extends RefCounted

const Y := 20.0  # góra paska na arkuszu
const H := 34.0
const PX := 24
const PX_MIN := 16  # siatka fontu 8 px – bez stopni pośrednich
const GAP := 24.0  # najmniejszy odstęp między napisami
const SHADOW := 2


## Dwa napisy na pasku od `x` na szerokość `w`; gdy razem się nie mieszczą – oba mniejszym stopniem.
static func add(parent: Control, no: String, x: float, w: float) -> void:
	var left := _line(parent.tr("UI_FORM_COMPANY"), x, w, HORIZONTAL_ALIGNMENT_LEFT)
	var right := _line(no, x, w, HORIZONTAL_ALIGNMENT_RIGHT)
	var f := left.get_theme_font(&"font", &"LabelPlaque")
	var used := GAP
	for l: Label in [left, right]:
		used += f.get_string_size(l.text.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, PX).x
	for l: Label in [left, right]:
		l.add_theme_font_size_override(&"font_size", PX if used <= w else PX_MIN)
		parent.add_child(l)
		l.size = Vector2(w, H)


static func _line(t: String, x: float, w: float, align: HorizontalAlignment) -> Label:
	var l := LevelPaper.ink(t, PX, Pal.BONE, Rect2(x, Y, w, H), align)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	CharBits.text_shadow(l, Pal.VOID_DEEP, SHADOW)
	return l
