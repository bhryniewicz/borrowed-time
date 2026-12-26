# Sciana pieczeci (Generator pieczeci): bariera przed ta pulapka i jej sasiadami. Bierze na siebie wszystkie ciosy,
# a stwory w drodze staja przed nia. Gdy peka albo gasnie, odlamki ogluszaja stojacych przy oslonietych pulapkach.
# Wzor dla pozostalych umiejetnosci. Liczby: data/trap_abilities/seal_generator.json.
extends "res://scripts/systems/trap_abilities/base.gd"


## Sciana ma sens, gdy ktos stoi przy ktorejs z oslanianych pulapek.
func aim() -> Dictionary:
	var guarded := near()
	var facing := creatures_near(guarded)
	return {"victims": facing, "machines": guarded} if not facing.is_empty() else {}


func apply(target: Dictionary) -> void:
	spawn_zone(&"wall", {"machines": target["machines"], "hp": num("hp"),
		"props": {"absorb": 1.0, "stop_walk": 1.0}})


## Zapamietuje, gdzie stala: sasiad naprawiony w trakcie nie byl za sciana. Potem od razu finish().
func zone_ended(z: RefCounted, reason: StringName) -> void:
	memory["cells"] = z.get("cells").duplicate()
	super(z, reason)


func finish(reason: StringName) -> void:
	if reason != END_EXPIRED and reason != END_ZONE_GONE:
		return
	var cells: Array = memory.get("cells", [])
	var behind := near().filter(func(m: MachineSystem.MachineInst) -> bool: return cells.has(m.cells[0]))
	for v: VictimSystem.VictimInst in creatures_near(behind):
		status(v, &"stun", num("stun_s"))
