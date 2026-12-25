# Od 25.12.2026 Maszyny to pulapki (MachineDef.effect) – nie biora ofiar, dziala za nie TrapSystem; tu zostaje budowa,
# rozbiorka, gniazda i postoj. Cykl z ofiarami nizej dotyczy dawnych Maszyn (effect "", tylko testy).
# Maszyny na posadzce (M1–M5, M11, M12): budowa (koszt, Gniazda, miejsce), rozbiorka (zwrot Zlomu w dol), stany
# idle -> occupied -> active -> idle, cykl w tickach (Run.life_time_ticks – stoi w pauzie). Wynik cyklu liczy
# ResolveSystem. Autor 19.12.2026: bez przerwy po cyklu (dawny stan cooldown, machines.cooldown_s) i bez licznika
# bezczynnosci (idle_long / machine_idle_long) – stare zapisy: after_load mapuje cooldown -> idle.
# Krysztaly (M4, autor 23.12.2026): kazda Maszyna ma >= 1 gniazdo (MachineDef.crystal_slots + stat
# crystal_slots_add), insert_crystal na stale – bez wyjecia i zamiany; rozbiorka niszczy (crystal_destroyed).
# Kwarc w Wyroku (cycle_mult), Onyks w Pokucie (drugi cykl),
# boosty Maszyny z EffectSystem (Szal: value ticków pracy na tick – akumulator, stoi w pauzie).
# M5: Seria – Maszyna przyjmuje do series_size ofiar (occupied), cykl startuje przy komplecie albo po
# machines.series_wait_s od pierwszej ofiary (niepelna grupa); czas pracy grupy = work_time × max(mult ofiar).
# Budowa tylko z kupionym schematem (SchematicSystem; Maszyna bez definicji schematu – tier I wolny, fixture testow).
# M8: stall(target, ticks) – Zaciecie (losowa Maszyna active, strumien stall), Krwawy Weksel (cala
# rodzina) – stojaca Maszyna nie posuwa cyklu ani czekania Serii (machine_stalled); Kruchy Krysztal (stat
# crystal_brittle > 0 – wlozony krysztal peka, ladunek on crystal_insert); dismantle_weakest (Rozbiorka, D8e – bez
# zwrotu; w cyklu – po koncu cyklu, cause curse); price_mult_all (Demon Pamieta) na Krwi/Duszach budowy.
# Specyfikacja: docs/mechaniki/03_maszyny.md §2.3–2.8, 04 §2.3–2.4, 10 §2.10. Instancja: Run.machines.
class_name MachineSystem
extends RefCounted

