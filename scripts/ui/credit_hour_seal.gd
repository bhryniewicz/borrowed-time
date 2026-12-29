# CreditHourSeal – PŁACĘ na druku „Przedłużenie terminu”: pole na pieczątkę firmy ze znakiem dłoni (autor 29.12.2026).
# Klik w pole = strzałka „Płacę” w stopce druku; klawiatura używa strzałki. Bez zaznaczonej kary całkiem blade.
class_name CreditHourSeal
extends "res://scripts/ui/paper_sign_field.gd"


func _init(r: Rect2) -> void:
	super(r, HAND, "UI_CREDIT_WAIVER_PAY")
	name = "Seal"
	word.uppercase = false
	_keys = false
	focus_mode = Control.FOCUS_NONE
	use()
	set_ready(false)


## Kara zaznaczona – można płacić.
func set_ready(on: bool) -> void:
	enabled = on
