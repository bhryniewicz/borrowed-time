# Karta Klucza: zapisuje klucz na stale (Meta.keys). M8: klucz otwiera pomieszczenie (Rooms, docs/mechaniki/rooms.md).
class_name UnlockKey
extends CardEffect

@export var key_id: StringName


func apply(_run: Node, _source: StringName) -> bool:
	if key_id == &"":
		return false
	return Meta.add_key(key_id)


func can_apply() -> bool:
	return key_id != &""


func is_redundant() -> bool:
	return key_id == &"" or Meta.has_key(key_id)


func _validate() -> PackedStringArray:
	var out := PackedStringArray()
	if key_id == &"":
		out.append("UnlockKey: brak key_id")
	elif not Rooms.is_room(key_id):
		out.append("UnlockKey: klucz '%s' nie otwiera zadnego pomieszczenia (Rooms.ROOMS)" % key_id)
	return out
