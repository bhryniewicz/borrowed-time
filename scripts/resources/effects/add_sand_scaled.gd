# Karta Czasu / klatwa skalowana do dlugosci zycia (M7, D-068 – Czarna Koperta):
# dodaje (ratio > 0) lub zabiera (ratio < 0) ratio x Run.stat(&"start_sand") s piasku. Ujemna moze zabic.
class_name AddSandScaled
extends CardEffect

@export_range(-5.0, 5.0) var ratio: float = 0.5   # ulamek start_sand, ROBOCZE


## Kwota w s przy obecnych statach (ta sama liczba w UI i w apply).
func amount() -> float:
	return ratio * Run.stat(&"start_sand")


func apply(_run: Node, _source: StringName) -> bool:
	if not can_apply():
		return false
	Hourglass.add_sand(amount(), &"card")
	return true


func sand_value() -> float:
	return amount()


func _validate() -> PackedStringArray:
	var out := PackedStringArray()
	if is_zero_approx(ratio):
		out.append("AddSandScaled: ratio = 0 (karta nic nie robi)")
	return out
