# Zycie Maszyn w petli pietra (25.12.2026, wersja probna; pole PhaseSystem.health). Liczby: phase.machine_hp,
# phase.repair; atak stworow: data/floors.json (attack, boss_attack – punkty zycia na sekunde).
# Kto przy kim stoi (assignments): stwor na drodze przy najblizszej dzialajacej Maszynie do phase.paths.near_px (dalej
# od wszystkich = przy zadnej); bez drog stwor na pierscieniu k przy k-tej (modulo ich liczba). Wyjatek: gdy
# sciaga go Kompresor Mgly (efekt taunt) w jej sasiedztwie. Bije (attacks) po dojsciu, nietrzymany, a spowolniony
# slabiej. Kolejka bez pierscienia nie bije. Ciosy po drodze: podzial Rozdzielacza (share_damage) -> niewrazliwosc
# (immune_until) -> bariera (trap_abilities) -> oslona Projektora i pancerz -> krysztaly Kompresora
# i Rozdzielacza (dostaja tyle razy mniej).
# Zycie zabieraja tylko stwory z dzialaniem break; reszta wylacza, spowalnia albo kradnie czas (reach_effects.gd).
# hp 0 = stan MachineSystem.BROKEN: Maszyna nie dziala, a stwory ida do nastepnej.
# Naprawa do pelna, takze zepsutej: akcja repair_machine (Zawory = scrap, slownik kosztow phase.repair.cost, tylko
# fazy phase.repair.phases) albo zaklecie repair (wszystkie, za darmo, w walce).
# Wszystkie zepsute w fali lub hordzie = koniec zycia machines_destroyed (LifeSystem).
class_name MachineHealth
extends RefCounted

const RoomLayout := preload("res://scripts/systems/room_layout.gd")
const Reach := preload("res://scripts/systems/reach_effects.gd")
const KIND: StringName = &"repair"
const ACTION_REPAIR: StringName = &"repair_machine"
const WHY_FULL_HP: StringName = &"full_hp"
const REASON_DESTROYED: StringName = &"machines_destroyed"
const BY_PLAYER: StringName = &"player"
const BY_SPELL: StringName = &"spell"
## Stopnie uszkodzenia (pole damage_stage w snapshot; damage to obrazenia pulapki z TrapSystem.json).
const DAMAGE_NONE: StringName = &"none"
const DAMAGE_LIGHT: StringName = &"light"
const DAMAGE_HEAVY: StringName = &"heavy"
const DAMAGE_BROKEN: StringName = &"broken"
const CURRENCIES: Array[String] = ["scrap", "blood", "souls"]  # dozwolone skladniki ceny naprawy


## Nowa Maszyna: pelne zycie wg tieru.
static func setup(m: MachineSystem.MachineInst) -> void:
	m.hp_max = max_hp(DB.machine(m.def_id) as MachineDef)
	m.hp = m.hp_max


static func max_hp(def: MachineDef) -> int:
	return maxi(1, roundi((_num("machine_hp.base") + _num("machine_hp.per_tier") * (def.tier - 1)) * def.hp_mult))


## Punkty zycia do pokazania (0 tylko przy zepsutej).
static func points(m: MachineSystem.MachineInst) -> int:
	return maxi(0, ceili(m.hp - ResolveSystem.EPS))


static func is_broken(m: MachineSystem.MachineInst) -> bool:
	return m.state == MachineSystem.BROKEN


static func working() -> Array[MachineSystem.MachineInst]:
	return Run.machines.instances.filter(func(m: MachineSystem.MachineInst) -> bool: return not is_broken(m))


## Stwory na sali i Maszyny, przy ktorych sa: [{victim: VictimInst, machine: MachineInst}].
static func assignments() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var alive := working()
	if alive.is_empty():
		return out
	var lures := TrapSystem.active_with(&"taunt")
	for k in Run.chute.rings.size():
		var v: VictimSystem.VictimInst = Run.chute.rings[k]
		if v == null:
			continue
		var m := alive[k % alive.size()] if v.path_id == &"" else _nearest(v, alive)
		if m == null:
			continue
		for t in lures:
			if t == m or TrapSystem.neighbors(t).has(m):
				m = t
				break
		out.append({"victim": v, "machine": m})
	return out


## Najblizsza z Maszyn w zasiegu near_px od stwora (remis: nizsze id); null = zadna albo stwor jeszcze nie wszedl.
static func _nearest(v: VictimSystem.VictimInst, alive: Array[MachineSystem.MachineInst]) -> MachineSystem.MachineInst:
	if v.dist < 0.0:
		return null
	var at := RoomLayout.pos(v)
	var best: MachineSystem.MachineInst = null
	var best_px := _num("paths.near_px")
	for m in alive:
		var px := at.distance_to(RoomLayout.nest_pos(m.cells[0]))
		if px < best_px or (px == best_px and (best == null or m.id < best.id)):
			best = m
			best_px = px
	return best


