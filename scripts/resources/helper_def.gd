# Klasa pomocnika (KONCEPT §6): Kat / Spowiednik. Instancje: res://data/helpers/<id>.tres.
# M3: wybor klasy po nawroceniu (Run.helpers). M6: dzialanie i utrzymanie – HelperSystem (docs/mechaniki/helpers.md).
class_name HelperDef
extends Resource

enum Upkeep { SAND, BLOOD }

@export var id: StringName                                    # executioner / confessor
@export var name_key: String                                  # HELPER_<ID> w strings.csv
@export var sprite: Texture2D                                 # HD 32x48 (D-009)
@export var icon: Texture2D                                   # 16x14 (HELPERS x/2, OUTCOMES)
@export var upkeep_type: Upkeep = Upkeep.SAND
@export_range(0.0, 600.0) var upkeep_per_min: float = 0.0    # utrzymanie na minute czasu gry: Krew (BLOOD) albo s piasku (SAND), ROBOCZE


func _validate() -> PackedStringArray:
	var out := PackedStringArray()
	if id == &"":
		out.append("brak id")
	if upkeep_per_min < 0.0:
		out.append("upkeep_per_min < 0")
	return out
