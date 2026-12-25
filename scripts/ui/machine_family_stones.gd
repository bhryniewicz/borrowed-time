# MachineFamilyStones – kategorie Maszyn na dole ekranu MASZYNY (autor 27.12.2026): DOKŁADNIE te same kamienie co na
# ekranie wyboru postaci (CharStoneRow: rysunek, stany, przebieg światła, ugięcie), inne są tylko ikony
# (`mbuild_glyph_<rodzina>`) i barwy światła: WYROK czerwona, POKUTA zielona, PRÓBA biała. Bez napisów
# i bez dymka (autor). Romb = nieobejrzany schemat w tej kategorii. Nic nie liczy.
class_name MachineFamilyStones
extends CharStoneRow

const LIGHT := {
	&"verdict": {"main": Pal.BLOOD, "glow": Pal.ALARM},
	&"trial": {"main": Pal.BONE_SHADE, "glow": Pal.BONE},
	&"penance": {"main": Pal.GRACE_DARK, "glow": Pal.GRACE},
	# rodziny pułapek (25.12.2026): mechaniczne, Tesla, łapanie duchów, pieczęcie
	&"mech": {"main": Pal.BONE_SHADE, "glow": Pal.BONE},
	&"tesla": {"main": Pal.VOLT_DARK, "glow": Pal.VOLT},
	&"ecto": {"main": Pal.GRACE_DARK, "glow": Pal.GRACE},
	&"seal": {"main": Pal.BLOOD, "glow": Pal.ALARM},
	&"seal_locked": {"main": Pal.SCAB, "glow": Pal.SCAB},
}
const GLYPH_ID := "mbuild_glyph_%s"
const FRESH_AT := Vector2(18, 20)  # od prawego górnego rogu kamienia

var _fresh: Dictionary = {}  # rodzina → true
var _locked: Array = []  # rodziny do kupienia w Sklepie: glif i światło `<rodzina>_locked`


func setup(families: Array[StringName], selected_i: int) -> void:
	name = "Families"
	set_items(families.map(func(f: StringName) -> Dictionary: return {"id": f, "unlocked": true}), selected_i)


func set_fresh(families: Dictionary) -> void:
	if families != _fresh:
		_fresh = families
		_redraw()


func set_locked(families: Array) -> void:
	_locked = families
	_redraw()


func _family(i: int) -> StringName:
	return (_items[i] as Dictionary)["id"]


## Klucz wyglądu kamienia: rodzina albo jej zgaszony wariant.
func _look(i: int) -> StringName:
	return StringName("%s_locked" % _family(i)) if _locked.has(_family(i)) else _family(i)


## Jak CharStoneRow._draw, tylko barwy światła z LIGHT.
func _draw() -> void:
	var pulse := 1.0
	if not Settings.reduce_motion:
		pulse -= PULSE * (0.5 - 0.5 * cos(_clock * TAU / PULSE_S))
	for i in _tiles.size():
		var lit := _light(i)
		if lit <= 0.0:
			continue
		var c: Dictionary = LIGHT[_look(i)]
		var rim: Color = c["glow"]
		var at := _tiles[i].position - Vector2.ONE * GLOW_PAD
		draw_texture(UiAssets.texture(SOFT_ID), at, Color(rim.lerp(c["main"], SOFT_MIX), lit * pulse * GLOW))
		draw_texture(UiAssets.texture(RIM_ID), at, Color(rim, lit * lerpf(1.0, pulse, 0.4) * GLOW))


func _draw_tile(t: Control, i: int) -> void:
	super(t, i)  # sam kamień – glifu postaci o takim id nie ma
	var at := Vector2.ONE * OUTLINE + (STONE - Vector2.ONE * GLYPH) * 0.5
	t.draw_texture_rect(UiAssets.texture(StringName(GLYPH_ID % _look(i))), Rect2(at.round(), Vector2.ONE * GLYPH),
		false)
	if _fresh.has(_family(i)):
		MachinePermit.diamond(t, Vector2(STONE.x - FRESH_AT.x, FRESH_AT.y), 10, Pal.INK)
		MachinePermit.diamond(t, Vector2(STONE.x - FRESH_AT.x, FRESH_AT.y), 7, Pal.BONE)