const IDLE: StringName = &"idle"
const OCCUPIED: StringName = &"occupied"
const ACTIVE: StringName = &"active"
## Petla pietra: zycie 0 – nie pracuje i nie przyjmuje do naprawy (MachineHealth).
const BROKEN: StringName = &"broken"
## Stan usuniety 19.12.2026 – tylko mapowanie starych zapisow (after_load).
const LEGACY_COOLDOWN: StringName = &"cooldown"
const PLACED_BY_PLAYER: StringName = &"player"
## M6: pomocnik kladzie ofiare ta sama sciezka (place_from_ring) – victim_placed {by: helper}.
const PLACED_BY_HELPER: StringName = &"helper"
## M4: drugi cykl Onyksu w Pokucie (placed_by w machine_cycle_started).
const PLACED_BY_CRYSTAL: StringName = &"crystal"
## M4: strumien Rng efektow krysztalow (nie przesuwa lupu/Prob).
const CRYSTALS_STREAM: StringName = &"crystals"
const WHY_NO_MACHINE: StringName = &"no_machine"
const WHY_NO_SLOT: StringName = &"no_slot"
const WHY_OCCUPIED: StringName = &"occupied"
const WHY_NO_CRYSTAL: StringName = &"no_crystal"
const WHY_LAST_MACHINE: StringName = &"last_machine"
const WHY_FAMILY_LOCKED: StringName = &"family_locked"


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
	## Krysztal w pierwszym gniezdzie; kolejne gniazda (gdy > 1) – crystals_extra. Osobne pole = stare zapisy bez zmian.
	var crystal: StringName = &""
	var crystals_extra: Array[StringName] = []
	var placed_by: StringName = &""
	var built_tick: int = 0
	var cycles: int = 0
	var last_loot: Dictionary = {}
	var is_free: bool = false
	## M4: ulamek ticku pracy z boostu (Szal ×1.5 – co drugi tick 2 ticki pracy).
	var work_acc: float = 0.0
	## M4: ofiary czekajace na drugi cykl (Onyks w Pokucie) – raz.
	var repeat_victims: Array = []
	var repeating: bool = false
	## M5: Seria – ile tickow zostalo do startu z niepelna grupa (od pierwszej ofiary).
	var series_wait_left_ticks: int = 0
	var series_wait_total_ticks: int = 0
	var series_size: int = 1
	## M8: Zaciecie – Maszyna stoi do tego ticku czasu zycia (0 = nie stoi); doomed – Rozbiorka po koncu cyklu.
	var stall_until_tick: int = 0
	var doomed: bool = false
	## Z13: waluty zaplacone przy budowie {blood, souls} (zwrot salvage_currency_pct przy rozbiorce).
	var paid: Dictionary = {}
	## Zycie (MachineHealth; hp_max 0 = Maszyna bez zycia, poza petla pietra).
	var hp: float = 0.0
	var hp_max: int = 0
	## Pulapka (TrapSystem): niewrazliwosc do ticku czasu zycia; id stworow ostatniego celu (promien, przytrzymanie).
	var immune_until: int = 0
	var fx_victims: Array[int] = []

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
		var vs: Array = []
		for v: VictimSystem.VictimInst in victims:
			vs.append(v.to_json())
		return {
			"id": id, "def": String(def_id), "family": String(family), "tier": tier, "cells": cells.duplicate(),
			"state": String(state), "victims": vs,
			"work_total_s": DB.balance.ticks_to_s(work_total_ticks),
			"work_left_s": DB.balance.ticks_to_s(work_left_ticks),
			"progress": 1.0 - float(work_left_ticks) / float(work_total_ticks) if work_total_ticks > 0 else 0.0,
			"crystal": String(crystal), "crystals": crystals().map(func(c: StringName) -> String: return String(c)),
			"cycles": cycles, "last_loot": last_loot.duplicate(true), "free": is_free,
			"repeating": repeating, "series_size": series_size, "victims_count": victims.size(),
			"doomed": doomed,
		}


var instances: Array[MachineInst] = []
var next_id: int = 1
var floor_sys: FloorSystem
var effects: EffectSystem
var resolver: ResolveSystem
## Zbudowane w zyciu (bez darmowej startowej) – metryka machines_built.
var built_count: int = 0
## M6: ofiary polozone z pierscieni (gracz + pomocnicy) – mianownik automation_share.
var placed_total: int = 0
## M8: Krwawy Weksel – rodzina -> tick czasu zycia, do ktorego cala rodzina stoi.
var family_stall_until: Dictionary = {}
## Z7: budowy bez piasku zuzyte w zyciu (stat free_build_first).
var free_builds_used: int = 0
## M8: domyslny strumien losowania celu Zaciecia (stall).
const STALL_STREAM: StringName = &"stall"
const STALL_RANDOM_ACTIVE: StringName = &"random_active"
const STALL_ALL: StringName = &"all"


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
		if is_trap(m):
			continue
		if is_stalled(m) and (m.state == ACTIVE or m.state == OCCUPIED):
			continue
		match m.state:
			ACTIVE:
				m.work_acc += speed(m)
				var step := floori(m.work_acc + ResolveSystem.EPS)
				m.work_acc -= step
				m.work_left_ticks -= step
				if m.work_left_ticks <= 0:
					_finish_cycle(m)
			OCCUPIED:
				m.series_wait_left_ticks -= 1
				if m.series_wait_left_ticks <= 0 and not m.victims.is_empty():
					_start_cycle(m)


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
	return 1 if bool(DB.balance.get_value("floor.one_cell_per_machine", false)) else def.slot_size


