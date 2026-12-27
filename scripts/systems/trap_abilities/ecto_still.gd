# Destylat (Destylator ektoplazmy): po zabojstwach na sali robi pierwsze, co pasuje: stawia na nogi jedna zepsuta
# pulapke w zasiegu, inaczej naprawia uszkodzone w zasiegu, a gdy wszystkie sa cale – przyspiesza im ladowanie.
# Jednorazowa: przyspieszenie samo wygasa po buff_s. Tryb dla grafiki: extra.mode w trap_ability_cast.
# Liczby: data/trap_abilities/ecto_still.json.
extends "res://scripts/systems/trap_abilities/base.gd"

const MODE_REVIVE := "revive"
const MODE_HEAL := "heal"
const MODE_HASTE := "haste"


## Uszkodzona = brakuje pelnego punktu zycia, tak jak widzi to gracz. Bez sasiadow czeka naladowana.
func aim() -> Dictionary:
	var broken := neighbors(true)
	if not broken.is_empty():
		return _target(MODE_REVIVE, broken.slice(0, 1))
	var whole := neighbors()
	if whole.is_empty():
		return {}
	var hurt := whole.filter(
		func(m: MachineSystem.MachineInst) -> bool: return MachineHealth.points(m) < m.hp_max)
	return _target(MODE_HASTE, whole) if hurt.is_empty() else _target(MODE_HEAL, hurt)


func apply(target: Dictionary) -> void:
	for m: MachineSystem.MachineInst in target["machines"]:
		match str(target["extra"]["mode"]):
			MODE_REVIVE:
				revive(m, num("revive"))
			MODE_HEAL:
				heal(m, num("heal"))
			MODE_HASTE:
				buff(m, &"haste", num("buff_s"), num("haste"))


static func _target(mode: String, machines: Array) -> Dictionary:
	return {"victims": [], "machines": machines, "extra": {"mode": mode}}
