# Schematy Maszyn (M5, mechaniki/09): drzewko resetowane co zycie. Decyzje autora 21.12.2026: zakupu nie ma, Stol
# kreslarski, cele schematow i oferta demona usuniete. Na starcie zycia gracz ma schematy wszystkich Maszyn tier I
# (zrodlo start) poza rodzinami zamknietymi (machines.locked_families); te otwiera w calosci unlock_family (towar
# Sklepu, zrodlo counter:<id>; stan: Run.families_unlocked); reszte tieru II–III
# odblokowuje tylko bonus automatu (ReelSystem -> grant(id, "reels")) albo debug.
# Schemat tylko odblokowuje Maszyne – kazda sztuka platna kosztem budowy (D15).
# Stany wezla: bought / available (kandydat bonusu: niezdobyty, z poprzednikiem) / locked / legendary_locked.
# Definicje data/schematics/*.tres (pola cost/goal/offerable – martwe od 21.12.2026). Instancja: Run.schematics.
class_name SchematicSystem
extends RefCounted

const STATE_BOUGHT: StringName = &"bought"
const STATE_AVAILABLE: StringName = &"available"
const STATE_LOCKED: StringName = &"locked"
const STATE_LEGENDARY: StringName = &"legendary_locked"
const STATE_UNKNOWN: StringName = &"unknown"
## Stary powod braku krysztalu przy zakupie (zakup usuniety 21.12.2026) – stala zostaje dla botow Analityka.
const WHY_NO_CRYSTAL: StringName = &"no_crystal"
const SOURCE_START: StringName = &"start"
const SOURCE_DEBUG: StringName = &"debug"
## Akcja „obejrzane” (zakladka Maszyn: nowe schematy podswietlone, dopoki gracz ich nie obejrzy).
const ACTION_MARK_SEEN: StringName = &"schematics_mark_seen"
const WHY_NONE_NEW: StringName = &"none_new"
const FAMILIES: Array[StringName] = MachineDef.FAMILIES
## Tiery (stale techniczne ksztaltu drzewka – S1, D4).
const TIER_I := 1
const TIER_II := 2
const TIER_III := 3

var bought: Array[StringName] = []
## id -> life_time_ticks zdobycia.
var bought_at: Dictionary = {}
## id -> zrodlo (start / reels / debug).
var bought_source: Dictionary = {}
## Schematy zdobyte w zyciu (kazda droga poza startem), jeszcze nieobejrzane – kolejnosc zdobycia.
## Zapis zycia bez pola (stary) = pusta lista = wszystko obejrzane.
var new_ids: Array[StringName] = []


func runs_in_pause() -> bool:
	return false


func dispose() -> void:
	pass


## Start zycia (Run.start_floor, przed budowa Maszyny startowej): zdobyte schematy wszystkich Maszyn tier I
## (decyzja autora 21.12.2026; zrodlo start, bez „nowe”) – Maszyna startowa postaci miesci sie w tier I.
func start_life() -> void:
	bought = []
	bought_at = {}
	bought_source = {}
	new_ids = []
	for d in all_defs():
		if d.tier == TIER_I and not d.legendary and not Run.is_family_locked(d.family):
			_grant(d.id, SOURCE_START)
	var start_id := start_machine_id()
	if def_of(start_id) != null and not bought.has(start_id):
		_grant(start_id, SOURCE_START)


## Maszyna (i schemat) startowa biezacej postaci (Run.character; Q-211).
static func start_machine_id() -> StringName:
	return CharacterSystem.start_machine(Run.character)


func tick(_ticks: int = 1) -> void:
	pass


# --- definicje i stan -----------------------------------------------------------------------------------------

static func all_defs() -> Array[SchematicDef]:
	var out: Array[SchematicDef] = []
	for r: Resource in DB.all(&"schematics"):
		if r is SchematicDef:
			out.append(r)
	return out


static func def_of(id: StringName) -> SchematicDef:
	return DB.get_def(&"schematics", id) as SchematicDef


func is_bought(id: StringName) -> bool:
	return bought.has(id)


func prereq_ok(d: SchematicDef) -> bool:
	if d.requires.is_empty():
		return true
	var n := 0
	for r in d.requires:
		if bought.has(r):
			n += 1
	return n >= (d.requires_any if d.requires_any > 0 else d.requires.size())


func state(id: StringName) -> StringName:
	var d := def_of(id)
	if d == null:
		return STATE_UNKNOWN
	if d.legendary:
		return STATE_LEGENDARY
	if bought.has(id):
		return STATE_BOUGHT
	if not prereq_ok(d):
		return STATE_LOCKED
	return STATE_AVAILABLE


## Darmowe odblokowanie (bonus automatu, start zycia, debug, testy). Zdobyty, nieznany albo legendarny -> {}.
func grant(id: StringName, source: StringName) -> Dictionary:
	var d := def_of(id)
	if d == null or d.legendary or bought.has(id):
		return {}
	return _grant(id, source)


## Otwiera zamknieta rodzine: wszystkie jej schematy od razu -> family_unlocked. false = nie byla zamknieta.
func unlock_family(family: StringName, source: StringName) -> bool:
	if not Run.is_family_locked(family):
		return false
	Run.families_unlocked.append(family)
	var ids: Array = []
	for d in all_defs():
		if d.family == family and not grant(d.id, source).is_empty():
			ids.append(String(d.id))
	EventBus.emit(&"family_unlocked", {"family": String(family), "source": String(source), "machines": ids})
	return true


