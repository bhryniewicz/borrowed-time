# Pomocnicy (M6 – P4–P7, D16, D22, Z5, Z6): Kat (executioner) i Spowiednik (confessor), HelperDef w data/helpers/.
# Zrodla: rekrutacja Ocalonego (helpers.recruit_cost_s × stat recruit_cost_mult piasku), najem na Ladzie (efekt
# hire_helper z CounterSystem), perk (Pact of the Flock – start_with_helper), One Stays (Meta.carried_helper).
# Miejsca (feedback 14.11.2026 – decyzja autora): pomocnicy BEZ limitu miejsc – helpers.slots_block false (stat
# helper_slots_start zostaje w rejestrze, blokuje tylko przy slots_block true). Hamulec: cena najmu
# (counter.hire_cost × hire_growth^n) + utrzymanie; najem/rekrutacja klasy wymaga wolnej Maszyny jej rodziny
# (helpers.require_free_machine – wolnych pasujacych Maszyn wiecej niz nieprzypisanych pomocnikow tej klasy), inaczej
# why no_free_machine. Zrodla bez wyboru (Pakt, postac, One Stays, wezel drzewka – Z2) nie blokuja: pomocnik czeka
# nieprzypisany. Z11: hire_free_first – pierwsze N najmow/rekrutacji w zyciu za 0 (free_hires_used).
# Przypisanie: jedna Maszyna = jeden pomocnik, rodzina z HelperDef.families; auto-assign, gdy dokladnie jedna
# pasujaca wolna Maszyna (helpers.auto_assign_single – ROBOCZE).
# Praca (tick, po SurvivorSystem): Maszyna przyjmuje ofiare (idle albo Seria niepelna) → wybor z pierscieni (D205,
# Z03): DOWOLNA zwykla – nie rzadka, nie zarezerwowana przez innego pomocnika, waluta zgodna z rodzina (bez wyboru
# „najlepszej”: najstarsza – arrived_tick, potem nizszy pierscien). Brak → waiting (no_match).
# helpers.fetch_s = 0 (D224, Q50 – pomocnik stoi przy Maszynie): ofiara wchodzi w tym samym ticku, w ktorym
# Maszyna zaczela przyjmowac (helper_fetching {fetch_s: 0} + victim_placed) – bez przestoju. fetch_s > 0
# (--override): fetching fetch_s / stat helper_speed_mult (ofiara zostaje przy pierscieniu – gracz ma
# pierwszenstwo), potem MachineSystem.place_from_ring(.., &"helper") – TA SAMA sciezka co gracz.
# Utrzymanie co upkeep_every_s czasu zycia od pojawienia sie (stoi w pauzie): Kat Krew (brak → UNPAID do
# nastepnego udanego pobrania; praca i premie stoja – helpers.unpaid_blocks_work), Spowiednik piasek (zawsze).
# Q-325 (P-103): waluta souls (--override-def) – Dusze, brak = UNPAID jak przy Krwi.
# Premie w Probie/Wyroku liczy ResolveSystem (active_at(machine)). Specyfikacja: docs/mechaniki/07_pomocnicy.md.
# Instancja: Run.helpers.
class_name HelperSystem
extends RefCounted

const UNASSIGNED: StringName = &"unassigned"
const IDLE: StringName = &"idle"
const FETCHING: StringName = &"fetching"
const WAITING: StringName = &"waiting"
const REASON_NO_MATCH: StringName = &"no_match"
const REASON_UNPAID: StringName = &"unpaid"
## M9: Ostatnie Kajdany Bunt.
const REASON_MUTINY: StringName = &"mutiny"
const ORIGIN_RECRUIT: StringName = &"recruit"
const ORIGIN_HIRE: StringName = &"hire"
const ORIGIN_PERK: StringName = &"perk"
const ORIGIN_CARRY: StringName = &"carry"
## M11 (D22, D22b): pomocnik z plusa postaci (Zegarmistrz – Kat przy Maszynie startowej od 0:00).
const ORIGIN_CHARACTER: StringName = &"character"
const PLACED_BY_HELPER: StringName = &"helper"
const CLASSES: Array[StringName] = [&"executioner", &"confessor"]
const CLASS_CHOICE: StringName = &"choice"
const WHY_HELPERS_FULL: StringName = &"helpers_full"
## Feedback 14.11.2026: najem/rekrutacja bez wolnej Maszyny rodziny klasy.
const WHY_NO_FREE_MACHINE: StringName = &"no_free_machine"
const WHY_NO_SAND: StringName = &"no_sand"
const WHY_WRONG_FAMILY: StringName = &"wrong_family"
const WHY_MACHINE_TAKEN: StringName = &"machine_taken"
const WHY_SAME_MACHINE: StringName = &"same_machine"
const WHY_UNASSIGNED: StringName = &"unassigned"
const WHY_NO_MACHINE: StringName = &"no_machine"
const FAIL_TAKEN: StringName = &"taken"
const FAIL_BUSY: StringName = &"machine_busy"
const SOURCE_UPKEEP: StringName = &"upkeep"
const SOURCE_RECRUIT: StringName = &"recruit"


