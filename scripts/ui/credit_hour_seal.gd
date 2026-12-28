# CreditHourSeal – PŁACĘ na druku „Przedłużenie terminu”: pole na pieczątkę działu ze znakiem dłoni (autor 29.12.2026).
# Klik w pole = strzałka „Płacę” w stopce druku; klawiatura używa strzałki. Bez zaznaczonej kary całkiem blade.
class_name CreditHourSeal
extends "res://scripts/ui/paper_sign_field.gd"

## Odcisk, który zostaje na druku – JEDYNE miejsce wyboru: podbija dział umów, nie firma (autor 24.12.2026).
## Propozycje (art/v3/gen_stamp_signs.py): teczka, spinacz z pieczęcią, podpis z datownikiem; dawny – `undevil_stamp`.
const STAMPS: Array[StringName] = [&"stamp_staff_folder", &"stamp_staff_seal", &"stamp_staff_sign", &"undevil_stamp"]
const STAMP := &"stamp_staff_folder"

static var stamp_id := STAMP  # inna propozycja tylko z sondy (`--seal=`)


func _init(r: Rect2) -> void:
	super(r, HAND, "UI_CREDIT_WAIVER_PAY")
	name = "Seal"
	word.uppercase = false
	_keys = false
	focus_mode = Control.FOCUS_NONE
	use(stamp_id)
	set_ready(false)


## Kara zaznaczona – można płacić.
func set_ready(on: bool) -> void:
	enabled = on
