# Karta Czasu / klatwa: natychmiast dodaje (amount > 0) lub zabiera (amount < 0) piasek.
# Ujemna kwota moze zakonczyc zycie (karta mowi o tym uczciwie).
class_name AddSand
extends CardEffect

@export_range(-3600.0, 3600.0) var amount: float = 45.0   # s piasku, ROBOCZE


func apply(_run: Node, _source: StringName) -> bool:
	if not can_apply():
		return false
	Hourglass.add_sand(amount, &"card")
	return true


func sand_value() -> float:
	return amount


func _validate() -> PackedStringArray:
	var out := PackedStringArray()
	if is_zero_approx(amount):
		out.append("AddSand: amount = 0 (karta nic nie robi)")
	return out