func build(def_id: StringName, free_build: bool = false) -> MachineInst:
	var def := DB.machine(def_id) as MachineDef
	if def == null:
		push_error("MachineSystem.build: nieznana Maszyna '%s'" % def_id)
		return null
	var place := floor_sys.find_place(floor_cells(def))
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
	m.series_size = def.series_size
	m.paid = {"blood": int(cost.get("blood", 0)), "souls": int(cost.get("souls", 0))}
	MachineHealth.setup(m)
	floor_sys.occupy(place, m.id)
	instances.append(m)
	Run.slots_used += def.slot_size
	if not Meta.machines_known.has(def.id):
		Meta.machines_known.append(def.id)
	EventBus.emit(&"machine_built", {
		"machine": m.id, "def": String(def.id), "family": String(def.family), "tier": def.tier,
		"cells": place.duplicate(), "free": free_build, "cost": cost, "slots_used": Run.slots_used,
		"slots_total": Run.slots_total, "slot_size": def.slot_size, "series": def.series_size > 1,
		"series_size": def.series_size,
	})
	return m


## Petla pietra: ostatniej dzialajacej Maszyny nie da sie rozebrac (last_machine) – bez niej nastepna fala to przegrana.
## {ok, why}: istnieje i nie pracuje (ROBOCZE: bez rozbiorki w occupied/active – mechaniki/03 §2.8).
func can_dismantle(inst_id: int) -> Dictionary:
	var m := get_inst(inst_id)
	if m == null:
		return {"ok": false, "why": &"no_machine"}
	if PhaseSystem.on() and (instances.size() <= 1 or MachineHealth.working() == [m]):
		return {"ok": false, "why": WHY_LAST_MACHINE}
	if m.state == ACTIVE or m.state == OCCUPIED:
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


# --- cykl ----------------------------------------------------------------------------------------------------

func get_inst(inst_id: int) -> MachineInst:
	for m in instances:
		if m.id == inst_id:
			return m
	return null


static func is_trap(m: MachineInst) -> bool:
	var def := DB.machine(m.def_id) as MachineDef
	return def != null and def.is_trap()


## Pulapka w walce (active) albo poza nia (idle).
func set_working(m: MachineInst, on: bool) -> void:
	_set_state(m, ACTIVE if on else IDLE)


## Maszyny przyjmujace ofiare: idle albo occupied (Seria niepelna; M5); pulapki nie przyjmuja.
func idle_machines() -> Array[MachineInst]:
	var out: Array[MachineInst] = []
	for m in instances:
		if not is_trap(m) and (m.state == IDLE or m.state == OCCUPIED) and m.victims.size() < m.series_size:
			out.append(m)
	return out


## Czas pracy w tickach: work_time_s × ofiara.work_time_mult × machine_cycle_mult × machine_cycle_mult_<rodzina>
## × krysztal cycle_mult (M4: Kwarc w Wyroku 0.6). Szal (boost) nie zmienia liczby ticków – przyspiesza ich uplyw.
## v = null → Seria: max work_time_mult ofiar w Maszynie (M5).
## M11 (D22): manual = ofiare polozyl gracz -> × manual_action_time_mult (od P-073 A zadna postac go nie zmienia –
## stat i kod zostaja jako dzwignia; reczne pociagniecie, bo polozenie jest logicznie natychmiastowe).
func work_ticks(m: MachineInst, v: VictimSystem.VictimInst = null, manual: bool = false) -> int:
	var def := DB.machine(m.def_id) as MachineDef
	var vm := 1.0
	if v != null:
		vm = v.work_time_mult
	elif not m.victims.is_empty():
		vm = 0.0
		for x: VictimSystem.VictimInst in m.victims:
			vm = maxf(vm, x.work_time_mult)
	var s := def.work_time_s * vm * effects.stat(&"machine_cycle_mult") \
		* effects.stat(StringName("machine_cycle_mult_%s" % m.family)) * m.crystal_value(&"cycle_mult", 1.0)
	if manual:
		s *= effects.stat(&"manual_action_time_mult")
	return maxi(1, DB.balance.s_to_ticks(s))


## Tempo pracy w ticku: boosty Maszyny (Szal, karty – EffectSystem.machine_speed) × stat helper_machine_speed_mult,
## gdy przy Maszynie stoi aktywny pomocnik (HelperSystem.active_at – przypisany, nie UNPAID). D224 (Q50): zamiast
## tempa przyprowadzenia (fetch_s 0) – perk Steady Hand, wezly HELPER SPEED. Liczy sie w work_acc (jak Szal).
func speed(m: MachineInst) -> float:
	var v := effects.machine_speed(m.id)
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