## Pomocnik w zyciu.
class HelperInst:
	extends RefCounted
	var id: int = 0
	var def_id: StringName = &""
	var machine: int = -1
	var state: StringName = &"unassigned"
	var reason: StringName = &""
	var unpaid: bool = false
	var fetch_victim: int = -1
	var fetch_left_ticks: int = 0
	var fetch_total_ticks: int = 0
	var origin: StringName = &"recruit"
	var upkeep_left_ticks: int = 0
	var placed: int = 0
	var alive_ticks: int = 0
	var waiting_ticks: int = 0


var effects: EffectSystem
var list: Array[HelperInst] = []
var next_id: int = 1
## Metryki zycia (podsumowanie): najwiecej pomocnikow, polozone ofiary, utrzymanie, UNPAID, najmy/rekrutacje.
var max_count: int = 0
var placed_total: int = 0
var upkeep_blood: int = 0
## Q-325: utrzymanie zaplacone w Duszach (upkeep_currency souls).
var upkeep_souls: int = 0
var upkeep_sand_ticks: int = 0
var unpaid_ticks: int = 0
var hires: int = 0
var recruits: int = 0
## Z11: darmowe najmy/rekrutacje zuzyte w zyciu (stat hire_free_first).
var free_hires_used: int = 0
## Pomocnicy usunieci w zyciu (zwolnieni) – ich czasy dla helper_waiting_share.
var _gone_waiting_ticks: int = 0
var _gone_alive_ticks: int = 0


func _init(effect_system: EffectSystem) -> void:
	effects = effect_system


func runs_in_pause() -> bool:
	return false


func dispose() -> void:
	pass


static func def_of(cls: StringName) -> HelperDef:
	return DB.helper(cls) as HelperDef


# --- miejsca, koszt -----------------------------------------------------------------------------------------------

func slots() -> int:
	return maxi(0, int(effects.stat(&"helper_slots_start")))


## Limit miejsc dziala tylko przy helpers.slots_block (feedback 14.11.2026: domyslnie bez limitu).
func can_add() -> bool:
	if not bool(DB.balance.get_value("helpers.slots_block", false)):
		return true
	return list.size() < slots()


## {ok, why} dla najmu/rekrutacji klasy wybranej przez gracza: helpers_full (tylko slots_block), no_free_machine.
func can_add_class(cls: StringName) -> Dictionary:
	if not can_add():
		return _no(WHY_HELPERS_FULL)
	if bool(DB.balance.get_value("helpers.require_free_machine", false)) and def_of(cls) != null:
		var waiting := list.filter(func(h: HelperInst) -> bool: return h.def_id == cls and h.machine < 0).size()
		if free_machines_for(cls).size() <= waiting:
			return _no(WHY_NO_FREE_MACHINE)
	return _ok()


## Z11: darmowe najmy/rekrutacje pozostale w zyciu (stat hire_free_first).
func free_hires_left() -> int:
	return maxi(0, int(effects.stat(&"hire_free_first")) - free_hires_used)


## Z11: zuzywa darmowy najem (wolane przy najmie z Lady za 0 i rekrutacji).
func use_free_hire() -> void:
	free_hires_used += 1


