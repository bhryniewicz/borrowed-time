# Schemat = przepis na pulapke danego poziomu (KONCEPT §7). Instancje: res://data/schematics/<id>.tres
# (zawartosc – Projektant perkow). Specyfikacja: docs/mechaniki/trap_verdict.md.
class_name SchematicDef
extends Resource

const PARTS_DIR := "res://data/parts/"

@export var id: StringName                                    # np. pendulum_1
@export var name_key: String                                  # SCHEM_<ID> w strings.csv
@export var trap: TrapDef
@export_range(1, 3) var level: int = 1
@export var parts: Dictionary[StringName, int] = {}          # id czesci -> ilosc
@export_range(0.0, 600.0) var sand_cost: float = 20.0       # s piasku za budowe, ROBOCZE
@export_range(0, 50) var durability_bonus: int = 0          # + do TrapDef.base_durability, ROBOCZE
@export_range(0.1, 10.0) var yield_mult: float = 1.0        # mnoznik Dusz/Krwi/piasku z pulapki, ROBOCZE
@export var starter: bool = false                            # znany od poczatku gry (bez odkrycia)


func _validate() -> PackedStringArray:
	var out := PackedStringArray()
	if id == &"":
		out.append("brak id")
	if trap == null:
		out.append("brak trap (TrapDef)")
	if level < 1 or level > 3:
		out.append("level %d poza zakresem 1–3" % level)
	if parts.is_empty():
		out.append("UWAGA: schemat bez czesci")
	for part_id: StringName in parts:
		if int(parts[part_id]) <= 0:
			out.append("czesc '%s': ilosc musi byc > 0" % part_id)
		if not ResourceLoader.exists(PARTS_DIR + String(part_id) + ".tres"):
			out.append("czesc '%s' nie istnieje w %s" % [part_id, PARTS_DIR])
	if sand_cost < 0.0:
		out.append("sand_cost < 0")
	return out


## Trwalosc bez perkow: TrapDef.base_durability + durability_bonus.
func base_max_durability() -> int:
	if trap == null:
		return 0
	return trap.base_durability + durability_bonus
