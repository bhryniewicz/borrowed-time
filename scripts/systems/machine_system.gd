# Maszyny na posadzce = pulapki (MachineDef.effect): budowa (koszt, Gniazda, miejsce), rozbiorka (zwrot Zlomu w dol),
# krysztaly i postoj. Prace w walce prowadzi TrapSystem, zycie i naprawe MachineHealth. Stany: idle (poza walka),
# active (walka), broken.
# Krysztaly (M4, autor 23.12.2026): kazda Maszyna ma >= 1 gniazdo (MachineDef.crystal_slots + stat
# crystal_slots_add), insert_crystal na stale – bez wyjecia i zamiany; rozbiorka niszczy (crystal_destroyed).
# Budowa tylko z kupionym schematem (SchematicSystem; Maszyna bez definicji schematu – tier I wolny, fixture testow).
# M8: stall(target, ticks) – losowa Maszyna active (strumien stall), rodzina albo wszystkie (machine_stalled);
# Kruchy Krysztal (stat crystal_brittle > 0 – wlozony krysztal peka, ladunek on crystal_insert); dismantle_weakest
# (D8e – bez zwrotu; w walce doomed, rozbiera TrapSystem); price_mult_all na Krwi/Duszach budowy.
# Instancja: Run.machines.
class_name MachineSystem
extends RefCounted

const Reach := preload("res://scripts/systems/reach_effects.gd")
const IDLE: StringName = &"idle"
const ACTIVE: StringName = &"active"
## Petla pietra: zycie 0 – nie pracuje i nie przyjmuje do naprawy (MachineHealth).
const BROKEN: StringName = &"broken"
const WHY_NO_MACHINE: StringName = &"no_machine"
const WHY_NO_SLOT: StringName = &"no_slot"
const WHY_OCCUPIED: StringName = &"occupied"
const WHY_NO_CRYSTAL: StringName = &"no_crystal"
const WHY_LAST_MACHINE: StringName = &"last_machine"
const WHY_FAMILY_LOCKED: StringName = &"family_locked"
## Wskazane miejsce (slot = indeks w floor.cells): nie ma takiego gniazda, zajete.
const WHY_NO_NEST: StringName = &"no_nest"
const WHY_NEST_TAKEN: StringName = &"nest_taken"
const WHY_NEST_BLOCKED: StringName = &"nest_blocked"
const WHY_NO_PLACE: StringName = &"no_place"
const NO_SLOT := -1