## Koszt rekrutacji w sekundach piasku (0 = FREE w UI – D89; Z11 – darmowy pierwszy najem).
func recruit_cost_s() -> float:
	if free_hires_left() > 0:
		return 0.0
	return maxf(0.0, float(DB.balance.get_value("helpers.recruit_cost_s", 0.0)) * effects.stat(&"recruit_cost_mult"))


## {ok, why}: miejsce pomocnika (cls – klasa: wolna Maszyna) i piasek na rekrutacje.
func can_recruit(cls: StringName = &"") -> Dictionary:
	var ca := can_add_class(cls) if cls != &"" else (_ok() if can_add() else _no(WHY_HELPERS_FULL))
	if not bool(ca["ok"]):
		return ca
	if Run.sand_ticks < DB.balance.s_to_ticks(recruit_cost_s()):
		return _no(WHY_NO_SAND)
	return _ok()


# --- dodawanie ----------------------------------------------------------------------------------------------------

## Nowy pomocnik (sprawdz can_add wczesniej) -> helper_added. Bez przypisania (try_auto_assign osobno).
func add(cls: StringName, origin: StringName) -> HelperInst:
	var def := def_of(cls)
	if def == null:
		push_error("HelperSystem.add: nieznana klasa '%s'" % cls)
		return null
	var h := HelperInst.new()
	h.id = next_id
	next_id += 1
	h.def_id = cls
	h.origin = origin
	h.upkeep_left_ticks = _upkeep_ticks(def)
	list.append(h)
	max_count = maxi(max_count, list.size())
	EventBus.emit(&"helper_added", {
		"helper": h.id, "class": String(cls), "origin": String(origin), "helpers": list.size(), "slots": slots(),
	})
	return h


## Rekrutacja Ocalonego (akcje survivor_recruit / choir_recruit): −piasek, pomocnik, auto-assign.
## machine >= 0 – Maszyna wskazana przez gracza (gdy pasuje). Zwraca {helper, survivor, cost_s, machine}.
## M7: free = true – Rozaniec (bez piasku; helper_recruited {free: true}).
func recruit(survivor_id: int, from_choir: bool, cls: StringName, machine: int = -1, free: bool = false) -> Dictionary:
	var where := SurvivorSystem.AT_CHOIR
	var s0 := Run.survivors.choir_member(survivor_id) if from_choir else Run.survivors.pending(survivor_id)
	if s0 != null:
		where = s0.state
	var cost := 0.0 if free else recruit_cost_s()
	if not free and free_hires_left() > 0:
		use_free_hire()
	if cost > 0.0:
		Hourglass.remove_sand(DB.balance.s_to_ticks(cost), SOURCE_RECRUIT)
	var s := Run.survivors.take_for_recruit(survivor_id, from_choir, cls)
	var h := add(cls, ORIGIN_RECRUIT)
	recruits += 1
	EventBus.emit(&"helper_recruited", {
		"helper": h.id, "class": String(cls), "source": String(where), "survivor": s.id if s != null else -1,
		"cost_s": cost, "free": free,
	})
	try_auto_assign(h, machine)
	return {"helper": h.id, "survivor": s.id if s != null else -1, "cost_s": cost, "machine": h.machine}


## Najem z Lady (efekt hire_helper – CounterSystem zaplacil i sprawdzil can_add_class) albo z wezla drzewka (Z2 –
## bez ceny; pomocnik moze czekac nieprzypisany). false = nieznana klasa / limit miejsc (slots_block).
func hire(cls: StringName, price: int = 0, currency: StringName = &"", machine: int = -1) -> bool:
	if not can_add() or def_of(cls) == null:
		return false
	var h := add(cls, ORIGIN_HIRE)
	hires += 1
	EventBus.emit(&"helper_hired", {
		"helper": h.id, "class": String(cls), "price": price, "currency": String(currency), "hires": hires,
	})
	try_auto_assign(h, machine)
	return true


