# Grzech (data/sins/*.tres): 7 grzechow, niezalezny od Ciezaru (O4). Wagi rowne (ROBOCZE, mechaniki/05 §2.4).
class_name SinDef
extends Resource

@export var id: StringName = &""
@export var name_key: String = ""
## id ikony 16 px w data/assets.json (Grafik).
@export var icon_id: StringName = &""
@export var weight: float = 1.0


func _validate() -> PackedStringArray:
	var out := PackedStringArray()
	if id == &"":
		out.append("brak id")
	if weight <= 0.0:
		out.append("weight musi byc > 0")
	if name_key == "":
		out.append("brak name_key")
	return out
