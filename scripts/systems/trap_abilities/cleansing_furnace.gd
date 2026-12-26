# Wypalony krag (Piec oczyszczenia): plonacy krag na posadzce przy pulapce, przy ktorej stoi najwiecej stworow (cala
# sala, nie tylko sasiedzi). Pali kazdego, kto przy niej stoi, takze tych, ktorzy przyjda w trakcie. Gdy gasnie,
# stojacy w nim zostaja podpaleni. Krag lezy na miejscu siatki: pulapka padnie = stwory z niego wychodza.
# Liczby: data/trap_abilities/cleansing_furnace.json.
extends "res://scripts/systems/trap_abilities/base.gd"


## Remis: pierwsza w kolejnosci stawiania.
func aim() -> Dictionary:
	var best: MachineSystem.MachineInst = null
	var inside: Array = []
	for m: MachineSystem.MachineInst in MachineHealth.working():
		var here := creatures_near([m])
		if here.size() > inside.size():
			best = m
			inside = here
	return {"victims": inside, "machines": [best], "cell": best.cells[0]} if best != null else {}


func apply(target: Dictionary) -> void:
	memory["cell"] = target["cell"]
	spawn_zone(&"ring", {"machines": target["machines"], "cell": target["cell"], "props": {"dps": num("dps")}})


## Podpala tylko krag, ktory wypalil sie do konca (nie koniec fali ani zepsuty piec).
func finish(reason: StringName) -> void:
	if reason != END_EXPIRED:
		return
	var cell := int(memory.get("cell", -1))
	var at := MachineHealth.working().filter(func(m: MachineSystem.MachineInst) -> bool: return m.cells[0] == cell)
	for v: VictimSystem.VictimInst in creatures_near(at):
		status(v, &"burn", num("burn_s"), num("burn"))
