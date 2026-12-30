# ReelBonusLower – dół prawego panelu na czas bonusu (autor 24.12.2026: „napis BONUS wyrzucony, zębatki też, wstaw po
# prostu zwykłą ścianę”): mur zasłania kieszeń liczników i łuki zakładek (`bonus_volt_wall`).
# Zawsze pusty (autor 30.12.2026: „ten panel ma mieć tylko bonus, nic więcej”) – zostają bęben z wajchą, zegar
# i przycisk menu; nagrodę pokazuje tylko ReelBonusPrize na środku pola gry.
# Leży w paśmie odsłanianym razem z ramą bonusową (ReelBonus), nad licznikami i zakładkami – dlatego
# znikają i wracają dokładnie z łukiem.
class_name ReelBonusLower
extends Control

const DESIGN_H := 1080.0
const WALL_Y := 694.0  # góra grafiki muru (px panelu)
const EXTRA_Y := 700.0  # wyższy panel (inne proporcje ekranu): stąd powtarzane są dwa rzędy cegieł …
const EXTRA_H := 120.0
const FOOT_Y := 941.0  # … a wszystko od tej spoiny w dół trzyma się posadzki
const WALL := &"bonus_volt_wall"

var panel_h := DESIGN_H:
	set(v):
		if panel_h != v:
			panel_h = v
			queue_redraw()

var _wall: Texture2D


func _init() -> void:
	name = "BonusLower"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(1920, 1080)


func _ready() -> void:
	_wall = UiAssets.texture(WALL, Vector2i(519, 356))
	UiAssets.apply_filter(self, WALL)


func _draw() -> void:
	var sz := _wall.get_size()
	var top := FOOT_Y - WALL_Y
	var extra := maxf(0.0, panel_h - DESIGN_H)
	draw_texture_rect_region(_wall, Rect2(0, WALL_Y, sz.x, top), Rect2(0, 0, sz.x, top))
	var y := 0.0
	while y < extra:
		var h := minf(EXTRA_H, extra - y)
		draw_texture_rect_region(_wall, Rect2(0, FOOT_Y + y, sz.x, h), Rect2(0, EXTRA_Y - WALL_Y, sz.x, h))
		y += h
	draw_texture_rect_region(_wall, Rect2(0, FOOT_Y + extra, sz.x, sz.y - top), Rect2(0, top, sz.x, sz.y - top))
