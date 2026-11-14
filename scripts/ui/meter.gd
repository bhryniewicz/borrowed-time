# Meter (system designu, Fundamenty): pasek z twardą krawędzią. `kind` → wariant Theme
# (sand / blood / grace / thin / streak / wave / cycle; `odds` i `years` – M2/M9). Wartość 0–1 ustawia rodzic.
class_name Meter
extends ProgressBar

const VARIANTS := {
	&"sand": &"MeterSand", &"blood": &"MeterBlood", &"grace": &"MeterGrace",
	&"thin": &"MeterThin", &"streak": &"MeterStreak", &"years": &"MeterBlood",
	&"wave": &"MeterWave", &"cycle": &"MeterCycle",
}

@export var kind: StringName = &"sand":
	set(v):
		kind = v
		theme_type_variation = VARIANTS.get(v, &"MeterSand")


# D239: `show_percentage` wyłączone już w konstruktorze – inaczej minimalna wysokość ProgressBara liczona
# z fontu (ok. 20 px) zostaje w `size` paska ustawionego przed wejściem do drzewa (pasek cyklu Maszyny).
func _init() -> void:
	show_percentage = false


func _ready() -> void:
	theme_type_variation = VARIANTS.get(kind, &"MeterSand")
	show_percentage = false
