# Wyladowanie tlumu (Kondensator strachu): strach zebrany z wlasnych uderzen razi pradem cala sale. Im wiecej stworow,
# tym mocniej dostaje kazdy z nich. Liczby: data/trap_abilities/fear_condenser.json.
extends "res://scripts/systems/trap_abilities/base.gd"


func aim() -> Dictionary:
	var all := creatures()
	return {"victims": all, "machines": [], "extra": {"heads": all.size()}} if not all.is_empty() else {}


## Liczba stworow z chwili odpalenia: zabici po drodze nie oslabiaja razenia pozostalych.
func apply(target: Dictionary) -> void:
	var each := num("per_head") * int(target["extra"]["heads"])
	for v: VictimSystem.VictimInst in target["victims"]:
		damage(v, each)