## Maszyna postawiona w zyciu.
class MachineInst:
	extends RefCounted
	var id: int = 0
	var def_id: StringName = &""
	var family: StringName = &""
	var tier: int = 1
	var cells: Array[int] = []
	var state: StringName = &"idle"
	## Ladowanie pulapki (TrapSystem).
	var work_total_ticks: int = 0
	var work_left_ticks: int = 0
	## Krysztal w pierwszym gniezdzie; kolejne gniazda (gdy > 1) – crystals_extra. Osobne pole = stare zapisy bez zmian.
	var crystal: StringName = &""
	var crystals_extra: Array[StringName] = []
	var built_tick: int = 0
	var cycles: int = 0
	var is_free: bool = false
	## M4: ulamek ticku pracy z boostu (Szal ×1.5 – co drugi tick 2 ticki pracy).
	var work_acc: float = 0.0
	## M8: Zaciecie – Maszyna stoi do tego ticku czasu zycia (0 = nie stoi); doomed –
	## rozbiorka przy najblizszym ticku pulapek.
	var stall_until_tick: int = 0
	var doomed: bool = false
	## Z13: waluty zaplacone przy budowie {blood, souls} (zwrot salvage_currency_pct przy rozbiorce).
	var paid: Dictionary = {}
	## Zycie (MachineHealth).
	var hp: float = 0.0
	var hp_max: int = 0
	## Poziom ulepszenia (machine_level.gd).
	var level: int = 1
	## Pulapka (TrapSystem): niewrazliwosc do ticku czasu zycia; id stworow ostatniego celu (promien, przytrzymanie).
	var immune_until: int = 0
	var fx_victims: Array[int] = []
	## Skutki dojscia stworow (reach_effects.gd): do ktorego ticku czasu zycia stoi albo pracuje wolniej o slow_pct.
	var disabled_until: int = 0
	var slowed_until: int = 0
	var slow_pct: float = 0.0
	## Boss trzyma Maszyne bez terminu (Reach.hold): wylaczona albo wolniejsza o held_slow.
	var held_off: bool = false
	var held_slow: float = 0.0
	## Wzmocnienia od umiejetnosci (trap_abilities/field.gd BUFFS): id -> {until, power, source, charges}.
	var buffs: Dictionary = {}

	## Wszystkie wlozone krysztaly w kolejnosci gniazd.
	func crystals() -> Array[StringName]:
		var out: Array[StringName] = []
		if crystal != &"":
			out.append(crystal)
		out.append_array(crystals_extra)
		return out

	## Wartosc efektu wlozonych krysztalow w rodzinie Maszyny (CrystalDef.stack) albo default (zaden go nie ma).
	func crystal_value(effect: StringName, default: float = 0.0) -> float:
		var out := default
		var found := false
		for cid in crystals():
			var c := DB.crystal(cid) as CrystalDef
			if c == null or not c.has_effect(family, effect):
				continue
			var v := c.value(family, effect, default)
			out = CrystalDef.stack(effect, out, v) if found else v
			found = true
		return out

	## Zrodlo w dzienniku "crystal:<id>": pierwszy wlozony krysztal z ktoryms z efektow.
	func crystal_source(for_effects: Array[StringName]) -> StringName:
		for cid in crystals():
			var c := DB.crystal(cid) as CrystalDef
			for e in for_effects:
				if c != null and c.has_effect(family, e):
					return StringName("crystal:%s" % cid)
		return StringName("crystal:%s" % crystal)

	func to_json() -> Dictionary:
		return {
			"id": id, "def": String(def_id), "family": String(family), "tier": tier,
			"level": level, "cells": cells.duplicate(),
			"state": String(state),
			"work_total_s": DB.balance.ticks_to_s(work_total_ticks),
			"work_left_s": DB.balance.ticks_to_s(work_left_ticks),
			"progress": 1.0 - float(work_left_ticks) / float(work_total_ticks) if work_total_ticks > 0 else 0.0,
			"crystal": String(crystal), "crystals": crystals().map(func(c: StringName) -> String: return String(c)),
			"cycles": cycles, "free": is_free, "doomed": doomed,
		}


var instances: Array[MachineInst] = []
var next_id: int = 1
var floor_sys: FloorSystem
var effects: EffectSystem
## Zbudowane w zyciu (bez darmowej startowej) – metryka machines_built.
var built_count: int = 0
## M8: Krwawy Weksel – rodzina -> tick czasu zycia, do ktorego cala rodzina stoi.
var family_stall_until: Dictionary = {}
## Z7: budowy bez piasku zuzyte w zyciu (stat free_build_first).
var free_builds_used: int = 0
## M8: domyslny strumien losowania celu Zaciecia (stall).
const STALL_STREAM: StringName = &"stall"
const STALL_RANDOM_ACTIVE: StringName = &"random_active"
const STALL_ALL: StringName = &"all"


func _init(floor_system: FloorSystem, effect_system: EffectSystem) -> void:
	floor_sys = floor_system
	effects = effect_system


func runs_in_pause() -> bool:
	return false


func dispose() -> void:
	pass


## Nie tickuje – pulapki prowadzi TrapSystem.
func tick(_ticks: int = 1) -> void:
	pass


# --- budowa ----------------------------------------------------------------------------------------------------

