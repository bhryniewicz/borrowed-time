# Zimna mgla (Kompresor mgly): gdy zbierze sie przy nim tlum, strefa mgly nad nim i sasiadami. Stwory przy objetych
# pulapkach bija slabiej (blind) i wolniej ida oraz bija (slow); mgla dziala tez na te, ktore przyjda w trakcie.
# Bez obrazen. Oba dzialania sie mnoza. Liczby: data/trap_abilities/mist_compressor.json.
extends "res://scripts/systems/trap_abilities/base.gd"


func aim() -> Dictionary:
	var covered := near()
	var inside := creatures_near(covered)
	return {"victims": inside, "machines": covered} if not inside.is_empty() else {}


func apply(target: Dictionary) -> void:
	spawn_zone(&"mist", {"machines": target["machines"],
		"props": {"blind": num("blind"), "slow": num("slow")}})
