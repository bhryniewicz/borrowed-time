# Maszyny na posadzce (M1–M5, M11, M12): budowa (koszt, Gniazda, miejsce), rozbiorka (zwrot Zlomu w dol), stany
# idle -> occupied -> active -> cooldown -> idle, cykl w tickach (Run.life_time_ticks – stoi w pauzie),
# bezczynnosc idle_pulse_after_s -> machine_idle_long. Wynik cyklu liczy ResolveSystem.
# Specyfikacja: docs/mechaniki/03_maszyny.md §2.3–2.8. Instancja: Run.machines.
class_name MachineSystem
extends RefCounted

const IDLE: StringName = &"idle"
const OCCUPIED: StringName = &"occupied"
const ACTIVE: StringName = &"active"
const COOLDOWN: StringName = &"cooldown"
const PLACED_BY_PLAYER: StringName = &"player"


## Maszyna postawiona w zyciu.
class MachineInst:
	extends RefCounted
	var id: int = 0
	var def_id: StringName = &""
	var family: StringName = &""
	var tier: int = 1
	var cells: Array[int] = []
	var state: StringName = &"idle"
	## VictimSystem.VictimInst w Maszynie (M2: najwyzej 1; Seria – M5).
	var victims: Array = []
	var work_total_ticks: int = 0
	var work_left_ticks: int = 0
	var cooldown_left_ticks: int = 0
	var idle_ticks: int = 0
	var idle_long: bool = false
	var crystal: StringName = &""
	var placed_by: StringName = &""
	var built_tick: int = 0
	var cycles: int = 0
	var last_loot: Dictionary = {}
	var is_free: bool = false

	func to_json() -> Dictionary:
		var vs: Array = []
		for v: VictimSystem.VictimInst in victims:
			vs.append(v.to_json())
		return {
			"id": id, "def": String(def_id), "family": String(family), "tier": tier, "cells": cells.duplicate(),
			"state": String(state), "victims": vs,
			"work_total_s": DB.balance.ticks_to_s(work_total_ticks),
			"work_left_s": DB.balance.ticks_to_s(work_left_ticks),
			"progress": 1.0 - float(work_left_ticks) / float(work_total_ticks) if work_total_ticks > 0 else 0.0,
			"cooldown_left_s": DB.balance.ticks_to_s(cooldown_left_ticks),
			"idle_s": DB.balance.ticks_to_s(idle_ticks), "idle_long": idle_long,
			"crystal": String(crystal), "cycles": cycles, "last_loot": last_loot.duplicate(true), "free": is_free,
		}


var instances: Array[MachineInst] = []
var next_id: int = 1
var floor_sys: FloorSystem
var effects: EffectSystem
var resolver: ResolveSystem
## Zbudowane w zyciu (bez darmowej startowej) – metryka machines_built.
var built_count: int = 0


func _init(floor_system: FloorSystem, effect_system: EffectSystem, resolve_system: ResolveSystem) -> void:
	floor_sys = floor_system
	effects = effect_system
	resolver = resolve_system


func runs_in_pause() -> bool:
	return false


func dispose() -> void:
	pass


func tick(_ticks: int = 1) -> void:
	for m in instances.duplicate():
		match m.state:
			ACTIVE:
				m.work_left_ticks -= 1
				if m.work_left_ticks <= 0:
					_finish_cycle(m)
			COOLDOWN:
				m.cooldown_left_ticks -= 1
				if m.cooldown_left_ticks <= 0:
					_to_idle(m)
			IDLE:
				m.idle_ticks += 1
				if not m.idle_long and m.idle_ticks >= _idle_long_ticks():
					m.idle_long = true
					EventBus.emit(&"machine_idle_long", {
						"machine": m.id, "def": String(m.def_id), "idle_s": DB.balance.ticks_to_s(m.idle_ticks),
					})


# --- budowa ----------------------------------------------------------------------------------------------------

## Koszt budowy sztuki (D15) po statach: piasek × build_sand_mult × build_cost_mult_<rodzina>; waluty × rodzina
## (zaokraglone do 5); Zlom bez zmian. {sand_s, blood, souls, scrap, crystal_any}.
func build_cost(def: MachineDef) -> Dictionary:
	var fam := effects.stat(StringName("build_cost_mult_%s" % def.family))
	var out := {"sand_s": def.cost_sand_s * effects.stat(&"build_sand_mult") * fam}
	if def.cost_blood > 0:
		out["blood"] = ResolveSystem.round_currency(def.cost_blood * fam)
	if def.cost_souls > 0:
		out["souls"] = ResolveSystem.round_currency(def.cost_souls * fam)
	if def.cost_scrap > 0:
		out["scrap"] = def.cost_scrap
	if def.cost_crystal_any > 0:
		out["crystal_any"] = def.cost_crystal_any
	return out


