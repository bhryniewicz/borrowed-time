# Testy M3: perki z fixture podmieniane w DB.defs[&"perks"] (nie zalezy od data/perks/ Projektanta).
# install() zapamietuje prawdziwe definicje, restore() je przywraca. Zycie z perkami: start_life({"perks": [...]}).
extends RefCounted

const SAND_RESERVE := preload("res://tests/fixtures/perks/sand_reserve.tres")
const CLOCKWORK_HEART := preload("res://tests/fixtures/perks/clockwork_heart.tres")

var _saved: Dictionary = {}


static func make(id: StringName, effects: Array = [], status: StringName = &"implemented") -> PerkDef:
	var d := PerkDef.new()
	d.id = id
	d.name_key = "PERK_%s_NAME" % String(id).to_upper()
	d.desc_key = "PERK_%s_DESC" % String(id).to_upper()
	var fx: Array[Dictionary] = []
	for e: Variant in effects:
		fx.append(e)
	d.effects = fx
	d.status = status
	return d


static func stat(s: String, op: String, v: float) -> Dictionary:
	return {"type": "stat_mod", "stat": s, "op": op, "value": v}


## Zestaw testowy: piasek, tempo, ratunek, slot, pierscien, Clockwork Heart (z .tres) i 3 perki z hookami i minusem
## (hours_fx, flesh_fx, flock_fx).
static func defs() -> Array[PerkDef]:
	var out: Array[PerkDef] = []
	out.append((SAND_RESERVE as PerkDef).duplicate(true))
	out.append(make(&"slow_grains", [stat("sand_rate_mult", "mult", 0.95)]))
	out.append(make(&"borrowed_minute", [{"type": "extra_life_minute_once", "value": 60}]))
	out.append(make(&"deep_reserve", [stat("start_sand", "add", 60)]))
	out.append(make(&"fifth_slot", [stat("slots_start", "add", 1)]))
	out.append(make(&"quartz_seed",
		[{"type": "add_crystal_start", "crystal": "quartz", "count": 1, "machines_only": true}], &"waiting_for_effect"))
	out.append(make(&"longer_queue", [stat("rings_start", "add", 1)]))
	out.append((CLOCKWORK_HEART as PerkDef).duplicate(true))
	out.append(make(&"hours_fx", [
		{"type": "event_hook", "event": "victim_died", "first_per": "machine",
			"effect": {"type": "stop_sand_timed", "duration_s": 15}},
		stat("machine_cycle_mult", "mult", 0.85), stat("start_sand", "add", -60)]))
	out.append(make(&"flesh_fx", [
		{"type": "event_hook", "event": "victim_died", "effect": {"type": "add_souls", "value": 5}},
		{"type": "event_hook", "event": "victim_spared", "effect": {"type": "add_blood", "value": 5}},
		stat("wave_interval_mult", "mult", 0.8), stat("sand_rate_mult", "mult", 1.1)]))
	out.append(make(&"flock_fx", [stat("survivor_chance_mult", "mult", 1.5), stat("rings_start", "add", -1)]))
	out.append(make(&"one_stays", [{"type": "flag_set", "flag": "helper_carryover", "value": true}],
		&"waiting_for_effect"))
	return out


func install() -> void:
	_saved = (DB.defs.get(&"perks", {}) as Dictionary).duplicate()
	var bucket := {}
	for d in defs():
		bucket[d.id] = d
	DB.defs[&"perks"] = bucket


func restore() -> void:
	DB.defs[&"perks"] = _saved
