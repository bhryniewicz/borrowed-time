# Przycisk startu, wariant 3: sam znaczek – okrągła pieczęć lakowa z monogramem firmy („U” z rogami) i mały podpis.
# Najechanie – jaśniejszy lak, podpis `bone`; wciśnięcie – pieczęć 6 px w dół; zablokowany – zastygły szary lak.
class_name CharBeginButtonSeal
extends CharBeginButton

const SIZE := Vector2(300, 206)
const SEAL := Vector2(156, 156)
const CAPTION := Rect2(0, 162, 300, 40)


func base_size() -> Vector2:
	return SIZE


func press_shift() -> float:
	return 6.0


func _draw() -> void:
	var x := (SIZE.x - SEAL.x) * 0.5
	var id := _state_id("begin_seal")
	draw_texture_rect(UiAssets.texture(id), Rect2(x + SHADOW, 4.0 + SHADOW, SEAL.x, SEAL.y), false, Pal.INK)
	_tex(id, Vector2(x, 4.0 + roundf(_shift)))
	var col := Pal.FLESH if disabled else (Pal.BONE if _hovered() or _sunk() else Pal.BONE_SHADE)
	_caption(CAPTION, col, HORIZONTAL_ALIGNMENT_CENTER, true)
