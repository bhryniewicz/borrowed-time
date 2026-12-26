# Zatrzymana godzina (Zegar Pokuty): na kilka sekund strefa czasu na cala sale. Stwory ledwo ida i bija, a wszystkie
# pulapki laduja sie szybciej (takze ich umiejetnosci na czas). Bez obrazen. Piasek klepsydry plynie normalnie –
# to nie pauza. Obejmuje tez stwory, ktore spadna w trakcie. Liczby: data/trap_abilities/penance_clock.json.
extends "res://scripts/systems/trap_abilities/base.gd"


## Czeka naladowana, az na sali bedzie ktokolwiek.
func aim() -> Dictionary:
	var here := creatures()
	return {"victims": here, "machines": MachineHealth.working()} if not here.is_empty() else {}


func apply(_target: Dictionary) -> void:
	spawn_zone(&"time", {"everywhere": true, "props": {"slow": num("slow"), "haste": num("haste")}})
