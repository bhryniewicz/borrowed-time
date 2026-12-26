# Prasa pancerna (Kruszarka rogow): co kilka wlasnych uderzen zgniata stwora z najwiekszym zyciem na calej sali i peka
# mu pancerz (brittle) – przez chwile dostaje wiecej obrazen od wszystkich pulapek.
# Liczby: data/trap_abilities/horn_crusher.json.
extends "res://scripts/systems/trap_abilities/base.gd"


func aim() -> Dictionary:
	var hit := strongest(creatures())
	return {"victims": hit, "ring": Run.chute.ring_of(hit[0].id)} if not hit.is_empty() else {}


## Najpierw cios, potem pekniecie: sama prasa nie korzysta ze swojej premii.
func apply(target: Dictionary) -> void:
	for v: VictimSystem.VictimInst in target["victims"]:
		damage(v, num("damage"))
		status(v, &"brittle", num("brittle_s"), num("brittle"))
