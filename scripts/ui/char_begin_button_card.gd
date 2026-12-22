# Przycisk startu, wariant 1: karta zegarowa pracownika w szczelinie czytnika Undevil Inc. Najechanie – karta wysuwa
# się i zapala się lampka; wciśnięcie – karta wjeżdża w czytnik („odbicie”); zablokowany – szara karta, zgaszona lampka.
class_name CharBeginButtonCard
extends CharBeginButton

const SIZE := Vector2(446, 176)
const CARD_AT := Vector2(24, 14)
const CARD_VISIBLE := 96.0  # część karty nad szczeliną (reszta w czytniku)
const CLOCK_AT := Vector2(0, 102)
const CLOCK_SIZE := Vector2(440, 68)
const LIP := 6.0  # szczelina: karta kończy się tyle px pod krawędzią czytnika
const HEAD := Rect2(18, 6, 330, 28)
const CAPTION := Rect2(14, 40, 364, 44)
const NOTE := Rect2(26, 18, 340, 40)


func base_size() -> Vector2:
	return SIZE


func hover_shift() -> float:
	return -10.0


func press_shift() -> float:
	return 14.0


func _draw() -> void:
	draw_rect(Rect2(CLOCK_AT + Vector2(SHADOW, SHADOW), CLOCK_SIZE), Pal.INK)
	_tex(_state_id("begin_clock"), CLOCK_AT)
	var y := CARD_AT.y + roundf(_shift)
	var id := &"begin_card_off" if disabled else &"begin_card"
	var tex := UiAssets.texture(id)
	var h := minf(tex.get_height(), CLOCK_AT.y + LIP - y)
	draw_texture_rect_region(tex, Rect2(CARD_AT.x, y, tex.get_width(), h), Rect2(0, 0, tex.get_width(), h))
	var o := Vector2(CARD_AT.x, y)
	_small(tr("UI_CS_FIRM"), Rect2(o + HEAD.position, HEAD.size), Pal.FLESH if disabled else Pal.BONE)
	var col := Pal.FLESH if disabled else (Pal.BLOOD if _hovered() and not _sunk() else Pal.VOID_DEEP)
	_caption(Rect2(o + CAPTION.position, CAPTION.size), col)
	if not disabled:
		_small(tr("UI_CS_PUNCH_CARD"), Rect2(CLOCK_AT + NOTE.position, NOTE.size),
			Pal.BONE if _hovered() or _sunk() else Pal.FLESH)
