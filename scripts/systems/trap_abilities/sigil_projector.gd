# Ladunek sasiadow (Projektor sigili): sasiednie pulapki, ktore zadaja obrazenia, dostaja premie do kilku najblizszych
# uderzen. Sam projektor nie razi. Jednorazowa: niewykorzystany ladunek przepada po buff_s, kolejne odpalenie
# uzupelnia go do pelna (nie sumuje sie). Liczby: data/trap_abilities/sigil_projector.json.
extends "res://scripts/systems/trap_abilities/base.gd"


## Na pustej sali czeka naladowana, zeby ladunek nie przepadl, zanim ktos przyjdzie.
func aim() -> Dictionary:
	if creatures().is_empty():
		return {}
	var strikers := neighbors().filter(
		func(m: MachineSystem.MachineInst) -> bool: return TrapSystem.def_of(m).damage > 0.0)
	return {"victims": [], "machines": strikers} if not strikers.is_empty() else {}


func apply(target: Dictionary) -> void:
	for m: MachineSystem.MachineInst in target["machines"]:
		buff(m, &"charged", num("buff_s"), num("power"), int(num("charges")))