## Koszt budowy sztuki (D15) po statach: piasek × build_sand_mult × build_cost_mult_<rodzina> + build_cost_sand_add_s
## (M10 drzewko BUILD, ujemny; min 0); waluty × rodzina (zaokraglone do 5); Zlom bez zmian.
## {sand_s, blood, souls, scrap, crystal_any}.
## Z25 (D226): × machines.same_tier_growth^n – n = Maszyny tego samego tieru na posadzce (piasek, waluty, Zlom).
func build_cost(def: MachineDef) -> Dictionary:
	var fam := effects.stat(StringName("build_cost_mult_%s" % def.family))
	var tm := same_tier_mult(def.tier)
	var out := {"sand_s": maxf(0.0, def.cost_sand_s * effects.stat(&"build_sand_mult") * fam * tm
		+ effects.stat(&"build_cost_sand_add_s"))}
	var pm := effects.stat(&"price_mult_all")
	if def.cost_blood > 0:
		out["blood"] = ResolveSystem.round_currency(def.cost_blood * fam * pm * tm)
	if def.cost_souls > 0:
		out["souls"] = ResolveSystem.round_currency(def.cost_souls * fam * pm * tm)
	if def.cost_scrap > 0:
		out["scrap"] = roundi(def.cost_scrap * tm)
	if def.cost_crystal_any > 0:
		out["crystal_any"] = def.cost_crystal_any
	# Z7: pierwsze N budow w zyciu bez piasku (stat free_build_first; Maszyna startowa sie nie liczy).
	if free_builds_left() > 0:
		out["sand_s"] = 0.0
		out["free_sand"] = true
	return out


## Z7: budowy bez piasku pozostale w zyciu.
func free_builds_left() -> int:
	return maxi(0, int(effects.stat(&"free_build_first")) - free_builds_used)


## Z25 (D226): mnoznik ceny kolejnej Maszyny tieru = machines.same_tier_growth ^ (Maszyny tego tieru na posadzce)
## – ROBOCZE: liczone stojace (rozbiorka obniza nastepna cene).
func same_tier_mult(tier: int) -> float:
	var n := 0
	for m in instances:
		if m.tier == tier:
			n += 1
	return pow(float(DB.balance.get_value("machines.same_tier_growth", 1.0)), n)


## Limit Gniazd Piwnicy dziala tylko przy floor.slots_block (autor 24.12.2026: tymczasowo wylaczony).
func has_slots_for(def: MachineDef) -> bool:
	if not bool(DB.balance.get_value("floor.slots_block", false)):
		return true
	return Run.slots_used + def.slot_size <= Run.slots_total


## {ok: bool, why: StringName} – kolejnosc powodow: family_locked, locked, no_slots (tylko slots_block), no_place,
## no_scrap, no_blood, no_souls, no_sand.
func can_build(def_id: StringName) -> Dictionary:
	var def := DB.machine(def_id) as MachineDef
	if def != null and Run.is_family_locked(def.family):
		return {"ok": false, "why": WHY_FAMILY_LOCKED}
	if def == null or not is_unlocked(def):
		return {"ok": false, "why": &"locked"}
	if not has_slots_for(def):
		return {"ok": false, "why": &"no_slots"}
	if floor_sys.find_place(floor_cells(def)).is_empty():
		return {"ok": false, "why": WHY_NO_PLACE}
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


## M5: odblokowana = schemat kupiony na Stole (D15). Maszyna bez definicji schematu (fixture) – tylko tier I.
func is_unlocked(def: MachineDef) -> bool:
	if Run.schematics != null and SchematicSystem.def_of(def.id) != null:
		return Run.schematics.is_bought(def.id)
	return def.tier == 1


## Buduje Maszyne (pobiera koszt, chyba ze free_build – Maszyna startowa). null = brak miejsca/definicji
## (sprawdz can_build wczesniej).
## Miejsca posadzki zajmowane przez Maszynę: 1 przy floor.one_cell_per_machine (autor 19.11 – siatka, Gniazda
## liczone osobno przez slot_size), inaczej slot_size (para / kwadrat 2×2).
func floor_cells(def: MachineDef) -> int:
	return 1 if floor_sys.nested or bool(DB.balance.get_value("floor.one_cell_per_machine", false)) else def.slot_size


