# BuildPermitStamp – odcisk budowy na druku Maszyny (MachinePermit): ramka, linie i młot na kole zębatym, bez słów
# (autor: wariant B; art/v3/gen_machine_permits.py). Mniejszy od pola stempla, na jego środku.
class_name BuildPermitStamp
extends Control

const KIND := &"build_permit_plate_b"
const PX := Vector2(164, 81)


func _init(center: Vector2, deg: float) -> void:
	name = "Stamp"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = PX
	position = (center - PX * 0.5).round()
	pivot_offset = PX * 0.5
	rotation_degrees = deg
	add_child(LevelPaper.art(LevelPaper.scaled(KIND, Vector2i(PX)), Rect2(Vector2.ZERO, PX)))


## Krycie odcisku (blady ślad pod kursorem).
func fade(a: float) -> void:
	modulate.a = a
