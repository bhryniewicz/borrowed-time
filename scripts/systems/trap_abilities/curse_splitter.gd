# Pieczec zwierciadlana (Rozdzielacz klatw): najslabsza z pulapek (ta albo sasiad, najnizszy ulamek zycia) dostaje
# lustro. Czesc ciosow idzie w lustro (absorb), a sila calego ciosu × thorns wraca do bijacego przy najblizszym pulsie.
# Liczby: data/trap_abilities/curse_splitter.json.
extends "res://scripts/systems/trap_abilities/base.gd"

## Oslaniana pulapka padla albo zniknela przed czasem.
const END_TARGET_LOST: StringName = &"target_lost"


## Naladowana czeka, az ktos stanie przy najslabszej; naprawiona w tym czasie powyzej progu lustra nie dostaje.
func aim() -> Dictionary:
	var weakest := machine()
	for m: MachineSystem.MachineInst in near():
		if _life(m) < _life(weakest):
			weakest = m
	if _life(weakest) >= float(cfg("trigger.pct", 0.0)):
		return {}
	var facing := creatures_near([weakest])
	return {"victims": facing, "machines": [weakest], "cell": weakest.cells[0]} if not facing.is_empty() else {}


func apply(target: Dictionary) -> void:
	var m: MachineSystem.MachineInst = target["machines"][0]
	memory["guarded"] = m.id
	spawn_zone(&"mirror", {"machines": [m], "cell": m.cells[0], "hp": num("hp"),
		"props": {"absorb": num("absorb"), "thorns": num("thorns")}})


func tick_active() -> void:
	var m := Run.machines.get_inst(int(memory.get("guarded", -1)))
	if m == null or MachineHealth.is_broken(m):
		stop(END_TARGET_LOST)


static func _life(m: MachineSystem.MachineInst) -> float:
	return m.hp / m.hp_max