## Dlaczego Maszyna o `need` miejscach nie stanie na `slot`: no_nest, nest_blocked (boss), nest_taken albo "".
func slot_error(slot: int, need: int = 1) -> StringName:
	if slot < 0 or slot >= floor_sys.size():
		return WHY_NO_NEST
	if floor_sys.is_blocked(slot):
		return WHY_NEST_BLOCKED
	return WHY_NEST_TAKEN if floor_sys.find_place(need, slot).is_empty() else &""


## slot = wskazane miejsce (sprawdz slot_error), NO_SLOT = pierwsze wolne.
func build(def_id: StringName, free_build: bool = false, slot: int = NO_SLOT) -> MachineInst:
	var def := DB.machine(def_id) as MachineDef
	if def == null:
		push_error("MachineSystem.build: nieznana Maszyna '%s'" % def_id)
		return null
	var place := floor_sys.find_place(floor_cells(def), slot)
	if place.is_empty():
		return null
	var cost := {} if free_build else build_cost(def)
	if not free_build:
		if bool(cost.get("free_sand", false)):
			free_builds_used += 1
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
	m.paid = {"blood": int(cost.get("blood", 0)), "souls": int(cost.get("souls", 0))}
	MachineHealth.setup(m)
	floor_sys.occupy(place, m.id)
	instances.append(m)
	Run.slots_used += def.slot_size
	if not Meta.machines_known.has(def.id):
		Meta.machines_known.append(def.id)
	EventBus.emit(&"machine_built", {
		"machine": m.id, "def": String(def.id), "family": String(def.family), "tier": def.tier,
		"slot": place[0], "cells": place.duplicate(), "free": free_build, "cost": cost, "slots_used": Run.slots_used,
		"slots_total": Run.slots_total, "slot_size": def.slot_size,
	})
	return m


## {ok, why}: no_machine, wrong_phase (fazy jak naprawa: phase.repair.phases), no_place (brak wolnego gniazda).
func can_move(inst_id: int) -> Dictionary:
	var m := get_inst(inst_id)
	if m == null:
		return {"ok": false, "why": WHY_NO_MACHINE}
	if not MachineHealth.in_repair_phase():
		return {"ok": false, "why": PhaseSystem.WHY_WRONG_PHASE}
	if floor_sys.find_place(m.cells.size()).is_empty():
		return {"ok": false, "why": WHY_NO_PLACE}
	return {"ok": true, "why": &""}


## Przenosi Maszyne za darmo (sprawdz can_move i slot_error); ladowanie, zycie i krysztaly bez zmian.
## -> machine_moved. Zwraca {machine, slot, from}; {} = nie ma Maszyny albo miejsca.
func move(inst_id: int, slot: int = NO_SLOT) -> Dictionary:
	var m := get_inst(inst_id)
	if m == null:
		return {}
	var place := floor_sys.find_place(m.cells.size(), slot)
	if place.is_empty():
		return {}
	var from := m.cells[0]
	floor_sys.release(m.id)
	floor_sys.occupy(place, m.id)
	m.cells = place
	EventBus.emit(&"machine_moved", {"machine": m.id, "def": String(m.def_id), "from": from, "to": place[0]})
	return {"machine": m.id, "slot": place[0], "from": from}


## Ostatniej dzialajacej Maszyny nie da sie rozebrac (last_machine) – bez niej nastepna fala to przegrana.
## {ok, why}: istnieje i nie pracuje (ROBOCZE: bez rozbiorki w active).
func can_dismantle(inst_id: int) -> Dictionary:
	var m := get_inst(inst_id)
	if m == null:
		return {"ok": false, "why": &"no_machine"}
	if instances.size() <= 1 or MachineHealth.working() == [m]:
		return {"ok": false, "why": WHY_LAST_MACHINE}
	if m.state == ACTIVE:
		return {"ok": false, "why": &"busy"}
	return {"ok": true, "why": &""}


