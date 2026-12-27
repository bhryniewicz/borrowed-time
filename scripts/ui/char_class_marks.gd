# Trzy znaki klasy na dole karty pracownika, obok odznaki ukończenia (CharDoneBadge): wygrana bez umów, z umową NIMB,
# z umową Siarki (decyzja autora 27.12.2026). Zdobyty w kolorach, niezdobyty – blady odcisk (`_off`). Najechanie: dymek
# z nazwą i warunkiem. Dane: snapshot.characters[].marks [{id, got, name_key, desc_key}]; nic nie liczy.
# Grafiki `mark_<id>[_off]` 84×84 (art/v3/three/char_marks), na karcie pomniejszone do CELL.
extends Control

const CELL := Vector2(56, 56)
const GAP := 20.0
const BIG := Vector2(84, 84)
const TEX := "mark_%s%s"


## Jeden znak – osobny węzeł, żeby miał własny dymek.
class Mark extends TextureRect:
	var data := {}
	var art := &""

	func _make_custom_tooltip(_text: String) -> Object:
		return CharDoneBadge.tip(art, BIG, tr(str(data["name_key"])), tr(str(data["desc_key"])))


static func tex_id(m: Dictionary) -> StringName:
	return StringName(TEX % [m["id"], "" if bool(m["got"]) else "_off"])


func _init(marks: Array) -> void:
	name = "ClassMarks"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(marks.size() * (CELL.x + GAP) - GAP, CELL.y)
	for i in marks.size():
		var t := Mark.new()
		t.data = marks[i]
		t.art = tex_id(marks[i])
		t.name = "Mark_%s" % marks[i]["id"]
		t.texture = LevelPaper.scaled(t.art, Vector2i(CELL))
		t.position = Vector2(i * (CELL.x + GAP), 0)
		t.size = CELL
		t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		t.mouse_filter = Control.MOUSE_FILTER_PASS
		t.tooltip_text = tr(str(marks[i]["name_key"]))  # niepuste, by dymek ruszył
		add_child(t)
