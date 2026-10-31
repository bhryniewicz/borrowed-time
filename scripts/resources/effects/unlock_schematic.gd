# Karta Schematu: odblokowuje schemat na stale (Meta.schematics, przezywa smierc).
# Dziala takze po koncu zycia (to postep trwaly).
class_name UnlockSchematic
extends CardEffect

@export var schematic: SchematicDef


func apply(_run: Node, _source: StringName) -> bool:
	if schematic == null:
		return false
	return Meta.unlock_schematic(schematic.id)


func can_apply() -> bool:
	return schematic != null


func is_redundant() -> bool:
	return schematic == null or schematic.starter or Meta.has_schematic(schematic.id)


func _validate() -> PackedStringArray:
	var out := PackedStringArray()
	if schematic == null:
		out.append("UnlockSchematic: brak schematic")
	elif schematic.starter:
		out.append("UWAGA: UnlockSchematic na schemat startowy '%s' – karta zawsze wypadnie z puli" % schematic.id)
	return out
