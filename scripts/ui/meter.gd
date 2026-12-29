# Meter (system designu, Fundamenty): pasek z twardą krawędzią. `kind` → wariant Theme
# (dziś tylko `cycle`; dawne paski z klepsydrą usunięte 28.12.2026). Wartość 0–1 ustawia rodzic.
class_name Meter
extends ProgressBar

const VARIANTS := {
	&"cycle": &"MeterCycle",
}

@export var kind: StringName = &"cycle":
	set(v):
		kind = v
		theme_type_variation = VARIANTS.get(v, &"MeterCycle")


# D239: `show_percentage` wyłączone już w konstruktorze – inaczej minimalna wysokość ProgressBara liczona
# z fontu (ok. 20 px) zostaje w `size` paska ustawionego przed wejściem do drzewa (pasek cyklu Maszyny).
func _init() -> void:
	show_percentage = false


func _ready() -> void:
	theme_type_variation = VARIANTS.get(kind, &"MeterCycle")
	show_percentage = false