## Kto teraz dziala na ktora Maszyne: [{victim, machine, attack (zycie na sekunde, liczy sie tylko przy break), effect
## (reach_effects.gd)}].
static func attacks() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not Run.phase.is_fighting():
		return out
	var pace := 1.0 - TrapSystem.slow()
	for a in assignments():
		var v: VictimSystem.VictimInst = a["victim"]
		if v.walk_left <= 0.0 and not v.is_held() and Reach.is_hostile(v) and pace_of(v, pace) > 0.0:
			out.append({"victim": v.id, "machine": a["machine"].id, "attack": v.attack * pace_of(v, pace),
				"effect": String(Reach.effect_of(v))})
	return out


## Tempo ciosow stwora 0–1 (base = tempo z aur sali).
static func pace_of(v: VictimSystem.VictimInst, base: float) -> float:
	return Run.traps.field.pace(v, base) * Run.traps.field.attack_mult(v)


## Czesc ciosu, ktora przechodzi przez oslone, pancerz i krysztaly Maszyny.
static func exposure(m: MachineSystem.MachineInst) -> float:
	return (1.0 - TrapSystem.shield(m)) * (1.0 - Run.traps.field.armor(m)) / _toughness(m)


## Stopien uszkodzenia: none | light | heavy (zycie <= phase.machine_hp.heavy_at) | broken.
static func damage_level(m: MachineSystem.MachineInst) -> StringName:
	if is_broken(m):
		return DAMAGE_BROKEN
	if points(m) >= m.hp_max:
		return DAMAGE_NONE
	return DAMAGE_HEAVY if points(m) <= m.hp_max * _num("machine_hp.heavy_at") else DAMAGE_LIGHT


## Zycie Maszyny (podglad akcji i snapshot).
static func json(m: MachineSystem.MachineInst) -> Dictionary:
	if m.hp_max <= 0:
		return {}
	return {"hp": points(m), "hp_max": m.hp_max, "broken": is_broken(m), "damaged": points(m) < m.hp_max,
		"damage_stage": String(damage_level(m))}


## Pola Maszyny w snapshot: zycie + naprawa {cost, enabled, why, slot (parametr akcji repair_machine)}.
static func snapshot(m: MachineSystem.MachineInst) -> Dictionary:
	var d := json(m)
	if not d.is_empty():
		var why := _repair_block(m)
		d["repair"] = {"cost": repair_cost(m), "enabled": why == &"", "why": String(why), "slot": m.cells[0]}
	return d


## Jeden tick walki (PhaseSystem.tick w fali i hordzie).
func tick() -> void:
	var harm := {}
	var field := Run.traps.field
	var pace := 1.0 - TrapSystem.slow()
	Reach.tick()
	for a in attacks():
		if a["effect"] != String(Reach.BREAK):
			var v := Run.chute.victim_at_ring(int(a["victim"]))
			Reach.strike(v, Run.machines.get_inst(a["machine"]), pace_of(v, pace))
			continue
		harm[a["machine"]] = float(harm.get(a["machine"], 0.0)) + float(a["attack"])
		field.reflect(Run.machines.get_inst(a["machine"]), int(a["victim"]),
			float(a["attack"]) * DB.balance.tick_seconds)
	_share(harm)
	for id: int in harm:
		var m := Run.machines.get_inst(id)
		if m.immune_until <= Run.life_time_ticks:
			var left := field.absorb(m, float(harm[id]) * DB.balance.tick_seconds)
			_hurt(m, left * exposure(m))


## Rozdzielacz Klatw: ciosy w jego sasiadow dziela sie po rowno miedzy nich i niego; ciosy w niego zostaja jego.
static func _share(harm: Dictionary) -> void:
	for t in TrapSystem.active_with(&"share_damage"):
		var near := TrapSystem.neighbors(t)
		var pool := 0.0
		for o in near:
			pool += float(harm.get(o.id, 0.0))
		if pool <= 0.0:
			continue
		var part := pool / (near.size() + 1)
		for o in near:
			harm[o.id] = part
		harm[t.id] = float(harm.get(t.id, 0.0)) + part


## Ile razy mniej obrazen dostaje pulapka, ktora sama bierze ciosy na siebie (sila z krysztalow).
static func _toughness(m: MachineSystem.MachineInst) -> float:
	var def := DB.machine(m.def_id) as MachineDef
	return TrapSystem.crystal_power(m) if def.effect == &"taunt" or def.effect == &"share_damage" else 1.0


## Koniec fali (PhaseSystem): wylaczone i spowolnione Maszyny wracaja do pracy.
static func leave_battle() -> void:
	for m in Run.machines.instances:
		Reach.clear(m)


