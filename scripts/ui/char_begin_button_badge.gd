# Przycisk startu, wariant 2: identyfikator pracownika Undevil Inc. na klipsie – w okienku „zdjęcia” glif wybranej
# postaci, czerwony pasek firmy, napis i kod kreskowy. Najechanie – jaśniejsza oprawa i pasek, uniesienie 4 px;
# wciśnięcie – 4 px w dół; zablokowany – szary, bez glifu.
class_name CharBeginButtonBadge
extends CharBeginButton

const SIZE := Vector2(434, 194)
const HEAD := Rect2(24, 68, 380, 24)
const CAPTION := Rect2(118, 98, 288, 50)
const PHOTO := Rect2(22, 100, 84, 68)
const BODY := Rect2(0, 40, 428, 148)


func base_size() -> Vector2:
	return SIZE


func _draw() -> void:
	var o := Vector2(0, roundf(_shift))
	draw_rect(Rect2(BODY.position + Vector2(SHADOW + 4, SHADOW), BODY.size - Vector2(4, 0)), Pal.INK)
	_tex(_state_id("begin_badge"), o)
	_small(tr("UI_CS_FIRM"), Rect2(o + HEAD.position, HEAD.size), Pal.FLESH if disabled else Pal.BONE)
	if not disabled and glyph_id != NO_GLYPH:
		var tex := UiAssets.texture(glyph_id)
		var sz := tex.get_size()
		var crop := Rect2(0, (sz.y - PHOTO.size.y) * 0.5, sz.x, PHOTO.size.y)
		draw_texture_rect_region(tex, Rect2(o + PHOTO.position, PHOTO.size), crop)
	_caption(Rect2(o + CAPTION.position, CAPTION.size), Pal.FLESH if disabled else Pal.VOID_DEEP)
