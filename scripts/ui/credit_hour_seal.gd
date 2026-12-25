# CreditHourSeal – pole stempla po prawej na druku „Przedłużenie terminu” (autor 24.12.2026: treść z lewej, stempel
# z prawej). Samo pole: klika się strzałkę „Płacę” w stopce druku (CreditHourForm), stempel spuszcza druk. Wskazana
# strzałka zostawia tu blady ślad pieczęci (`ghost`). `use(id)` – inny odcisk (wynik losowania).
class_name CreditHourSeal
extends Control

## Odcisk, który zostaje na druku – JEDYNE miejsce wyboru: podbija dział umów, nie firma (autor 24.12.2026).
## Propozycje (art/v3/gen_stamp_signs.py): teczka, spinacz z pieczęcią, podpis z datownikiem; dawny – `undevil_stamp`.
const STAMPS: Array[StringName] = [&"stamp_staff_folder", &"stamp_staff_seal", &"stamp_staff_sign", &"undevil_stamp"]
const STAMP := &"stamp_staff_folder"
const GHOST_A := 0.2
const TILT := -4.0
const PAD := 15.0

static var stamp_id := STAMP  # inna propozycja tylko z sondy (`--seal=`)

var imprint: TextureRect  # odcisk, który zostaje na druku
var _done := false


func _init(r: Rect2) -> void:
	name = "Seal"
	position = r.position
	size = r.size
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	use(stamp_id)


## Odcisk, który spadnie na pole – zawsze jeden, nowy zastępuje poprzedni.
func use(id: StringName) -> void:
	if imprint != null:
		imprint.queue_free()
	imprint = LevelPaper.stamp(Rect2(Vector2.ZERO, size).grow(-PAD), TILT, id)
	imprint.visible = false
	add_child(imprint)


## Stempel w drodze: pole puste. `show_print` – odcisk już na papierze.
func close(show_print := false) -> void:
	_done = true
	imprint.visible = show_print
	imprint.modulate.a = 1.0


func clear() -> void:
	_done = false
	use(stamp_id)


func ghost(on: bool) -> void:
	if not _done:
		imprint.visible = on
		imprint.modulate.a = GHOST_A