## Start zycia (Run.start_floor, po Maszynie startowej): Pact of the Flock (efekty start_with_helper – klasa
## wybrana w Meta.perk_choices albo wg rodziny Maszyny startowej, przy niej), potem One Stays (Meta.carried_helper,
## bez Maszyny – mechaniki/06 §3; zuzywany).
## M11: efekt postaci (zrodlo character:<id>, nakladany przed perkami – pierwszy na liscie) daje pomocnika
## origin character, przypisanego do Maszyny startowej (pierwsza instancja), gdy pasuje rodzina (D22b).
func start_life() -> void:
	for e: Dictionary in effects.start_helpers:
		if not can_add():
			break
		var cls := _start_class(StringName(str(e.get("class", ""))), StringName(str(e.get("perk", ""))))
		if def_of(cls) == null:
			continue
		var from_character := str(e.get("source", "")).begins_with(CharacterSystem.SOURCE_PREFIX)
		var h := add(cls, ORIGIN_CHARACTER if from_character else ORIGIN_PERK)
		var start_m := Run.machines.instances[0].id if from_character and Run.machines != null \
			and not Run.machines.instances.is_empty() else -1
		try_auto_assign(h, start_m)
	var carried := Meta.carried_helper
	Meta.carried_helper = &""
	if carried != &"" and effects.has_flag(&"helper_carryover") and can_add() and def_of(carried) != null:
		add(carried, ORIGIN_CARRY)


func _start_class(cls: StringName, perk: StringName) -> StringName:
	if CLASSES.has(cls):
		return cls
	var chosen := StringName(str(Meta.perk_choices.get(String(perk), "")))
	if CLASSES.has(chosen):
		return chosen
	var fam := &""
	if Run.machines != null and not Run.machines.instances.is_empty():
		fam = Run.machines.instances[0].family
	var by_family: Variant = DB.balance.get_value("helpers.flock_class_by_family", {})
	return StringName(str((by_family as Dictionary).get(String(fam), CLASSES[0]))) if by_family is Dictionary \
		else CLASSES[0]


# --- przypisanie --------------------------------------------------------------------------------------------------

func get_helper(id: int) -> HelperInst:
	for h in list:
		if h.id == id:
			return h
	return null


## Pomocnik przy Maszynie (null = brak).
func for_machine(machine: int) -> HelperInst:
	for h in list:
		if h.machine == machine:
			return h
	return null


## Pomocnik przy Maszynie, ktory daje premie (przypisany, nie UNPAID przy helpers.unpaid_blocks_work).
func active_at(machine: int) -> HelperInst:
	var h := for_machine(machine)
	if h == null or (h.unpaid and bool(DB.balance.get_value("helpers.unpaid_blocks_work", true))):
		return null
	return h


func can_assign(h: HelperInst, machine: int) -> Dictionary:
	if h == null:
		return _no(WHY_NO_MACHINE)
	var m := Run.machines.get_inst(machine) if Run.machines != null else null
	if m == null:
		return _no(WHY_NO_MACHINE)
	if h.machine == machine:
		return _no(WHY_SAME_MACHINE)
	if not def_of(h.def_id).fits_family(m.family):
		return _no(WHY_WRONG_FAMILY)
	if for_machine(machine) != null:
		return _no(WHY_MACHINE_TAKEN)
	return _ok()


## Maszyny, przy ktorych pomocnik moze stanac (pasujaca rodzina, bez pomocnika).
func free_machines_for(cls: StringName) -> Array[int]:
	var out: Array[int] = []
	var def := def_of(cls)
	if Run.machines == null or def == null:
		return out
	for m in Run.machines.instances:
		if def.fits_family(m.family) and for_machine(m.id) == null:
			out.append(m.id)
	return out


## Wskazana Maszyna (gdy pasuje) albo – przy helpers.auto_assign_single – jedyna pasujaca wolna.
func try_auto_assign(h: HelperInst, preferred: int) -> void:
	if h == null:
		return
	if preferred >= 0 and bool(can_assign(h, preferred)["ok"]):
		assign(h, preferred, false)
		return
	if not bool(DB.balance.get_value("helpers.auto_assign_single", false)):
		return
	var free := free_machines_for(h.def_id)
	if free.size() == 1:
		assign(h, free[0], true)


func assign(h: HelperInst, machine: int, auto: bool) -> void:
	_cancel_fetch(h)
	h.machine = machine
	var m := Run.machines.get_inst(machine)
	_set_state(h, IDLE, &"")
	EventBus.emit(&"helper_assigned", {
		"helper": h.id, "class": String(h.def_id), "machine": machine, "def": String(m.def_id),
		"family": String(m.family), "auto": auto,
	})


