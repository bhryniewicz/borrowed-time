# Oslepienie (Generator Swiatla Sakralnego): blysk na cala sale. Wszystkie stwory bija slabiej, a stojace przy tej
# pulapce sa na chwile ogluszone. Bez obrazen. Jednorazowa (duration_s 0) – trwaja tylko stany stworow.
# Liczby: data/trap_abilities/sacred_light.json.
extends "res://scripts/systems/trap_abilities/base.gd"


## Blyska, gdy na sali jest ktokolwiek.
func aim() -> Dictionary:
	var seen := creatures()
	return {"victims": seen, "machines": [machine()]} if not seen.is_empty() else {}


func apply(target: Dictionary) -> void:
	for v: VictimSystem.VictimInst in target["victims"]:
		status(v, &"blind", num("blind_s"), num("blind"))
	for v: VictimSystem.VictimInst in creatures_near([machine()]):
		status(v, &"stun", num("stun_s"))