## Przegrana: trwa fala albo horda, a zadna Maszyna nie dziala.
func all_destroyed() -> bool:
	return Run.phase.is_fighting() and working().is_empty()


## Cena naprawy do pelna {waluta: ile} wg phase.repair.cost; {} = nic do naprawy.
static func repair_cost(m: MachineSystem.MachineInst) -> Dictionary:
	var out := {}
	var missing := m.hp_max - points(m)
	if missing <= 0:
		return out
	var parts: Dictionary = DB.balance.get_value("phase.repair.cost", {})
	for currency: String in parts:
		var units := ceili(missing / float(parts[currency]["hp_per_unit"]) - ResolveSystem.EPS)
		out[currency] = maxi(int(parts[currency]["min"]), units)
	return out


## repair_machine {slot} na kazda Maszyne; slot = pierwsze miejsce Maszyny na posadzce (run.machines[i].cells[0]).
func actions() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for m in Run.machines.instances:
		var why := _repair_block(m)
		out.append({"id": ACTION_REPAIR, "kind": KIND, "params": {"slot": m.cells[0]},
			"cost": repair_cost(m), "enabled": why == &"", "why_disabled": why,
			"label_key": "ACTION_REPAIR_MACHINE", "preview": json(m).merged({"machine": m.id})})
	return out


## Akcja repair_machine (GameAPI.decide sprawdzil enabled).
func repair_slot(slot: int) -> Dictionary:
	for m in Run.machines.instances:
		if m.cells[0] == slot:
			var price := repair_cost(m)
			for currency: String in price:
				Run.spend(StringName(currency), int(price[currency]), KIND)
			_repair(m, BY_PLAYER, price)
			return {"machine": m.id, "cost": price, "scrap": int(price.get("scrap", 0))}
	return {}


## Zaklecie repair: wszystkie Maszyny do pelna, zepsute wracaja do pracy. false = nie bylo czego naprawic.
func repair_all() -> bool:
	var any := false
	for m in Run.machines.instances:
		if points(m) < m.hp_max:
			_repair(m, BY_SPELL, {})
			any = true
	return any


## Fazy, w ktorych wolno naprawiac i przenosic Maszyny.
static func in_repair_phase() -> bool:
	return (DB.balance.get_value("phase.repair.phases", []) as Array).has(String(Run.phase.phase))


## wrong_phase, full_hp, no_scrap | no_blood | no_souls (pierwszy brakujacy skladnik); pusty = wolno.
static func _repair_block(m: MachineSystem.MachineInst) -> StringName:
	if not in_repair_phase():
		return PhaseSystem.WHY_WRONG_PHASE
	if points(m) >= m.hp_max:
		return WHY_FULL_HP
	var price := repair_cost(m)
	for currency: String in price:
		if Run.currency_value(StringName(currency)) < int(price[currency]):
			return StringName("no_%s" % currency)
	return &""


func _repair(m: MachineSystem.MachineInst, by: StringName, price: Dictionary) -> void:
	var before := points(m)
	var was_broken := is_broken(m)
	m.hp = m.hp_max
	if was_broken:
		Run.machines.restore(m)
	EventBus.emit(&"machine_repaired", {"machine": m.id, "def": String(m.def_id), "by": String(by),
		"restored": m.hp_max - before, "hp_max": m.hp_max, "was_broken": was_broken, "cost": price,
		"scrap": int(price.get("scrap", 0))})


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
	Run.machines.break_down(m)
	EventBus.emit(&"machine_broken", {"machine": m.id, "def": String(m.def_id), "family": String(m.family),
		"working": working().size(), "depth": Run.phase.depth, "wave": Run.phase.wave_idx + 1})


static func _num(key: String) -> float:
	return float(DB.balance.get_value("phase.%s" % key, 0.0))


## Bledy phase.machine_hp i phase.repair (DB.validate).
static func validate() -> Array[String]:
	var out: Array[String] = []
	if _num("machine_hp.base") < 1.0 or _num("machine_hp.per_tier") < 0.0:
		out.append("balance.json phase.machine_hp: base >= 1, per_tier >= 0")
	if _num("machine_hp.heavy_at") <= 0.0 or _num("machine_hp.heavy_at") >= 1.0:
		out.append("balance.json phase.machine_hp.heavy_at musi byc miedzy 0 a 1")
	var parts: Dictionary = DB.balance.get_value("phase.repair.cost", {})
	if parts.is_empty():
		out.append("balance.json phase.repair.cost: brak skladnikow ceny")
	for currency: String in parts:
		var part: Dictionary = parts[currency]
		if not CURRENCIES.has(currency) or float(part.get("hp_per_unit", 0.0)) <= 0.0 or int(part.get("min", -1)) < 0:
			out.append("balance.json phase.repair.cost.%s: waluta %s, hp_per_unit > 0, min >= 0" % [currency, CURRENCIES])
	out.append_array(Reach.validate())
	return out