func unassign(h: HelperInst, reason: StringName) -> void:
	var old := h.machine
	_cancel_fetch(h)
	h.machine = -1
	_set_state(h, UNASSIGNED, &"")
	EventBus.emit(&"helper_unassigned", {
		"helper": h.id, "class": String(h.def_id), "machine": old, "reason": String(reason),
	})


func dismiss(h: HelperInst) -> void:
	var old := h.machine
	list.erase(h)
	_gone_waiting_ticks += h.waiting_ticks
	_gone_alive_ticks += h.alive_ticks
	EventBus.emit(&"helper_dismissed", {"helper": h.id, "class": String(h.def_id), "machine": old})


# --- praca --------------------------------------------------------------------------------------------------------

func tick(_ticks: int = 1) -> void:
	for h in list.duplicate():
		if not Run.is_alive:
			return
		h.alive_ticks += 1
		# M9: Bunt (helpers_disabled) – pomocnicy stoja WAITING, utrzymanie niepobierane (licznik stoi).
		if effects.has_flag(&"helpers_disabled"):
			_cancel_fetch(h)
			_set_state(h, WAITING, REASON_MUTINY)
			h.waiting_ticks += 1
			continue
		h.upkeep_left_ticks -= 1
		if h.upkeep_left_ticks <= 0:
			_pay_upkeep(h)
		if h.unpaid:
			unpaid_ticks += 1
		_work(h)
		if h.state == WAITING:
			h.waiting_ticks += 1


func _work(h: HelperInst) -> void:
	if h.machine < 0:
		_set_state(h, UNASSIGNED, &"")
		return
	var m := Run.machines.get_inst(h.machine)
	if m == null:
		unassign(h, &"dismantled")
		return
	if h.unpaid and bool(DB.balance.get_value("helpers.unpaid_blocks_work", true)):
		_cancel_fetch(h)
		_set_state(h, WAITING, REASON_UNPAID)
		return
	if h.state == FETCHING:
		h.fetch_left_ticks -= 1
		if h.fetch_left_ticks > 0:
			return
		_arrive(h, m)
		return
	if not accepts(m):
		_set_state(h, IDLE, &"")
		return
	var v := pick_victim(h, m)
	if v == null:
		_set_state(h, WAITING, REASON_NO_MATCH)
		return
	h.fetch_victim = v.id
	h.fetch_total_ticks = fetch_ticks(h.def_id)
	h.fetch_left_ticks = h.fetch_total_ticks
	EventBus.emit(&"helper_fetching", {
		"helper": h.id, "class": String(h.def_id), "machine": m.id, "victim": v.id, "ring": Run.chute.ring_of(v.id),
		"fetch_s": DB.balance.ticks_to_s(h.fetch_total_ticks),
	})
	if h.fetch_total_ticks <= 0:
		# D205 / D224: pomocnik stoi przy Maszynie – ofiara wchodzi od razu, Maszyna rusza w tym ticku.
		_arrive(h, m)
		return
	_set_state(h, FETCHING, &"")


## Czas przyprowadzenia w tickach: helpers.fetch_s / helper_speed_mult (0 = od razu – D205, D224).
func fetch_ticks(cls: StringName) -> int:
	var def := def_of(cls)
	var s := def.num(&"fetch_s") / maxf(0.01, speed_mult(cls)) if def != null else 0.0
	return maxi(0, DB.balance.s_to_ticks(s)) if s > 0.0 else 0


## Tempo przyprowadzenia (tylko przy fetch_s > 0 z --override): stat helper_speed_mult – dzwignia techniczna,
## zawartosc jej nie uzywa (D224: szybkosc pomocnika = helper_machine_speed_mult, MachineSystem.speed).
func speed_mult(_cls: StringName) -> float:
	return effects.stat(&"helper_speed_mult")


## Maszyna przyjmuje ofiare: idle albo occupied z wolnym miejscem Serii.
static func accepts(m: MachineSystem.MachineInst) -> bool:
	return (m.state == MachineSystem.IDLE or m.state == MachineSystem.OCCUPIED) and m.victims.size() < m.series_size