## Wklada krysztal w pierwsze wolne gniazdo (sprawdz can_insert wczesniej) – na stale, ginie z Maszyna;
## czytany przy cyklu/rozstrzygnieciu.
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


## Jedyna sciezka kladzenia ofiary z pierscienia (gracz – GameAPI.place_victim, pomocnik – HelperSystem, M6):
## zdjecie z pierscienia, wycena biezaca, victim_placed {placed_by, by, helper}, place_victim. Sprawdz wczesniej,
## ze ofiara jest przy pierscieniu i Maszyna przyjmuje.
func place_from_ring(m: MachineInst, victim_id: int, by: StringName = PLACED_BY_PLAYER, helper: int = -1) -> Dictionary:
	var ring := Run.chute.ring_of(victim_id)
	var v := Run.chute.take(victim_id)
	Run.victims.revalue(v)
	var def := DB.machine(m.def_id) as MachineDef
	placed_total += 1
	EventBus.emit(&"victim_placed", {
		"victim": v.id, "machine": m.id, "def": String(m.def_id), "family": String(def.family), "ring": ring,
		"weight": String(v.weight_id), "blood": v.blood, "souls": v.souls,
		"waited_s": DB.balance.ticks_to_s(Run.life_time_ticks - v.arrived_tick),
		"placed_by": String(by), "by": String(by), "helper": helper,
	})
	place_victim(m, v, by)
	return {"victim": v.id, "machine": m.id, "work_s": DB.balance.ticks_to_s(m.work_total_ticks)}


## Ofiara wchodzi (M5 Seria): gdy grupa niepelna – occupied i (przy pierwszej) odliczanie series_wait_s;
## komplet → cykl. Wycena przeliczana przy wejsciu (GameAPI).
func place_victim(m: MachineInst, v: VictimSystem.VictimInst, placed_by: StringName = PLACED_BY_PLAYER) -> void:
	m.victims.append(v)
	m.placed_by = placed_by
	if m.victims.size() < m.series_size:
		if m.victims.size() == 1:
			m.series_wait_total_ticks = maxi(1, DB.balance.s_to_ticks(
				float(DB.balance.get_value("machines.series_wait_s", 0.0))))
			m.series_wait_left_ticks = m.series_wait_total_ticks
		_set_state(m, OCCUPIED)
		return
	_start_cycle(m)


## Start cyklu dla ofiar w Maszynie (komplet albo koniec oczekiwania Serii) -> machine_cycle_started.
func _start_cycle(m: MachineInst) -> void:
	var waited := m.series_wait_total_ticks - m.series_wait_left_ticks if m.state == OCCUPIED else 0
	m.work_acc = 0.0
	_set_state(m, OCCUPIED)
	m.work_total_ticks = work_ticks(m, null, m.placed_by == PLACED_BY_PLAYER)
	m.work_left_ticks = m.work_total_ticks
	m.series_wait_left_ticks = 0
	_set_state(m, ACTIVE)
	var ids: Array = []
	for x: VictimSystem.VictimInst in m.victims:
		ids.append(x.id)
	EventBus.emit(&"machine_cycle_started", {
		"machine": m.id, "def": String(m.def_id), "family": String(m.family), "victims": ids,
		"work_s": DB.balance.ticks_to_s(m.work_total_ticks), "placed_by": String(m.placed_by),
		"series_size": m.series_size, "filled": ids.size(), "full": ids.size() >= m.series_size,
		"waited_s": DB.balance.ticks_to_s(maxi(0, waited)),
		"manual_mult": effects.stat(&"manual_action_time_mult") if m.placed_by == PLACED_BY_PLAYER else 1.0,
	})


