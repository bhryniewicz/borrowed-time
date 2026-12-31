# Druk drzwi na „Co dalej?” (RoomChoiceScreen): ChoiceSheet szeroki jak druk Pasera. Rysunek, pole pieczątki i stempel
# są pomniejszone, a napisy składane od nowa w pikselach ekranu – ostre i trochę większe, niż wyszłyby z samej skali.
extends ChoiceSheet

const Bits := preload("res://scripts/ui/encounter/encounter_bits.gd")
const K := Bits.TRADE_BOX.x / SIZE.x
const BOX := SIZE * K  # miejsce druku na ekranie
const SMALL_PX := 14  # napisy na bordowym pasku
const NOTE_PX := 19  # firma albo liczba stworów
const TEXT_PX := 21
const TEXT_MIN_PX := 16


func setup(offer: Dictionary, no: int) -> void:
	super(offer, no)
	scale = Vector2.ONE * K
	for l: Label in _sheet.find_children("*", "Label", true, false):
		_sharpen(l)


## Napis w skali ekranu: pole to samo, pismo w pełnych pikselach.
func _sharpen(l: Label) -> void:
	var box := l.size * K
	var was := l.get_theme_font_size(&"font_size")
	var f := l.get_theme_font(&"font")
	var px := roundi(was * K)
	if l.name == &"Desc":
		px = TEXT_PX
		while px > TEXT_MIN_PX and not fits(f, l.text, px, box):
			px -= 1
	elif was <= KIND_PX:
		px = SMALL_PX if l.position.y == HEAD.position.y else NOTE_PX
		while px > SMALL_PX and f.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > box.x:
			px -= 1
	l.add_theme_font_size_override(&"font_size", px)
	l.scale = Vector2.ONE / K
	l.size = box
