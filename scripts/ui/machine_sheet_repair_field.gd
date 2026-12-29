# Przycisk NAPRAW na KARCIE MASZYNY: słowo, cena i Zawór w podwójnej ramce, jak pola PRZENIEŚ i ROZBIERZ pod nim
# (MachineSheetDismantle). Za mało Zaworów – blednie, cena jest czerwona. Klawiatura idzie bokiem (strzałki karty
# przełączają Maszyny), więc bez fokusu.
extends PaperChoice

const PX := 22
const MIN_PX := 14
const VALVE := &"icon_scrap"
const ICON := 28.0
const GAP := 6.0
const PRICE_GAP := 12.0

var _price := 0


func _init(r: Rect2) -> void:
	super(r, Rect2(Vector2.ZERO, r.size), PX)
	focus_mode = Control.FOCUS_NONE
	word.visible = false  # słowo, cena i znak rysują się razem, na środku


func offer(price: int, can: bool) -> void:
	_price = price
	word.text = "%s %d" % [tr("UI_REPAIR_DO"), price]
	enabled = can


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	var hot := _hover and available()
	var ink := Pal.INK if enabled else Pal.FLESH_DARK
	var text := Pal.BONE if hot else (Pal.INK if enabled else Pal.SCAB_DEEP)
	if hot:
		draw_rect(r, ink)
	elif not enabled:
		draw_rect(r, Color(Pal.ASH_LIGHT, MachineSheetDismantle.OFF_A))
	draw_rect(r.grow(-1.5), ink, false, 3.0)
	draw_rect(r.grow(-6.5), text if hot else ink, false, 1.0)
	var f := DocFont.BOLD
	var say := tr("UI_REPAIR_DO")
	var num := str(_price)
	var px := PX
	while px > MIN_PX and _row(f, say, num, px) > size.x - PAD * 2.0:
		px -= 1
	var x := roundf((size.x - _row(f, say, num, px)) * 0.5)
	var y := roundf((size.y + f.get_ascent(px) - f.get_descent(px)) * 0.5) + 1.0
	draw_string(f, Vector2(x, y), say, HORIZONTAL_ALIGNMENT_LEFT, -1, px, text)
	x += _w(f, say, px) + PRICE_GAP
	draw_string(f, Vector2(x, y), num, HORIZONTAL_ALIGNMENT_LEFT, -1, px, text if enabled else Pal.BLOOD)
	x += _w(f, num, px) + GAP
	draw_texture_rect(UiAssets.texture(VALVE), Rect2(x, roundf((size.y - ICON) * 0.5), ICON, ICON), false,
		Color(1, 1, 1, 1.0 if enabled else OFF_A))


static func _row(f: Font, say: String, num: String, px: int) -> float:
	return _w(f, say, px) + PRICE_GAP + _w(f, num, px) + GAP + ICON


static func _w(f: Font, s: String, px: int) -> float:
	return ceilf(f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x)
