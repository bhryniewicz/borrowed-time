# Pieczec zwierciadlana (Rozdzielacz klatw): co kilka uderzen sasiadow (Rozdzielacz sam nie bije, wiec trigger.scope
# near) najslabsza z pulapek (ta albo sasiad, najnizszy ulamek zycia, takze zdrowa) dostaje lustro. Czesc ciosow idzie
# w lustro (absorb), a sila calego ciosu × thorns wraca do bijacego przy najblizszym pulsie.
# Po zgasnieciu lustra przerwa trigger.cooldown_s – uderzenia sie wtedy nie licza (szybki sasiad nie trzyma go stale).
# Liczby: data/trap_abilities/curse_splitter.json.
extends "res://scripts/systems/trap_abilities/base.gd"

## Oslaniana pulapka padla albo zniknela przed czasem.
const END_TARGET_LOST: StringName = &"target_lost"


## Remis: najpierw Rozdzielacz, potem sasiedzi w kolejnosci budowy. Przy najslabszej nikt nie musi stac – Rozdzielacz
## i tak dzieli na nia ciosy sasiadow. Pusta sala: czeka.
func aim() -> Dictionary:
	var weakest := machine()
	for m: MachineSystem.MachineInst in near():
		if _life(m) < _life(weakest):
			weakest = m
	if creatures().is_empty():
		return {}
	return {"victims": creatures_near([weakest]), "machines": [weakest], "cell": weakest.cells[0]}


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
