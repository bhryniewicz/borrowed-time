# Karta Czesci: daje czesci od razu (Run.add_parts).
class_name AddParts
extends CardEffect

@export var part: PartDef
@export_range(1, 20) var count: int = 1   # ROBOCZE


func apply(_run: Node, _source: StringName) -> bool:
	if part == null or not can_apply():
		return false
	Run.add_parts(part.id, count)
	return true


func _validate() -> PackedStringArray:
	var out := PackedStringArray()
	if part == null:
		out.append("AddParts: brak part")
	if count < 1:
		out.append("AddParts: count < 1")
	return out
