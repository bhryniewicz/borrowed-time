# SettingsTab – zakładka Ustawień jako sam napis (23.12.2026, autor: „jak główne menu – po prostu teksty”): krój
# i kreska pozycji menu głównego (MenuTextButton), szerokość = napis. Wybrana zakładka (`active`) wygląda jak wskazana
# pozycja menu: napis `bone` i bordowa kreska; gdy fokus klawiatury / pada jest niżej, kreska przygasa do `scab`.
# Najechana, niewybrana – jaśnieje sam napis.
class_name SettingsTab
extends MenuItemButton

const PX := 52
const PAD := 34.0
const H := 72.0
const BAR_Y := 60.0

var active := false:
	set(v):
		active = v
		queue_redraw()
var _on := 0.0  # siła kreski 0…1


func _ready() -> void:
	super()
	_on = 1.0 if active else 0.0


func item_size(_big: bool) -> Vector2:
	return Vector2(ceilf(_text_w() + PAD * 2.0), H)


func _text_w() -> float:
	return ScreenBanner.title_font().get_string_size(ScreenBanner.title_case(text), HORIZONTAL_ALIGNMENT_LEFT, -1, PX).x


func _process(delta: float) -> void:
	super(delta)
	var to := 1.0 if active else 0.0
	_on = to if Settings.reduce_motion else move_toward(_on, to, delta / FADE_S)


func _draw() -> void:
	var dy := _dy()
	if _on > 0.0:
		var half := (_text_w() * 0.5 + MenuTextButton.BAR_OUT) * _on
		var c := Vector2(size.x * 0.5, BAR_Y + dy)
		var lit := has_focus() or not by_keys
		draw_colored_polygon(MenuTextButton.brush(c + Vector2(2, 3), half, MenuTextButton.BAR_H), Pal.INK)
		draw_colored_polygon(MenuTextButton.brush(c, half, MenuTextButton.BAR_H), Pal.BLOOD if lit else Pal.SCAB)
	var col := Pal.FLESH.lerp(Pal.BONE, maxf(_heat, _on))
	_line(ScreenBanner.title_font(), PX, MenuTextButton.CAP, ScreenBanner.title_case(text),
		Rect2(0, dy - 2.0, size.x, H - 14.0), col, 10, 3)
