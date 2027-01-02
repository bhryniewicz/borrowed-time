# Wiersz obok paska życia bossa (ikona i zdanie na płytce HUD-u): odliczanie i trwające skutki umiejętności.
extends RefCounted

const GAP := 14.0
const ROW_H := 42.0
const ROW_GAP := 5.0
const ICON := 28.0
const PAD := 9.0


## Wiersz nr `i` (od góry) przy pasku `bar`, rysowany na `c` (dziecko PhaseHud).
static func draw(c: Control, bar: Control, i: int, icon: StringName, text: String, edge: Color) -> void:
	var f := c.get_theme_font(&"font", &"LabelBody")
	var px := c.get_theme_font_size(&"font_size", &"LabelBody")
	var w := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var at := Vector2(bar.position.x + PhaseBossBar.FULL.x + GAP,
		bar.position.y + PhaseBossBar.IN.get_center().y - ROW_H * 0.5 - 6.0 + i * (ROW_H + ROW_GAP))
	var box := Rect2(at.round(), Vector2(roundf(PAD * 3.0 + ICON + w), ROW_H))
	PhaseBossBar.plate(c, box)
	c.draw_rect(box.grow(-3.0), edge, false, 3.0)
	c.draw_texture_rect(UiAssets.texture(icon),
		Rect2(box.position + Vector2(PAD, (ROW_H - ICON) * 0.5), Vector2(ICON, ICON)), false)
	PhaseBossBar.say(c, f, px, text, box.position + Vector2(PAD * 2.0 + ICON + w * 0.5, ROW_H * 0.5 - 1.0), Pal.BONE)
