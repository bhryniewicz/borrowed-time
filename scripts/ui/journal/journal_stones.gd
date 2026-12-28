# Dwa kamienie kategorii Dziennika u góry ekranu (autor 28.12.2026): te same co rodziny Maszyn i postacie (CharStoneRow:
# rysunek, stany, ugięcie), z ikonami `journal_glyph_<id>` i złotym światłem. Romb = coś nowego w tej kategorii.
extends CharStoneRow

const GLYPH_ID := "journal_glyph_%s"
const NAME_KEYS: Array[String] = ["UI_JOURNAL_STATS", "UI_JOURNAL_CREATURES"]
const NAME_PX := 19
const NAME_Y := 26.0  # linia tekstu pod kamieniem
const FRESH_AT := Vector2(18, 20)  # od prawego górnego rogu kamienia

var fresh := -1:  # kategoria z rombem (-1 – żadna)
	set(v):
		if v != fresh:
			fresh = v
			_redraw()


func setup(ids: Array[StringName], selected_i: int) -> void:
	name = "Categories"
	set_items(ids.map(func(id: StringName) -> Dictionary: return {"id": id, "unlocked": true}), selected_i)


## Jak CharStoneRow._draw, tylko światło w złocie.
func _draw() -> void:
	var pulse := 1.0
	if not Settings.reduce_motion:
		pulse -= PULSE * (0.5 - 0.5 * cos(_clock * TAU / PULSE_S))
	for i in _tiles.size():
		var lit := _light(i)
		if lit <= 0.0:
			continue
		var at := _tiles[i].position - Vector2.ONE * GLOW_PAD
		draw_texture(UiAssets.texture(SOFT_ID), at, Color(Pal.GOLD.lerp(Pal.GOLD_DARK, SOFT_MIX), lit * pulse * GLOW))
		draw_texture(UiAssets.texture(RIM_ID), at, Color(Pal.GOLD, lit * lerpf(1.0, pulse, 0.4) * GLOW))

	for i in _tiles.size():  # nazwa pod kamieniem
		var t := _tiles[i]
		var at := Vector2(t.position.x - GAP * 0.5, t.position.y + t.size.y + NAME_Y)
		draw_string_outline(DocFont.BOLD, at, tr(NAME_KEYS[i]), HORIZONTAL_ALIGNMENT_CENTER, t.size.x + GAP, NAME_PX, 6,
			Pal.VOID_DEEP)
		draw_string(DocFont.BOLD, at, tr(NAME_KEYS[i]), HORIZONTAL_ALIGNMENT_CENTER, t.size.x + GAP, NAME_PX,
			Pal.BONE if i == _sel else Pal.FLESH)


func _draw_tile(t: Control, i: int) -> void:
	super(t, i)  # sam kamień – glifu postaci o takim id nie ma
	var at := Vector2.ONE * OUTLINE + (STONE - Vector2.ONE * GLYPH) * 0.5
	t.draw_texture_rect(UiAssets.texture(StringName(GLYPH_ID % str(_items[i]["id"]))),
		Rect2(at.round(), Vector2.ONE * GLYPH), false)
	if i == fresh:
		MachinePermit.diamond(t, Vector2(STONE.x - FRESH_AT.x, FRESH_AT.y), 10, Pal.INK)
		MachinePermit.diamond(t, Vector2(STONE.x - FRESH_AT.x, FRESH_AT.y), 7, Pal.GOLD)