## Zwrot Zlomu = floor(cost_scrap × salvage_return_pct) (M5) + Z13 stat salvage_scrap (staly Zlom za rozbiorke).
## salvage_return_pct dotyczy TYLKO Zlomu (Z13 – semantyka potwierdzona); Krew/Dusze – salvage_currency_pct.
func dismantle_refund(def: MachineDef) -> int:
	return floori(def.cost_scrap * effects.stat(&"salvage_return_pct") + ResolveSystem.EPS) \
		+ maxi(0, int(effects.stat(&"salvage_scrap")))


## Z13: zwrot walut z budowy (zaplacone × salvage_currency_pct, w dol do round_to): {blood, souls}.
func dismantle_currency(m: MachineInst) -> Dictionary:
	var pct := effects.stat(&"salvage_currency_pct")
	var out := {"blood": 0, "souls": 0}
	if pct <= 0.0 or m == null:
		return out
	for cur: String in ["blood", "souls"]:
		out[cur] = floori(int(m.paid.get(cur, 0)) * pct + ResolveSystem.EPS)
	return out


func dismantle(inst_id: int, cause: StringName = &"player") -> int:
	var m := get_inst(inst_id)
	if m == null:
		return 0
	var def := DB.machine(m.def_id) as MachineDef
	var refund := dismantle_refund(def) if def != null and cause == &"player" else 0
	var back := dismantle_currency(m) if cause == &"player" else {"blood": 0, "souls": 0}
	var cells := floor_sys.release(m.id)
	instances.erase(m)
	Run.slots_used -= def.slot_size if def != null else 0
	if refund > 0:
		Run.earn(&"scrap", refund, &"dismantle")
	for cur2: String in ["blood", "souls"]:
		if int(back[cur2]) > 0:
			Run.earn(StringName(cur2), int(back[cur2]), &"dismantle")
	effects.remove_machine_boosts(m.id)
	# Autor 23.12.2026: wlozone krysztaly gina z Maszyna (nie wracaja do zapasu) – zdarzenie na kazdy krysztal.
	var lost: Array[String] = []
	for cid in m.crystals():
		lost.append(String(cid))
		EventBus.emit(&"crystal_destroyed", {
			"machine": m.id, "def": String(m.def_id), "family": String(m.family), "crystal": String(cid),
			"cause": "dismantle" if cause == &"player" else String(cause),
		})
	EventBus.emit(&"machine_dismantled", {
		"machine": m.id, "def": String(m.def_id), "refund_scrap": refund, "cells": cells,
		"crystal_lost": String(m.crystal), "crystals_lost": lost,
		"slots_used": Run.slots_used, "slots_total": Run.slots_total,
		"cause": String(cause), "tier": m.tier, "family": String(m.family),
		"refund_blood": int(back["blood"]), "refund_souls": int(back["souls"]),
	})
	return refund


# --- praca ----------------------------------------------------------------------------------------------------

func get_inst(inst_id: int) -> MachineInst:
	for m in instances:
		if m.id == inst_id:
			return m
	return null


## Pulapka w walce (active) albo poza nia (idle).
func set_working(m: MachineInst, on: bool) -> void:
	_set_state(m, ACTIVE if on else IDLE)


## Tempo pracy w ticku: boosty Maszyny (Szal, karty – EffectSystem.machine_speed) × stat helper_machine_speed_mult,
## gdy przy Maszynie stoi aktywny pomocnik (HelperSystem.active_at – przypisany, nie UNPAID), i spowolnienie od stwora.
func speed(m: MachineInst) -> float:
	var v := effects.machine_speed(m.id) * (1.0 + Run.traps.field.machine_mod(m, &"haste")) * (1.0 - Reach.slow_pct(m))
	if Run.helpers != null and Run.helpers.active_at(m.id) != null:
		v *= effects.stat(&"helper_machine_speed_mult")
	return v


# --- krysztaly (M4) --------------------------------------------------------------------------------------------

