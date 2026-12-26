# Gluchy dzwon (Dzwonnica egzorcyzmow): jedno uderzenie oglusza wszystkie stwory na sali – nie ida i nie bija. Bez
# obrazen; bossa krocej (field.gd). Kto spadnie po uderzeniu, dziala normalnie.
# Liczby: data/trap_abilities/exorcism_bell.json.
extends "res://scripts/systems/trap_abilities/base.gd"


## Pusta sala = dzwon czeka naladowany na pierwszego stwora.
func aim() -> Dictionary:
	var all := creatures()
	return {"victims": all, "machines": [machine()]} if not all.is_empty() else {}


func apply(target: Dictionary) -> void:
	for v: VictimSystem.VictimInst in target["victims"]:
		status(v, &"stun", num("stun_s"))