func to_json() -> Array:
	var out: Array = []
	for m in instances:
		var d := m.to_json().merged(MachineHealth.json(m)).merged(Run.traps.json(m))
		var def := DB.machine(m.def_id) as MachineDef
		if def != null and def.family == &"trial":
			d["p_survive"] = resolver.trial_chance(m)
			if def.special_rule == ResolveSystem.RULE_JAR:
				d["p_backfire"] = resolver.jar_backfire_p(d["p_survive"])
				d["p_die"] = ResolveSystem.die_p(d["p_survive"], d["p_backfire"])
		if def != null:
			# M10 (F9): szansa DOUBLE po statach – popup Maszyny nie liczy sam.
			d["double_chance"] = effects.stat(&"double_cycle_chance_pct")
			d["slot_size"] = def.slot_size
			d["rule"] = String(def.special_rule)
			d["loot_bonus_pct"] = def.loot_bonus_pct
		d["crystal_slots"] = crystal_slots(m)
		d["speed"] = speed(m)
		d["stalled_s"] = stalled_s(m)
		var h: HelperSystem.HelperInst = Run.helpers.for_machine(m.id) if Run.helpers != null else null
		d["helper"] = h.id if h != null else -1
		d["helper_class"] = String(h.def_id) if h != null else ""
		d["helper_pts"] = resolver.helper_pts(m)
		out.append(d)
	return out


func _finish_cycle(m: MachineInst) -> void:
	var outcomes := resolver.resolve(m)
	m.cycles += 1
	# Onyks w Pokucie (M4): z szansa ofiary zostaja na drugi cykl (raz) – Maszyna rusza od razu bez nowej ofiary.
	var p_repeat := m.crystal_value(&"repeat_cycle_chance")
	if not m.repeating and p_repeat > 0.0 and Rng.roll(CRYSTALS_STREAM, p_repeat):
		m.repeat_victims = m.victims.duplicate()
		for o: Variant in outcomes:
			(o as Dictionary)["repeat"] = true
	m.repeating = false
	m.victims.clear()
	EventBus.emit(&"machine_cycle_finished", {
		"machine": m.id, "def": String(m.def_id), "family": String(m.family), "outcomes": outcomes,
	})
	if m.doomed:
		m.repeat_victims = []
		dismantle(m.id, CAUSE_CURSE)
		return
	_to_idle(m)


func _to_idle(m: MachineInst) -> void:
	if not m.repeat_victims.is_empty():
		var again: Array = m.repeat_victims
		m.repeat_victims = []
		m.repeating = true
		_set_state(m, IDLE)
		m.victims = again
		m.placed_by = PLACED_BY_CRYSTAL
		_start_cycle(m)
		return
	_set_state(m, IDLE)


## Pulapka psuje sie w walce: ladowanie przepada, stan broken.
func break_down(m: MachineInst) -> void:
	m.work_total_ticks = 0
	m.work_left_ticks = 0
	m.immune_until = 0
	_set_state(m, BROKEN)


## Naprawiona Maszyna wraca do pracy.
func restore(m: MachineInst) -> void:
	_set_state(m, IDLE)


## Stary zapis zycia (przed 19.12.2026): Maszyna w przerwie po cyklu (cooldown) -> idle; Onyks z ofiarami na drugi
## cykl rusza od razu. Pola idle_ticks / cooldown_left_ticks SaveCodec pomija sam (nie ma ich w klasie).
func after_load() -> void:
	for m in instances:
		if m.state == LEGACY_COOLDOWN:
			if m.repeat_victims.is_empty():
				m.state = IDLE
			else:
				_to_idle(m)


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


## Czy Maszyna stoi (Zaciecie albo cala rodzina – Krwawy Weksel).
func is_stalled(m: MachineInst) -> bool:
	var now := Run.life_time_ticks
	return m.stall_until_tick > now or int(family_stall_until.get(m.family, 0)) > now


## Pozostale sekundy postoju (0 = pracuje).
func stalled_s(m: MachineInst) -> float:
	var until := maxi(m.stall_until_tick, int(family_stall_until.get(m.family, 0)))
	return DB.balance.ticks_to_s(maxi(0, until - Run.life_time_ticks))


## Postoj: random_active (losowa Maszyna active – strumien `stream`, domyslnie stall; M9 Kajdany: shackles;
## brak -> false), rodzina (verdict/penance/trial)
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
## najstarsza. Bez zwrotu; w cyklu (active/occupied) – po koncu cyklu (doomed). false = brak celu.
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
	if best.state == ACTIVE or best.state == OCCUPIED:
		best.doomed = true
	else:
		dismantle(best.id, CAUSE_CURSE)
	return true


static func _less(a: Array[int], b: Array[int]) -> bool:
	for i in mini(a.size(), b.size()):
		if a[i] != b[i]:
			return a[i] < b[i]
	return false
