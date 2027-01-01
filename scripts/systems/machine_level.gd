# Poziom pojedynczej Maszyny w biegu (MachineInst.level, start 1; 01.01.2027, event Przegrupowanie). Kazdy poziom ponad
# pierwszy dodaje na stale power_pct do sily (TrapSystem.crystal_power, sumuje sie z krysztalami) i hp_pct pelnego
# zycia Maszyny. Jedyne wejscie: up() -> machine_leveled. Poziom ginie razem z Maszyna (rozbiorka).
# Liczby: balance.json phase.machine_level.
extends RefCounted

const PATH := "phase.machine_level."


static func _num(key: String) -> float:
	return float(DB.balance.get_value(PATH + key, 0.0))


static func max_level() -> int:
	return int(_num("max"))


static func power_add(m: MachineSystem.MachineInst) -> float:
	return (m.level - 1) * _num("power_pct")


## Maszyny ponizej najwyzszego poziomu; dzialajace, a gdy takich nie ma – zepsute.
static func upgradable() -> Array[MachineSystem.MachineInst]:
	var all := Run.machines.instances.filter(func(m: MachineSystem.MachineInst) -> bool:
		return m.level < max_level())
	var fit := all.filter(func(m: MachineSystem.MachineInst) -> bool: return not MachineHealth.is_broken(m))
	return fit if not fit.is_empty() else all


static func hp_at(m: MachineSystem.MachineInst, level: int) -> int:
	return roundi(MachineHealth.max_hp(DB.machine(m.def_id) as MachineDef) * (1.0 + (level - 1) * _num("hp_pct")))


## Poziom wyzej. Przybywa tyle zycia, o ile uroslo pelne; zepsuta zostaje zepsuta.
static func up(m: MachineSystem.MachineInst, source: StringName) -> void:
	if m.level >= max_level():
		return
	var gain := hp_at(m, m.level + 1) - m.hp_max
	m.level += 1
	m.hp_max += gain
	if not MachineHealth.is_broken(m):
		m.hp += gain
	EventBus.emit(&"machine_leveled", {"machine": m.id, "def": String(m.def_id), "level_from": m.level - 1,
		"level_to": m.level, "hp": MachineHealth.points(m), "hp_max": m.hp_max, "source": String(source)})


## Bledy phase.machine_level (DB.validate).
static func validate() -> Array[String]:
	var out: Array[String] = []
	if max_level() < 1 or _num("power_pct") <= 0.0 or _num("hp_pct") <= 0.0:
		out.append("balance.json phase.machine_level: max >= 1, power_pct i hp_pct > 0")
	return out
