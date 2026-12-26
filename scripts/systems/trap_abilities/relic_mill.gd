# Pancerz z opilkow (Mlyn relikwii): po zabojstwach na sali mlyn i sasiedzi dostaja pancerz (mniej obrazen) i kolce
# (czesc ciosu wraca do bijacego). Jednorazowa: trwaja same wzmocnienia (buff_s), kolejne odpalenie liczy ich czas
# od nowa. Liczby: data/trap_abilities/relic_mill.json.
extends "res://scripts/systems/trap_abilities/base.gd"


## Na pustej sali czeka naladowana, zeby pancerz nie przepadl miedzy stworami.
func aim() -> Dictionary:
	return {"victims": [], "machines": near()} if not creatures().is_empty() else {}


func apply(target: Dictionary) -> void:
	for m: MachineSystem.MachineInst in target["machines"]:
		buff(m, &"armor", num("buff_s"), num("armor"))
		buff(m, &"thorns", num("buff_s"), num("thorns"))
