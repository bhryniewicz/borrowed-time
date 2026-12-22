# StaffFileStone – reset w AKTACH PRACOWNIKA: kamień z tej samej ramki co towary i reset w Ladzie (`staff_reset_stone`,
# bez plakietki ceny – reset jest darmowy) ze strzałką `staff_reset_icon` w oknie. Najechanie / fokus – jaśniejszy
# kamień w czerwonej obwódce (aureola sklepu ginie na papierze), wciśnięcie – ciemniej i 2 px w dół, nieaktywny –
# przygaszony ze zgaszoną strzałką. Leży na papierze, więc rzuca miękki cień. Dźwięki i klik jak PlaqueButton.
class_name StaffFileStone
extends PlaqueButton

const SIZE := Vector2(114, 98)
const WINDOW := Vector2(57, 47)  # środek okna na strzałkę
const RIM := 4.0
const LIT := 1.7
const OFF_TINT := 0.88  # jak kamień resetu w sklepie
const SUNK_TINT := 0.72


func _init() -> void:
	super()
	name = "Reset"
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	custom_minimum_size = SIZE
	size = SIZE


func _fit() -> void:
	_fitted_text = text


func needed_width() -> float:
	return SIZE.x


func _draw() -> void:
	var sunk := _sunk() and not disabled
	var lit := _hovered() and not disabled
	var r := Rect2(Vector2(0, 2) if sunk and not Settings.reduce_motion else Vector2.ZERO, SIZE)
	var stone := UiAssets.texture(&"staff_reset_stone", Vector2i(142, 122))
	for i in 3:  # miękki cień na papierze
		draw_texture_rect(stone, Rect2(Vector2(2 + i, 3 + i * 2), SIZE), false, Color(Pal.INK, 0.28))
	if lit or sunk:
		draw_rect(r.grow(RIM), Pal.BLOOD if lit and not sunk else Pal.SCAB)
	var k := OFF_TINT if disabled else (SUNK_TINT if sunk else (LIT if lit else 1.0))
	draw_texture_rect(stone, r, false, Color(k, k, k))
	var icon := UiAssets.texture(&"staff_reset_icon", Vector2i(56, 56))
	var tint := Pal.ASH_LIGHT if disabled else (Color(SUNK_TINT, SUNK_TINT, SUNK_TINT) if sunk else Color.WHITE)
	draw_texture_rect(icon, Rect2((r.position + WINDOW - icon.get_size() * 0.5).round(), icon.get_size()), false, tint)