## Liczba gniazd krysztalu postawionej Maszyny.
func crystal_slots(m: MachineInst) -> int:
	return crystal_slots_of(DB.machine(m.def_id) as MachineDef)


## Gniazda krysztalu definicji (tez przed budowa): MachineDef.crystal_slots + stat crystal_slots_add (perki).
func crystal_slots_of(def: MachineDef) -> int:
	return def.crystal_slots + roundi(effects.stat(&"crystal_slots_add")) if def != null else 0


## {ok, why}: no_machine, no_slot, occupied (wszystkie gniazda zajete – bez zamiany), no_crystal.
func can_insert(inst_id: int, crystal: StringName) -> Dictionary:
	var m := get_inst(inst_id)
	if m == null:
		return {"ok": false, "why": WHY_NO_MACHINE}
	if crystal_slots(m) <= 0:
		return {"ok": false, "why": WHY_NO_SLOT}
	if m.crystals().size() >= crystal_slots(m):
		return {"ok": false, "why": WHY_OCCUPIED}
	if DB.crystal(crystal) == null or Run.crystal_count(crystal) <= 0:
		return {"ok": false, "why": WHY_NO_CRYSTAL}
	return {"ok": true, "why": &""}


## Wklada krysztal w pierwsze wolne gniazdo (sprawdz can_insert wczesniej) – na stale, ginie z Maszyna.
func insert_crystal(inst_id: int, crystal: StringName) -> Dictionary:
	var m := get_inst(inst_id)
	var taken := Run.take_crystal_for_machine(crystal)
	if effects.stat(&"crystal_brittle") > 0.0:
		# M8 Kruchy Krysztal: krysztal peka przy wlozeniu (zuzyty z zapasu, slot zostaje wolny).
		effects.consume(EffectSystem.ON_CRYSTAL_INSERT, {"family": String(m.family)})
		var broke := {"machine": m.id, "def": String(m.def_id), "family": String(m.family), "crystal": String(crystal),
			"cause": "brittle"}
		EventBus.emit(&"crystal_destroyed", broke)
		broke["brittle"] = true
		broke["stock"] = Run.crystal_count(crystal)
		return broke
	var slot := m.crystals().size()
	if m.crystal == &"":
		m.crystal = crystal
	else:
		m.crystals_extra.append(crystal)
	var payload := {
		"machine": m.id, "def": String(m.def_id), "family": String(m.family), "tier": m.tier,
		"crystal": String(crystal), "slot": slot, "slots": crystal_slots(m),
		"machines_only": bool(taken["machines_only"]), "stock": Run.crystal_count(crystal),
		"life_time_s": DB.balance.ticks_to_s(Run.life_time_ticks),
	}
	EventBus.emit(&"crystal_inserted", payload)
	return payload


func to_json() -> Array:
	var out: Array = []
	for m in instances:
		var d := m.to_json().merged(MachineHealth.snapshot(m)).merged(Run.traps.json(m))
		var def := DB.machine(m.def_id) as MachineDef
		if def != null:
			d["slot_size"] = def.slot_size
		d["crystal_slots"] = crystal_slots(m)
		d["speed"] = speed(m)
		d["stalled_s"] = stalled_s(m)
		d.merge(Reach.json(m))
		var h: HelperSystem.HelperInst = Run.helpers.for_machine(m.id) if Run.helpers != null else null
		d["helper"] = h.id if h != null else -1
		d["helper_class"] = String(h.def_id) if h != null else ""
		out.append(d)
	return out


## Pulapka psuje sie w walce: ladowanie przepada, stan broken.
func break_down(m: MachineInst) -> void:
	m.work_total_ticks = 0
	m.work_left_ticks = 0
	m.immune_until = 0
	m.buffs = {}
	Reach.clear(m)
	_set_state(m, BROKEN)


## Naprawiona Maszyna wraca do pracy.
func restore(m: MachineInst) -> void:
	_set_state(m, IDLE)


