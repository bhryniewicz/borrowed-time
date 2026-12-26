# Solny odrzut (Pompa solna): przy tloku na sali fala solanki rani wszystkie stwory i cofa je – do pulapek ida od nowa
# i w tym czasie nie bija. Bossa odrzuca krocej (field.gd push). Liczby: data/trap_abilities/salt_pump.json.
extends "res://scripts/systems/trap_abilities/base.gd"


func aim() -> Dictionary:
	var all := creatures()
	return {"victims": all, "machines": []} if not all.is_empty() else {}


## Zabity fala nie jest juz odrzucany (push pomija martwych).
func apply(target: Dictionary) -> void:
	for v: VictimSystem.VictimInst in target["victims"]:
		damage(v, num("damage"))
		push(v, num("push_s"))