## Rodziny pulapek dla UI (snapshot run.families).
static func families_json() -> Array:
	return FAMILIES.map(func(f: StringName) -> Dictionary:
		return {"id": String(f), "name_key": "FAMILY_%s_NAME" % String(f).to_upper(), "locked": Run.is_family_locked(f),
			"machines": all_defs().filter(func(d: SchematicDef) -> bool: return d.family == f).map(
				func(d: SchematicDef) -> String: return String(d.machine_id))})


## Payload schematic_bought zachowuje dawne pola zakupu (free true, cost {}, crystals [], sand_saved_s 0,
## goal_override "") – zgodnosc dziennika i metryk Analityka.
func _grant(id: StringName, source: StringName) -> Dictionary:
	var d := def_of(id)
	bought.append(id)
	bought_at[id] = Run.life_time_ticks
	bought_source[id] = source
	if source != SOURCE_START and not new_ids.has(id):
		new_ids.append(id)
	if d.machine_id != &"" and not Meta.machines_known.has(d.machine_id):
		Meta.machines_known.append(d.machine_id)
	var payload := {
		"schematic": String(id), "machine": String(d.machine_id), "family": String(d.family), "tier": d.tier,
		"source": String(source), "free": true, "cost": {}, "crystals": [], "sand_saved_s": 0.0,
		"goal_override": "", "life_time_s": DB.balance.ticks_to_s(Run.life_time_ticks), "bought_count": bought.size(),
		"new": new_ids.has(id), "new_count": new_ids.size(),
	}
	EventBus.emit(&"schematic_bought", payload)
	return payload


# --- rozliczenie i odczyt --------------------------------------------------------------------------------

## Podsumowanie zycia (schematy zdobyte poza startem + czas pierwszego tier II / III).
func settle(summary: Dictionary) -> void:
	var list: Array = []
	var at := {}
	var first2 := -1.0
	var first3 := -1.0
	for id in bought:
		var d := def_of(id)
		var s := DB.balance.ticks_to_s(int(bought_at.get(id, 0)))
		if d == null or bought_source.get(id, &"") == SOURCE_START:
			continue
		list.append(String(id))
		at[String(id)] = s
		if d.tier == TIER_II and first2 < 0.0:
			first2 = s
		if d.tier == TIER_III and first3 < 0.0:
			first3 = s
	summary["schematics_bought"] = list
	summary["schematics_bought_at_s"] = at
	summary["tier2_first_at_s"] = first2
	summary["tier3_first_at_s"] = first3


## Wezel dla UI: start = Maszyna startowa postaci (stoi na posadzce od startu); source = zrodlo zdobycia
## (start – wszystkie tier I od 21.12.2026, reels, debug; "" = niezdobyty).
func node_json(d: SchematicDef) -> Dictionary:
	var md := DB.machine(d.machine_id) as MachineDef
	var built := 0
	if Run.machines != null:
		for m in Run.machines.instances:
			if m.def_id == d.machine_id:
				built += 1
	return {
		"id": String(d.id), "machine": String(d.machine_id), "family": String(d.family), "tier": d.tier,
		"state": String(state(d.id)), "legendary": d.legendary,
		"known": d.machine_id != &"" and Meta.machines_known.has(d.machine_id),
		"source": String(bought_source.get(d.id, "")),
		"start": d.id == start_machine_id(), "new": new_ids.has(d.id),
		"built": built, "requires": d.requires.map(func(r: StringName) -> String: return String(r)),
		"requires_any": d.requires_any, "pos": [d.pos.x, d.pos.y], "silhouette_id": String(d.silhouette_id),
		"name_key": md.name_key if md != null else "", "desc_key": md.desc_key if md != null else "",
		"rule_key": md.rule_key if md != null else "", "slot_size": md.slot_size if md != null else 0,
		"series_size": md.series_size if md != null else 0,
		"work_time_s": md.work_time_s if md != null else 0.0,
		"desc_args": TextFmt.args(md.desc_args, md) if md != null else {},
	}


func to_json() -> Dictionary:
	var nodes: Array = []
	for d in all_defs():
		nodes.append(node_json(d))
	return {
		"nodes": nodes, "bought": bought.map(func(b: StringName) -> String: return String(b)),
		"new_count": new_ids.size(), "new_ids": new_ids.map(func(n: StringName) -> String: return String(n)),
	}


# --- nowe schematy (podswietlenie zakladki Maszyn) ----------------------------------------------------------

## Akcja schematics_mark_seen (pelny ksztalt GameAPI): params {} = wszystkie nowe; decide moze dodac
## {ids: [...]} (tylko te). enabled, gdy sa nowe; inaczej why none_new.
func mark_seen_action() -> Dictionary:
	var has := not new_ids.is_empty()
	return {
		"id": ACTION_MARK_SEEN, "kind": &"schematic", "params": {}, "cost": {}, "enabled": has,
		"why_disabled": &"" if has else WHY_NONE_NEW, "label_key": "ACTION_SCHEMATICS_MARK_SEEN",
		"preview": {"new_ids": new_ids.map(func(n: StringName) -> String: return String(n))},
	}


## Oznacza schematy jako obejrzane: ids (Array) – tylko te z listy nowych; null/pusty – wszystkie.
## Zmiana -> schematics_seen {ids, new_count}. Zwraca {ids (oznaczone), new_count}.
func mark_seen(ids: Variant = null) -> Dictionary:
	var done: Array = []
	for n in new_ids.duplicate():
		if ids is Array and not (ids as Array).is_empty() and not (ids as Array).has(String(n)) \
				and not (ids as Array).has(n):
			continue
		new_ids.erase(n)
		done.append(String(n))
	if not done.is_empty():
		EventBus.emit(&"schematics_seen", {"ids": done, "new_count": new_ids.size()})
	return {"ids": done, "new_count": new_ids.size()}
