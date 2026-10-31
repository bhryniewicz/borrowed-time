# Wyglad / typ potepionego (twarz, maska, worek). Instancje: res://data/victims/<id>.tres.
# Grzech NIE jest tutaj – losuje go VictimSystem na kazda ofiare (brief M3 Q8). Specyfikacja: docs/mechaniki/trap_trial.md.
class_name VictimDef
extends Resource

@export var id: StringName                                    # face / mask / bag
@export var name_key: String                                  # VICTIM_<ID> w strings.csv
@export_range(0, 9) var look: int = 0                        # indeks wygladu w UI (0 twarz, 1 maska, 2 worek – jak M2)
@export var sprite: Texture2D
@export_range(0.0, 100.0) var spawn_weight: float = 1.0      # waga losowania typu ofiary, ROBOCZE
@export_range(0.0, 5.0) var blood_mult: float = 1.0          # mnoznik Krwi za smierc, ROBOCZE
@export_range(0.0, 5.0) var soul_mult: float = 1.0           # mnoznik Dusz za smierc, ROBOCZE
@export_range(0, 10) var convert_extra_steps: int = 0        # + krokow nawrocenia ponad conversion_steps, ROBOCZE


func _validate() -> PackedStringArray:
	var out := PackedStringArray()
	if id == &"":
		out.append("brak id")
	if spawn_weight <= 0.0:
		out.append("UWAGA: spawn_weight 0 – ofiara nigdy nie przyjdzie")
	if blood_mult <= 0.0 and soul_mult <= 0.0:
		out.append("UWAGA: ofiara bez Krwi i Dusz")
	return out
