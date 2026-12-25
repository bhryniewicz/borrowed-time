# Pomocnicy (M6 – P4–P7): Kat (executioner) i Spowiednik (confessor), HelperDef w data/helpers/.
# Decyzja autora 25.12.2026: ODLOZENI – helpers.enabled false = nikt nie dochodzi (can_add), system i dane czekaja.
# Przynoszenie ofiar do Maszyn usuniete 26.12.2026 (Maszyny to pulapki); pomocnik przy Maszynie daje tylko tempo
# (stat helper_machine_speed_mult, MachineSystem.speed).
# Zrodla: Ocalony z automatu (reels_survivor_pick, darmowo), efekt hire_helper, perk (Third Hand –
# start_with_helper), postac, One Stays (Meta.carried_helper).
# Miejsca: bez limitu – helpers.slots_block false (stat helper_slots_start blokuje tylko przy true). Hamulec:
# utrzymanie; rekrutacja klasy wymaga wolnej Maszyny jej rodziny (helpers.require_free_machine – wolnych pasujacych
# Maszyn wiecej niz nieprzypisanych pomocnikow tej klasy), inaczej why no_free_machine. Zrodla bez wyboru (perk,
# postac, One Stays, efekt hire_helper) nie blokuja: pomocnik czeka nieprzypisany.
# Przypisanie: jedna Maszyna = jeden pomocnik, rodzina z HelperDef.families; auto-assign, gdy dokladnie jedna
# pasujaca wolna Maszyna (helpers.auto_assign_single – ROBOCZE).
# Utrzymanie co upkeep_every_s czasu zycia od pojawienia sie (stoi w pauzie): Kat Krew (brak → UNPAID do
# nastepnego udanego pobrania; premie stoja – helpers.unpaid_blocks_work), Spowiednik piasek (zawsze).
# Q-325 (P-103): waluta souls (--override-def) – Dusze, brak = UNPAID jak przy Krwi.
# Instancja: Run.helpers.
class_name HelperSystem
extends RefCounted

const UNASSIGNED: StringName = &"unassigned"
const IDLE: StringName = &"idle"
const REASON_UNPAID: StringName = &"unpaid"
## M9: Ostatnie Kajdany Bunt.
const REASON_MUTINY: StringName = &"mutiny"
const ORIGIN_RECRUIT: StringName = &"recruit"
const ORIGIN_HIRE: StringName = &"hire"
const ORIGIN_PERK: StringName = &"perk"
const ORIGIN_CARRY: StringName = &"carry"
## M11 (D22, D22b): pomocnik z plusa postaci (Zegarmistrz – Kat przy Maszynie startowej od 0:00).
const ORIGIN_CHARACTER: StringName = &"character"
const CLASSES: Array[StringName] = [&"executioner", &"confessor"]
const WHY_HELPERS_FULL: StringName = &"helpers_full"
## Feedback 14.11.2026: najem/rekrutacja bez wolnej Maszyny rodziny klasy.
const WHY_NO_FREE_MACHINE: StringName = &"no_free_machine"
const WHY_WRONG_FAMILY: StringName = &"wrong_family"
const WHY_MACHINE_TAKEN: StringName = &"machine_taken"
const WHY_SAME_MACHINE: StringName = &"same_machine"
const WHY_UNASSIGNED: StringName = &"unassigned"
const WHY_NO_MACHINE: StringName = &"no_machine"
const SOURCE_UPKEEP: StringName = &"upkeep"


## Pomocnik w zyciu.
class HelperInst:
	extends RefCounted
	var id: int = 0
	var def_id: StringName = &""
	var machine: int = -1
	var state: StringName = &"unassigned"
	var reason: StringName = &""
	var unpaid: bool = false
	var origin: StringName = &"recruit"
	var upkeep_left_ticks: int = 0
	var alive_ticks: int = 0


var effects: EffectSystem
var list: Array[HelperInst] = []
var next_id: int = 1
## Metryki zycia (podsumowanie): najwiecej pomocnikow, utrzymanie, UNPAID, najmy/rekrutacje.
var max_count: int = 0
var upkeep_blood: int = 0
## Q-325: utrzymanie zaplacone w Duszach (upkeep_currency souls).
var upkeep_souls: int = 0
var upkeep_sand_ticks: int = 0
var unpaid_ticks: int = 0
var hires: int = 0
var recruits: int = 0
## Pomocnicy usunieci w zyciu (zwolnieni) – ich czas zycia dla helper_alive_s.
var _gone_alive_ticks: int = 0


func _init(effect_system: EffectSystem) -> void:
	effects = effect_system


func runs_in_pause() -> bool:
	return false


func dispose() -> void:
	pass


static func def_of(cls: StringName) -> HelperDef:
	return DB.helper(cls) as HelperDef


# --- miejsca -----------------------------------------------------------------------------------------------

func slots() -> int:
	return maxi(0, int(effects.stat(&"helper_slots_start")))


## Pomocnicy wlaczeni (helpers.enabled) i jest miejsce (limit tylko przy helpers.slots_block).
func can_add() -> bool:
	if not bool(DB.balance.get_value("helpers.enabled", false)):
		return false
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


