# Pasek Wagi (makieta ScreenCellar .cl-scale): 3 strefy (BLOODY 35% · 50/50 30% · SOULFUL), krawędź ink 3,
# znacznik `bone` 8×32. `share` = udział Dusz 0–1, `zone` = 1/2/3 – podaje rodzic (M1: 0.5 i 2, zaślepka).
class_name ScalesBar
extends Control

const BORDER := 3
const Z1 := 0.35
const Z2 := 0.30

@export_range(0.0, 1.0) var share: float = 0.5:
	set(v):
		share = v
		queue_redraw()
@export_range(1, 3) var zone: int = 2:
	set(v):
		zone = v
		queue_redraw()


func _ready() -> void:
	custom_minimum_size.y = 20
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var w := size.x
	var h := size.y
	draw_rect(Rect2(0, 0, w, h), Pal.INK)
	var ix := float(BORDER)
	var iw := w - 2 * BORDER
	var ih := h - 2 * BORDER
	var x1 := roundf(iw * Z1)
	var x2 := roundf(iw * (Z1 + Z2))
	# strefa 1 (Krew)
	_zone(Rect2(ix, BORDER, x1, ih), Pal.BLOOD if zone == 1 else Pal.SCAB, Pal.ALARM if zone == 1 else null)
	# strefa 2 (50/50) z kreskami ink 2
	draw_rect(Rect2(ix + x1, BORDER, x2 - x1, ih), Pal.INK)
	_zone(Rect2(ix + x1 + 2, BORDER, x2 - x1 - 4, ih), Pal.ASH_LIGHT if zone == 2 else Pal.PANEL,
			Pal.BONE_SHADE if zone == 2 else null)
	# strefa 3 (Dusze)
	_zone(Rect2(ix + x2, BORDER, iw - x2, ih), Pal.ASH_LIGHT if zone == 3 else Pal.VOID_2,
			Pal.BONE if zone == 3 else null)
	# znacznik
	var mx := roundf(ix + iw * share) - 4
	draw_rect(Rect2(mx, BORDER - 9, 8, 32), Pal.INK)
	draw_rect(Rect2(mx + 2, BORDER - 7, 4, 28), Pal.BONE)


func _zone(r: Rect2, fill: Color, top: Variant) -> void:
	draw_rect(r, fill)
	if top != null:
		draw_rect(Rect2(r.position, Vector2(r.size.x, 3)), top as Color)
