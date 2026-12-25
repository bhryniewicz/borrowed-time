# Zycie Maszyn w petli pietra (25.12.2026, wersja probna; pole PhaseSystem.health). Liczby: phase.machine_hp,
# phase.repair; atak stworow: data/floors.json (attack, boss_attack – punkty zycia na sekunde).
# Kto bije kogo (attacks): stwor w Maszynie bije te Maszyne; stwor na pierscieniu k bije k-ta dzialajaca Maszyne
# (modulo ich liczba). Kolejka bez pierscienia nie bije.
# hp 0 = stan MachineSystem.BROKEN: Maszyna nie pracuje i nie przyjmuje, jej stwory wracaja na pierscienie.
# Naprawa do pelna: akcja repair_machine (Zlom, tylko fazy phase.repair.phases) albo zaklecie repair (wszystkie).
# Wszystkie zepsute w fali lub hordzie = koniec zycia machines_destroyed (LifeSystem).
class_name MachineHealth
extends RefCounted

const KIND: StringName = &"repair"
const ACTION_REPAIR: StringName = &"repair_machine"
const WHY_FULL_HP: StringName = &"full_hp"
const REASON_DESTROYED: StringName = &"machines_destroyed"
const BY_PLAYER: StringName = &"player"
const BY_SPELL: StringName = &"spell"


## Nowa Maszyna: pelne zycie wg tieru (poza petla pietra hp_max 0 = bez zycia).
static func setup(m: MachineSystem.MachineInst) -> void:
	if PhaseSystem.on():
		m.hp_max = maxi(1, roundi(_num("machine_hp.base") + _num("machine_hp.per_tier") * (m.tier - 1)))
		m.hp = m.hp_max


## Punkty zycia do pokazania (0 tylko przy zepsutej).
static func points(m: MachineSystem.MachineInst) -> int:
	return maxi(0, ceili(m.hp - ResolveSystem.EPS))


static func is_broken(m: MachineSystem.MachineInst) -> bool:
	return m.state == MachineSystem.BROKEN


static func working() -> Array[MachineSystem.MachineInst]:
	return Run.machines.instances.filter(func(m: MachineSystem.MachineInst) -> bool: return not is_broken(m))


## Ataki w tej chwili: [{victim, machine, attack}].
static func attacks() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var alive := working()
	if alive.is_empty() or not Run.phase.is_fighting():
		return out
	for m in alive:
		for v: VictimSystem.VictimInst in m.victims:
			if v.attack > 0.0:
				out.append({"victim": v.id, "machine": m.id, "attack": v.attack})
	for k in Run.chute.rings.size():
		var w: VictimSystem.VictimInst = Run.chute.rings[k]
		if w != null and w.attack > 0.0:
			out.append({"victim": w.id, "machine": alive[k % alive.size()].id, "attack": w.attack})
	return out


## Pola Maszyny w snapshot.
static func json(m: MachineSystem.MachineInst) -> Dictionary:
	if m.hp_max <= 0:
		return {}
	return {"hp": points(m), "hp_max": m.hp_max, "broken": is_broken(m)}


## Jeden tick walki (PhaseSystem.tick w fali i hordzie).
func tick() -> void:
	var harm := {}
	for a in attacks():
		harm[a["machine"]] = float(harm.get(a["machine"], 0.0)) + float(a["attack"])
	for id: int in harm:
		_hurt(Run.machines.get_inst(id), float(harm[id]) * DB.balance.tick_seconds)


## Przegrana: trwa fala albo horda, a zadna Maszyna nie dziala.
func all_destroyed() -> bool:
	return Run.phase.is_fighting() and working().is_empty()


## Zlom za naprawe do pelna (0 = nic do naprawy).
func repair_cost(m: MachineSystem.MachineInst) -> int:
	return ceili((m.hp_max - points(m)) * _num("repair.scrap_per_hp") - ResolveSystem.EPS)


## repair_machine {slot} na kazda Maszyne; slot = pierwsze miejsce Maszyny na posadzce (run.machines[i].cells[0]).
func actions() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for m in Run.machines.instances:
		var why := _repair_block(m)
		out.append({"id": ACTION_REPAIR, "kind": KIND, "params": {"slot": m.cells[0]},
			"cost": {"scrap": repair_cost(m)}, "enabled": why == &"", "why_disabled": why,
			"label_key": "ACTION_REPAIR_MACHINE", "preview": json(m).merged({"machine": m.id})})
	return out


## Akcja repair_machine (GameAPI.decide sprawdzil enabled).
func repair_slot(slot: int) -> Dictionary:
	for m in Run.machines.instances:
		if m.cells[0] == slot:
			var price := repair_cost(m)
			Run.spend(&"scrap", price, KIND)
			_repair(m, BY_PLAYER, price)
			return {"machine": m.id, "scrap": price}
	return {}


## Zaklecie repair: wszystkie Maszyny do pelna, zepsute wracaja do pracy. false = nie bylo czego naprawic.
func repair_all() -> bool:
	var any := false
	for m in Run.machines.instances:
		if points(m) < m.hp_max:
			_repair(m, BY_SPELL, 0)
			any = true
	return any


func _repair_block(m: MachineSystem.MachineInst) -> StringName:
	if not (DB.balance.get_value("phase.repair.phases", []) as Array).has(String(Run.phase.phase)):
		return PhaseSystem.WHY_WRONG_PHASE
	if points(m) >= m.hp_max:
		return WHY_FULL_HP
	return &"no_scrap" if Run.scrap < repair_cost(m) else &""


func _repair(m: MachineSystem.MachineInst, by: StringName, price: int) -> void:
	var before := points(m)
	var was_broken := is_broken(m)
	m.hp = m.hp_max
	if was_broken:
		Run.machines.restore(m)
	EventBus.emit(&"machine_repaired", {"machine": m.id, "def": String(m.def_id), "by": String(by),
		"restored": m.hp_max - before, "hp_max": m.hp_max, "was_broken": was_broken, "scrap": price})


## machine_hit leci dopiero, gdy ubedzie pelny punkt.
func _hurt(m: MachineSystem.MachineInst, harm: float) -> void:
	var before := points(m)
	m.hp = maxf(0.0, m.hp - harm)
	var now := points(m)
	if now < before:
		EventBus.emit(&"machine_hit", {"machine": m.id, "def": String(m.def_id), "damage": before - now, "hp": now,
			"hp_max": m.hp_max})
	if now > 0:
		return
	m.hp = 0.0
	for v: VictimSystem.VictimInst in Run.machines.break_down(m):
		Run.phase.send_back(v)
	EventBus.emit(&"machine_broken", {"machine": m.id, "def": String(m.def_id), "family": String(m.family),
		"working": working().size(), "depth": Run.phase.depth, "wave": Run.phase.wave_idx + 1})


static func _num(key: String) -> float:
	return float(DB.balance.get_value("phase.%s" % key, 0.0))


## Bledy phase.machine_hp i phase.repair (DB.validate).
static func validate() -> Array[String]:
	var out: Array[String] = []
	if _num("machine_hp.base") < 1.0 or _num("machine_hp.per_tier") < 0.0:
		out.append("balance.json phase.machine_hp: base >= 1, per_tier >= 0")
	if _num("repair.scrap_per_hp") < 0.0:
		out.append("balance.json phase.repair.scrap_per_hp musi byc >= 0")
	return out
