# Czesc (data/parts/*.tres). W MVP jedna: Zlom (scrap) – D14, D14c. Licznik w Run.scrap (Run.earn/spend).
# Specyfikacja: docs/mechaniki/04_czesci_i_krysztaly.md §2.1.
class_name PartDef
extends Resource

@export var id: StringName = &""
@export var name_key: String = ""
@export var desc_key: String = ""
## 1 = pospolita (Zlom).
@export_range(1, 5) var rarity: int = 1
## id ikony 32 px w data/assets.json (Grafik).
@export var icon_id: StringName = &""


func _validate() -> PackedStringArray:
	var out := PackedStringArray()
	if id == &"":
		out.append("brak id")
	if id != &"scrap":
		out.append("jedyna czesc w MVP to scrap (D14c)")
	if name_key == "":
		out.append("brak name_key")
	return out
