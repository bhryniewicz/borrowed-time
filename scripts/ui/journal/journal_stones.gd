# Dwa kamienie kategorii Dziennika na dole ekranu (autor 28 i 29.12.2026): te same co rodziny Maszyn i postacie
# (CharStoneRow: rysunek, stany, ugięcie), z ikonami `journal_glyph_<id>` i złotym światłem. Bez podpisów, dymków
# i znacznika nowości.
extends CharStoneRow

const GLYPH_ID := "journal_glyph_%s"
const NAME_KEYS: Array[String] = ["UI_JOURNAL_STATS", "UI_JOURNAL_CREATURES"]  # tylko dla czytnika ekranu


func setup(ids: Array[StringName], selected_i: int) -> void:
	name = "Categories"
	set_items(ids.map(func(id: StringName) -> Dictionary: return {"id": id, "unlocked": true}), selected_i)
	for i in _tiles.size():
		_tiles[i].accessibility_name = tr(NAME_KEYS[i])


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


func _draw_tile(t: Control, i: int) -> void:
	super(t, i)  # sam kamień – glifu postaci o takim id nie ma
	var at := Vector2.ONE * OUTLINE + (STONE - Vector2.ONE * GLYPH) * 0.5
	t.draw_texture_rect(UiAssets.texture(StringName(GLYPH_ID % str(_items[i]["id"]))),
		Rect2(at.round(), Vector2.ONE * GLYPH), false)