func _set_state(m: MachineInst, s: StringName) -> void:
	if m.state == s:
		return
	var prev := m.state
	m.state = s
	EventBus.emit(&"machine_state_changed", {
		"machine": m.id, "def": String(m.def_id), "state": String(s), "prev": String(prev),
	})


# --- Karty Losu (M8) -------------------------------------------------------------------------------------------

const CAUSE_CURSE: StringName = &"curse"


## Czy Maszyna stoi (Zaciecie, cala rodzina – Krwawy Weksel albo wylaczona przez stwora).
func is_stalled(m: MachineInst) -> bool:
	var now := Run.life_time_ticks
	return m.stall_until_tick > now or int(family_stall_until.get(m.family, 0)) > now or Reach.is_disabled(m)


## Pozostale sekundy postoju (0 = pracuje).
func stalled_s(m: MachineInst) -> float:
	var until := maxi(m.stall_until_tick, int(family_stall_until.get(m.family, 0)))
	return DB.balance.ticks_to_s(maxi(Reach.disabled_left(m), until - Run.life_time_ticks))


## Postoj: random_active (losowa Maszyna active – strumien `stream`, domyslnie stall; M9 Kajdany: shackles;
## brak -> false), rodzina (MachineDef.FAMILIES)
## albo all. Zeton (chip) w EffectSystem.timers. -> machine_stalled {machine (−1 = rodzina), family, target, stall_s}.
func stall(target: StringName, ticks: int, source: StringName, chip: Dictionary = {},
		stream: StringName = STALL_STREAM) -> bool:
	if ticks <= 0:
		return false
	var until := Run.life_time_ticks + ticks
	var machine := -1
	var family := ""
	match target:
		STALL_RANDOM_ACTIVE:
			var active: Array[MachineInst] = []
			for m in instances:
				if m.state == ACTIVE:
					active.append(m)
			if active.is_empty():
				return false
			var pick := active[Rng.randi_range(stream, 0, active.size() - 1)]
			pick.stall_until_tick = maxi(pick.stall_until_tick, until)
			machine = pick.id
			family = String(pick.family)
		STALL_ALL:
			for m2 in instances:
				m2.stall_until_tick = maxi(m2.stall_until_tick, until)
			family = String(STALL_ALL)
		_:
			family_stall_until[target] = maxi(int(family_stall_until.get(target, 0)), until)
			family = String(target)
	if not chip.is_empty():
		effects.add_timer(StringName("stall_%s" % (str(machine) if machine >= 0 else family)), source, ticks, chip)
	EventBus.emit(&"machine_stalled", {
		"machine": machine, "family": family, "target": String(target), "stall_s": DB.balance.ticks_to_s(ticks),
		"source": String(source),
	})
	return true


## Rozbiorka (D8e): najslabsza Maszyna tier >= min_tier – najnizszy tier, potem najtansza (Krew + Dusze), remis ->
## najstarsza. Bez zwrotu; w walce (active) – doomed, rozbiera TrapSystem. false = brak celu.
func dismantle_weakest(min_tier: int, source: StringName) -> bool:
	var best: MachineInst = null
	var best_key: Array[int] = []
	for m in instances:
		if m.tier < min_tier or m.doomed:
			continue
		var def := DB.machine(m.def_id) as MachineDef
		var price := (def.cost_blood + def.cost_souls) if def != null else 0
		var key: Array[int] = [m.tier, price, m.built_tick, m.id]
		if best == null or _less(key, best_key):
			best = m
			best_key = key
	if best == null:
		return false
	EventBus.emit(&"machine_doomed", {"machine": best.id, "def": String(best.def_id), "tier": best.tier,
		"state": String(best.state), "source": String(source)})
	if best.state == ACTIVE:
		best.doomed = true
	else:
		dismantle(best.id, CAUSE_CURSE)
	return true


static func _less(a: Array[int], b: Array[int]) -> bool:
	for i in mini(a.size(), b.size()):
		if a[i] != b[i]:
			return a[i] < b[i]
	return false