## {ok: bool, why: StringName} – kolejnosc powodow: locked, no_slots, no_place, no_scrap, no_blood, no_souls, no_sand.
func can_build(def_id: StringName) -> Dictionary:
	var def := DB.machine(def_id) as MachineDef
	if def == null or not is_unlocked(def):
		return {"ok": false, "why": &"locked"}
	if Run.slots_used + def.slot_size > Run.slots_total:
		return {"ok": false, "why": &"no_slots"}
	if floor_sys.find_place(def.slot_size).is_empty():
		return {"ok": false, "why": &"no_place"}
	var cost := build_cost(def)
	if Run.scrap < int(cost.get("scrap", 0)):
		return {"ok": false, "why": &"no_scrap"}
	if Run.blood < int(cost.get("blood", 0)):
		return {"ok": false, "why": &"no_blood"}
	if Run.souls < int(cost.get("souls", 0)):
		return {"ok": false, "why": &"no_souls"}
	if Run.sand_ticks < DB.balance.s_to_ticks(float(cost["sand_s"])):
		return {"ok": false, "why": &"no_sand"}
	return {"ok": true, "why": &""}


## M2: odblokowany jest tier I (schematy tier II+ – M5).
func is_unlocked(def: MachineDef) -> bool:
	return def.tier == 1


## Buduje Maszyne (pobiera koszt, chyba ze free_build – Maszyna startowa). null = brak miejsca/definicji
## (sprawdz can_build wczesniej).
func build(def_id: StringName, free_build: bool = false) -> MachineInst:
	var def := DB.machine(def_id) as MachineDef
	if def == null:
		push_error("MachineSystem.build: nieznana Maszyna '%s'" % def_id)
		return null
	var place := floor_sys.find_place(def.slot_size)
	if place.is_empty():
		return null
	var cost := {} if free_build else build_cost(def)
	if not free_build:
		Hourglass.remove_sand(DB.balance.s_to_ticks(float(cost["sand_s"])), &"build")
		Run.spend(&"scrap", int(cost.get("scrap", 0)), &"build")
		Run.spend(&"blood", int(cost.get("blood", 0)), &"build")
		Run.spend(&"souls", int(cost.get("souls", 0)), &"build")
		built_count += 1
	var m := MachineInst.new()
	m.id = next_id
	next_id += 1
	m.def_id = def.id
	m.family = def.family
	m.tier = def.tier
	m.cells = place
	m.is_free = free_build
	m.built_tick = Run.life_time_ticks
	floor_sys.occupy(place, m.id)
	instances.append(m)
	Run.slots_used += def.slot_size
	if not Meta.machines_known.has(def.id):
		Meta.machines_known.append(def.id)
	EventBus.emit(&"machine_built", {
		"machine": m.id, "def": String(def.id), "family": String(def.family), "tier": def.tier,
		"cells": place.duplicate(), "free": free_build, "cost": cost, "slots_used": Run.slots_used,
		"slots_total": Run.slots_total,
	})
	return m


## {ok, why}: istnieje i nie pracuje (ROBOCZE: bez rozbiorki w occupied/active – mechaniki/03 §2.8).
func can_dismantle(inst_id: int) -> Dictionary:
	var m := get_inst(inst_id)
	if m == null:
		return {"ok": false, "why": &"no_machine"}
	if m.state == ACTIVE or m.state == OCCUPIED:
		return {"ok": false, "why": &"busy"}
	return {"ok": true, "why": &""}


## Zwrot Zlomu = floor(cost_scrap × salvage_return_pct) (M5). Zwraca zwrot.
func dismantle_refund(def: MachineDef) -> int:
	return floori(def.cost_scrap * effects.stat(&"salvage_return_pct") + ResolveSystem.EPS)


