# Zdobyte znaki klasy na dole karty pracownika, za odznaką ukończenia (CharDoneBadge): wygrana bez umów, boss NIMB,
# boss Siarki. Niezdobytych nie widać (autor 29.12.2026). Bez dymków – gracz sam odkrywa, co znaczą (autor 28.12.2026).
# Czarny tusz z białym (`_ink`, ton 0) albo kolor (ton 1). Ton wspólny z odznaką: `ui.char_marks.tone`; `tone` w danych
# znaku ma pierwszeństwo (przyszły wyższy poziom). Dane: snapshot.characters[].marks [{id, got}]; nic nie liczy.
# Grafiki 84×84 (art/v3/three/char_marks), na karcie pomniejszone do CELL.
extends Control

const CELL := Vector2(56, 56)
const GAP := 20.0
const TEX := "mark_%s%s"


static func tex_id(m: Dictionary) -> StringName:
	return StringName(TEX % [m["id"], CharDoneBadge.tone_suffix(_tone(m))])


static func _tone(m: Dictionary) -> int:
	return int(m.get("tone", CharDoneBadge.tone()))


func _init(marks: Array) -> void:
	name = "ClassMarks"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(marks.size() * (CELL.x + GAP) - GAP, CELL.y)
	for i in marks.size():
		var t := TextureRect.new()
		t.name = "Mark_%s" % marks[i]["id"]
		t.texture = LevelPaper.scaled(tex_id(marks[i]), Vector2i(CELL))
		t.position = Vector2(i * (CELL.x + GAP), 0)
		t.size = CELL
		t.modulate = CharDoneBadge.tint(_tone(marks[i]))
		t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(t)