## Wybor ofiary (mechaniki/07 §2.4, D205): dowolna zwykla – nie rzadka, nie zarezerwowana przez innego pomocnika,
## waluta zgodna z rodzina Maszyny (Wyrok nie bierze ofiar tylko-Dusze, Pokuta tylko-Krew). Bez wyboru najlepszej:
## najstarsza (arrived_tick), przy remisie nizszy pierscien. null = brak.
func pick_victim(h: HelperInst, m: MachineSystem.MachineInst) -> VictimSystem.VictimInst:
	var reserved := {}
	for o in list:
		if o != h and o.state == FETCHING:
			reserved[o.fetch_victim] = true
	var best: VictimSystem.VictimInst = null
	for x: Variant in Run.chute.waiting():
		var v := x as VictimSystem.VictimInst
		if v.is_rare or reserved.has(v.id):
			continue
		if (m.family == &"verdict" and v.only == &"souls") or (m.family == &"penance" and v.only == &"blood"):
			continue
		if best == null or v.arrived_tick < best.arrived_tick:
			best = v
	return best


## Koniec drogi: ofiara nadal przy pierscieniu i Maszyna przyjmuje → ta sama sciezka co gracz (by: helper).
func _arrive(h: HelperInst, m: MachineSystem.MachineInst) -> void:
	var vid := h.fetch_victim
	h.fetch_victim = -1
	var v := Run.chute.victim_at_ring(vid)
	var fail := &""
	if v == null:
		fail = FAIL_TAKEN
	elif not accepts(m):
		fail = FAIL_BUSY
	if fail != &"":
		EventBus.emit(&"helper_fetch_failed", {
			"helper": h.id, "class": String(h.def_id), "machine": m.id, "victim": vid, "reason": String(fail),
		})
		_set_state(h, IDLE, &"")
		return
	Run.machines.place_from_ring(m, vid, PLACED_BY_HELPER, h.id)
	h.placed += 1
	placed_total += 1
	_set_state(h, IDLE, &"")


func _cancel_fetch(h: HelperInst) -> void:
	h.fetch_victim = -1
	h.fetch_left_ticks = 0


func _set_state(h: HelperInst, s: StringName, reason: StringName) -> void:
	if h.state == s and h.reason == reason:
		return
	var prev := h.state
	h.state = s
	h.reason = reason
	EventBus.emit(&"helper_state_changed", {
		"helper": h.id, "class": String(h.def_id), "machine": h.machine, "state": String(s), "prev": String(prev),
		"reason": String(reason),
	})
	if s == WAITING:
		EventBus.emit(&"helper_waiting", {
			"helper": h.id, "class": String(h.def_id), "machine": h.machine, "reason": String(reason),
		})


# --- utrzymanie ---------------------------------------------------------------------------------------------------

func _upkeep_ticks(def: HelperDef) -> int:
	return maxi(1, DB.balance.s_to_ticks(def.num(&"upkeep_every_s")))


## Utrzymanie z danych × stat helper_upkeep_mult_<klasa> (M9 – Kajdany Gluchy Kat / Slepy Spowiednik, P-059 A).
func upkeep_amount(def: HelperDef) -> float:
	var stat := StringName("helper_upkeep_mult_%s" % def.id)
	var mult := effects.stat(stat) if effects != null and effects.has_stat(stat) else 1.0
	return def.num(&"upkeep_amount") * mult


func _pay_upkeep(h: HelperInst) -> void:
	var def := def_of(h.def_id)
	h.upkeep_left_ticks = _upkeep_ticks(def)
	var amount := upkeep_amount(def)
	if amount <= 0.0:
		return
	var paid := true
	if def.upkeep_currency == &"blood":
		var n := roundi(amount)
		paid = Run.spend(&"blood", n, SOURCE_UPKEEP)
		if paid:
			upkeep_blood += n
		h.unpaid = not paid
	elif def.upkeep_currency == &"souls":
		# Q-325 (P-103, przelacznik Analityka): utrzymanie w Duszach – brak Dusz = UNPAID jak przy Krwi.
		var ns := roundi(amount)
		paid = Run.spend(&"souls", ns, SOURCE_UPKEEP)
		if paid:
			upkeep_souls += ns
		h.unpaid = not paid
	else:
		upkeep_sand_ticks += Hourglass.remove_sand(DB.balance.s_to_ticks(amount), SOURCE_UPKEEP)
	EventBus.emit(&"helper_upkeep", {
		"helper": h.id, "class": String(h.def_id), "currency": String(def.upkeep_currency), "amount": amount,
		"paid": paid, "unpaid": h.unpaid,
	})


