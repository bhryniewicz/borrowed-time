# Rozdarcie (Separator dusz): stwor z najwiekszym zyciem traci czesc obecnego zycia, a oderwana dusza uderza z ta sama
# sila w drugiego w kolejnosci. Boss traci mniejsza czesc. Bez Dusz za rozdarcie – te daje tylko zwykle dobicie.
# Obrazenia sa czescia zycia, wiec nie rosna od premii ani stanow. Liczby: data/trap_abilities/soul_separator.json.
extends "res://scripts/systems/trap_abilities/base.gd"

const VICTIMS_HIT := 2


## victims[0] = rozdzierany, victims[1] = trafiony oderwana dusza (moze go nie byc).
func aim() -> Dictionary:
	var pair := strongest(creatures(), VICTIMS_HIT)
	return {"victims": pair, "machines": [machine()]} if not pair.is_empty() else {}


func apply(target: Dictionary) -> void:
	var pair: Array = target["victims"]
	var torn: VictimSystem.VictimInst = pair[0]
	var soul := damage(torn, torn.hp * num("cut" if torn.boss == &"" else "boss_cut"), true)
	if pair.size() == VICTIMS_HIT:
		damage(pair[1], soul, true)