func dismantle(inst_id: int) -> int:
	var m := get_inst(inst_id)
	if m == null:
		return 0
	var def := DB.machine(m.def_id) as MachineDef
	var refund := dismantle_refund(def) if def != null else 0
	var cells := floor_sys.release(m.id)
	instances.erase(m)
	Run.slots_used -= def.slot_size if def != null else 0
	if refund > 0:
		Run.earn(&"scrap", refund, &"dismantle")
	EventBus.emit(&"machine_dismantled", {
		"machine": m.id, "def": String(m.def_id), "refund_scrap": refund, "cells": cells,
		"crystal_lost": String(m.crystal), "slots_used": Run.slots_used, "slots_total": Run.slots_total,
	})
	return refund


# --- cykl ----------------------------------------------------------------------------------------------------

func get_inst(inst_id: int) -> MachineInst:
	for m in instances:
		if m.id == inst_id:
			return m
	return null


func idle_machines() -> Array[MachineInst]:
	var out: Array[MachineInst] = []
	for m in instances:
		if m.state == IDLE and m.victims.size() < _series_size(m):
			out.append(m)
	return out


## Czas pracy w tickach: work_time_s × ofiara.work_time_mult × machine_cycle_mult × machine_cycle_mult_<rodzina>.
func work_ticks(m: MachineInst, v: VictimSystem.VictimInst) -> int:
	var def := DB.machine(m.def_id) as MachineDef
	var s := def.work_time_s * v.work_time_mult * effects.stat(&"machine_cycle_mult") \
		* effects.stat(StringName("machine_cycle_mult_%s" % m.family))
	return maxi(1, DB.balance.s_to_ticks(s))


## Ofiara wchodzi: occupied -> od razu active (M2; Seria czeka na komplet – M5). Wycena przeliczana przy wejsciu.
func place_victim(m: MachineInst, v: VictimSystem.VictimInst, placed_by: StringName = PLACED_BY_PLAYER) -> void:
	m.victims.append(v)
	m.placed_by = placed_by
	_set_state(m, OCCUPIED)
	m.work_total_ticks = work_ticks(m, v)
	m.work_left_ticks = m.work_total_ticks
	m.idle_ticks = 0
	m.idle_long = false
	_set_state(m, ACTIVE)
	var ids: Array = []
	for x: VictimSystem.VictimInst in m.victims:
		ids.append(x.id)
	EventBus.emit(&"machine_cycle_started", {
		"machine": m.id, "def": String(m.def_id), "family": String(m.family), "victims": ids,
		"work_s": DB.balance.ticks_to_s(m.work_total_ticks), "placed_by": String(placed_by),
	})


func to_json() -> Array:
	var out: Array = []
	var waiting := not Run.chute.waiting().is_empty() if Run.chute != null else false
	for m in instances:
		var d := m.to_json()
		d["pull"] = m.state == IDLE and waiting
		var def := DB.machine(m.def_id) as MachineDef
		if def != null and def.family == &"trial":
			d["p_survive"] = resolver.trial_chance(m, null)
		out.append(d)
	return out


func _finish_cycle(m: MachineInst) -> void:
	var outcomes := resolver.resolve(m)
	m.cycles += 1
	m.victims.clear()
	EventBus.emit(&"machine_cycle_finished", {
		"machine": m.id, "def": String(m.def_id), "family": String(m.family), "outcomes": outcomes,
	})
	m.cooldown_left_ticks = _cooldown_ticks(m)
	_set_state(m, COOLDOWN)
	if m.cooldown_left_ticks <= 0:
		_to_idle(m)


func _to_idle(m: MachineInst) -> void:
	m.idle_ticks = 0
	m.idle_long = false
	_set_state(m, IDLE)


func _set_state(m: MachineInst, s: StringName) -> void:
	if m.state == s:
		return
	var prev := m.state
	m.state = s
	EventBus.emit(&"machine_state_changed", {
		"machine": m.id, "def": String(m.def_id), "state": String(s), "prev": String(prev),
	})


func _cooldown_ticks(m: MachineInst) -> int:
	var def := DB.machine(m.def_id) as MachineDef
	var s := def.cooldown_s if def != null and def.cooldown_s >= 0.0 else effects.stat(&"machine_cooldown_s")
	return DB.balance.s_to_ticks(s)


func _idle_long_ticks() -> int:
	return maxi(1, DB.balance.s_to_ticks(float(DB.balance.get_value("machines.idle_pulse_after_s", 0.0))))


func _series_size(m: MachineInst) -> int:
	var def := DB.machine(m.def_id) as MachineDef
	return def.series_size if def != null else 1
