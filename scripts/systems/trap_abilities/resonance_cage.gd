# Cela duchow (Klatka rezonansu): co kilkanascie sekund zabiera z sali stwora z najwiekszym zyciem (bossa nigdy) –
# pierscien jest wolny, a stwor nie idzie, nie bije i nic go nie rani. Po czasie wraca na wolny pierscien i traci
# czesc pelnego zycia (moze od tego zginac). Areszt, powrot i trwanie fali prowadzi field.gd.
# Liczby: data/trap_abilities/resonance_cage.json.
extends "res://scripts/systems/trap_abilities/base.gd"


func aim() -> Dictionary:
	var prey := strongest(creatures().filter(func(v: VictimSystem.VictimInst) -> bool: return v.boss == &""))
	return {"victims": prey, "ring": Run.chute.ring_of(prey[0].id)} if not prey.is_empty() else {}


func apply(target: Dictionary) -> void:
	for v: VictimSystem.VictimInst in target["victims"]:
		jail(v, num("jail_s"))


## Dokladna czesc pelnego zycia: bez premii Mlyna i Archiwum, bez stanow stwora.
func creature_released(v: VictimSystem.VictimInst) -> void:
	damage(v, v.hp_max * num("drain"), true)