# --- stan ---------------------------------------------------------------------------------------------------------

## Pola podsumowania (API.md §4.5 M6) + One Stays: opcje i domyslny wybor (najstarszy pomocnik – ROBOCZE).
func settle(summary: Dictionary) -> void:
	var classes: Array = []
	var waiting := _gone_waiting_ticks
	var alive := _gone_alive_ticks
	for h in list:
		classes.append(String(h.def_id))
		waiting += h.waiting_ticks
		alive += h.alive_ticks
	summary["helpers_end"] = classes
	summary["helpers_max"] = max_count
	summary["helpers_placed"] = placed_total
	var placed_all := Run.machines.placed_total if Run.machines != null else 0
	summary["automation_share"] = float(placed_total) / float(placed_all) if placed_all > 0 else 0.0
	summary["upkeep_blood"] = upkeep_blood
	if upkeep_souls > 0:
		summary["upkeep_souls"] = upkeep_souls
	summary["upkeep_sand_s"] = DB.balance.ticks_to_s(upkeep_sand_ticks)
	summary["unpaid_s"] = DB.balance.ticks_to_s(unpaid_ticks)
	summary["helper_waiting_s"] = DB.balance.ticks_to_s(waiting)
	summary["helper_alive_s"] = DB.balance.ticks_to_s(alive)
	summary["hires"] = hires
	summary["recruits"] = recruits
	var carry := effects.has_flag(&"helper_carryover") and not classes.is_empty()
	var options: Array = []
	for c: String in classes:
		if not options.has(c):
			options.append(c)
	summary["carry_choice_needed"] = carry
	summary["carry_options"] = options if carry else []
	summary["carried"] = classes[0] if carry else ""
	Meta.carried_helper = StringName(classes[0]) if carry else &""


func helper_json(h: HelperInst) -> Dictionary:
	var def := def_of(h.def_id)
	var m := Run.machines.get_inst(h.machine) if Run.machines != null and h.machine >= 0 else null
	return {
		"id": h.id, "class": String(h.def_id), "machine": h.machine, "def": String(m.def_id) if m != null else "",
		"state": String(h.state), "reason": String(h.reason), "unpaid": h.unpaid, "fetch_victim": h.fetch_victim,
		"fetch_left_s": DB.balance.ticks_to_s(maxi(0, h.fetch_left_ticks)),
		"fetch_s": DB.balance.ticks_to_s(h.fetch_total_ticks), "origin": String(h.origin), "placed": h.placed,
		"upkeep": {
			"currency": String(def.upkeep_currency), "amount": upkeep_amount(def),
			"every_s": def.num(&"upkeep_every_s"), "next_s": DB.balance.ticks_to_s(maxi(0, h.upkeep_left_ticks)),
		},
		"trial_pts": def.trial_pts(), "blood_bonus_pct": maxf(0.0, def.num(&"loot_mult_blood", 1.0) - 1.0),
		"trophy_pts": def.num(&"trophy_pts"), "families": def.families.map(func(f: StringName) -> String:
			return String(f)),
		"name_key": def.name_key, "icon_id": String(def.icon_id), "art_id": String(def.art_id),
	}


## Snapshot run.helpers (API.md §4.1 M6).
func to_json() -> Dictionary:
	var hire := {}
	var classes := {}
	for cls in CLASSES:
		var def := def_of(cls)
		hire[String(cls)] = Run.counter.price(def.hire_item) if def != null and Run.counter != null else -1
		if def != null:
			classes[String(cls)] = {
				"families": def.families.map(func(f: StringName) -> String: return String(f)),
				"hire_item": String(def.hire_item),
			}
	return {
		"list": list.map(func(h: HelperInst) -> Dictionary: return helper_json(h)), "count": list.size(),
		"slots": slots(), "recruit_cost_s": recruit_cost_s(), "hire": hire, "hires": hires, "classes": classes,
	}


static func _ok() -> Dictionary:
	return {"ok": true, "why": &""}


static func _no(why: StringName) -> Dictionary:
	return {"ok": false, "why": why}