## Rekrutacja Ocalonego z automatu (reels_survivor_pick) – darmowa: pomocnik + auto-assign -> helper_recruited.
## Zwraca {helper, survivor, machine}.
func recruit(s: SurvivorSystem.SurvivorInst, cls: StringName) -> Dictionary:
	Run.survivors.recruited(s, cls)
	var h := add(cls, ORIGIN_RECRUIT)
	recruits += 1
	EventBus.emit(&"helper_recruited", {
		"helper": h.id, "class": String(cls), "source": String(SurvivorSystem.AT_REELS), "survivor": s.id,
		"cost_s": 0.0, "free": true,
	})
	try_auto_assign(h, -1)
	return {"helper": h.id, "survivor": s.id, "machine": h.machine}


## Pomocnik z efektu hire_helper (bez ceny; pomocnik moze czekac nieprzypisany).
## false = nieznana klasa / limit miejsc (slots_block).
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


## Start zycia (Run.start_floor, po Maszynie startowej): perki i postac (efekty start_with_helper – klasa
## z danych), potem One Stays (Meta.carried_helper,
## bez Maszyny – mechaniki/06 §3; zuzywany).
## M11: efekt postaci (zrodlo character:<id>, nakladany przed perkami – pierwszy na liscie) daje pomocnika
## origin character, przypisanego do Maszyny startowej (pierwsza instancja), gdy pasuje rodzina (D22b).
func start_life() -> void:
	for e: Dictionary in effects.start_helpers:
		if not can_add():
			break
		var cls := StringName(str(e.get("class", "")))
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
	h.machine = machine
	var m := Run.machines.get_inst(machine)
	_set_state(h, IDLE, &"")
	EventBus.emit(&"helper_assigned", {
		"helper": h.id, "class": String(h.def_id), "machine": machine, "def": String(m.def_id),
		"family": String(m.family), "auto": auto,
	})


func unassign(h: HelperInst, reason: StringName) -> void:
	var old := h.machine
	h.machine = -1
	_set_state(h, UNASSIGNED, &"")
	EventBus.emit(&"helper_unassigned", {
		"helper": h.id, "class": String(h.def_id), "machine": old, "reason": String(reason),
	})


func dismiss(h: HelperInst) -> void:
	var old := h.machine
	list.erase(h)
	_gone_alive_ticks += h.alive_ticks
	EventBus.emit(&"helper_dismissed", {"helper": h.id, "class": String(h.def_id), "machine": old})


# --- praca --------------------------------------------------------------------------------------------------------

func tick(_ticks: int = 1) -> void:
	for h in list.duplicate():
		if not Run.is_alive:
			return
		h.alive_ticks += 1
		# M9: Bunt (helpers_disabled) – pomocnicy stoja (idle, reason mutiny), utrzymanie niepobierane (licznik stoi).
		if effects.has_flag(&"helpers_disabled"):
			_set_state(h, IDLE, REASON_MUTINY)
			continue
		h.upkeep_left_ticks -= 1
		if h.upkeep_left_ticks <= 0:
			_pay_upkeep(h)
		if h.unpaid:
			unpaid_ticks += 1
		_work(h)


func _work(h: HelperInst) -> void:
	if h.machine < 0:
		_set_state(h, UNASSIGNED, &"")
		return
	var m := Run.machines.get_inst(h.machine)
	if m == null:
		unassign(h, &"dismantled")
		return
	var stopped := h.unpaid and bool(DB.balance.get_value("helpers.unpaid_blocks_work", true))
	_set_state(h, IDLE, REASON_UNPAID if stopped else &"")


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
	var alive := _gone_alive_ticks
	for h in list:
		classes.append(String(h.def_id))
		alive += h.alive_ticks
	summary["helpers_end"] = classes
	summary["helpers_max"] = max_count
	summary["upkeep_blood"] = upkeep_blood
	if upkeep_souls > 0:
		summary["upkeep_souls"] = upkeep_souls
	summary["upkeep_sand_s"] = DB.balance.ticks_to_s(upkeep_sand_ticks)
	summary["unpaid_s"] = DB.balance.ticks_to_s(unpaid_ticks)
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
		"state": String(h.state), "reason": String(h.reason), "unpaid": h.unpaid, "origin": String(h.origin),
		"upkeep": {
			"currency": String(def.upkeep_currency), "amount": upkeep_amount(def),
			"every_s": def.num(&"upkeep_every_s"), "next_s": DB.balance.ticks_to_s(maxi(0, h.upkeep_left_ticks)),
		},
		"families": def.families.map(func(f: StringName) -> String:
			return String(f)),
		"name_key": def.name_key, "icon_id": String(def.icon_id), "art_id": String(def.art_id),
	}


## Snapshot run.helpers (API.md §4.1 M6).
func to_json() -> Dictionary:
	var classes := {}
	for cls in CLASSES:
		var def := def_of(cls)
		if def != null:
			classes[String(cls)] = {
				"families": def.families.map(func(f: StringName) -> String: return String(f)),
			}
	return {
		"list": list.map(func(h: HelperInst) -> Dictionary: return helper_json(h)), "count": list.size(),
		"slots": slots(), "hires": hires, "classes": classes,
	}


static func _ok() -> Dictionary:
	return {"ok": true, "why": &""}


static func _no(why: StringName) -> Dictionary:
	return {"ok": false, "why": why}
