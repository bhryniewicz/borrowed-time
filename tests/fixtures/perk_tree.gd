# Testy M3: drzewo perkow z fixture podmieniane w DB.defs[&"perks"] (nie zalezy od data/perks/ Projektanta).
# install() zapamietuje prawdziwe definicje, restore() je przywraca. Liczby jak w perki/01 (ROBOCZE).
extends RefCounted

const SAND_RESERVE := preload("res://tests/fixtures/perks/sand_reserve.tres")
const CLOCKWORK_HEART := preload("res://tests/fixtures/perks/clockwork_heart.tres")

var _saved: Dictionary = {}


static func make(id: StringName, branch: StringName, tier: int, cost: int, effects: Array = [],
		requires: Array = [], requires_any: int = 0, status: StringName = &"implemented") -> PerkDef:
	var d := PerkDef.new()
	d.id = id
	d.name_key = "PERK_%s_NAME" % String(id).to_upper()
	d.desc_key = "PERK_%s_DESC" % String(id).to_upper()
	d.branch = branch
	d.tier = tier
	d.base_cost = cost
	var req: Array[StringName] = []
	for r: Variant in requires:
		req.append(StringName(str(r)))
	d.requires = req
	d.requires_any = requires_any
	var fx: Array[Dictionary] = []
	for e: Variant in effects:
		fx.append(e)
	d.effects = fx
	d.status = status
	d.shape = &"circle"
	if status == &"waiting_for_effect":
		d.effect_milestone = "M8"
	return d


static func typed(arr: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for e: Variant in arr:
		out.append(e)
	return out


static func stat(s: String, op: String, v: float) -> Dictionary:
	return {"type": "stat_mod", "stat": s, "op": op, "value": v}


## Drzewo testowe: galaz Klepsydry I–IV, Maszyny I (Fifth Slot), Ofiary I (Longer Queue), zbieg Clockwork Heart
## (z .tres), 3 Pakty (A: Pact of Hours, B: Pact of Flesh, C: cena rings), szczyt (2 z 3 Paktow), perk waiting.
static func defs() -> Array[PerkDef]:
	var out: Array[PerkDef] = []
	out.append((SAND_RESERVE as PerkDef).duplicate(true))
	out.append(make(&"slow_grains", &"hourglass", 2, 8, [stat("sand_rate_mult", "mult", 0.95)], [&"sand_reserve"]))
	out.append(make(&"borrowed_minute", &"hourglass", 3, 16, [{"type": "extra_life_minute_once", "value": 60}],
		[&"slow_grains"]))
	out.append(make(&"deep_reserve", &"hourglass", 4, 24, [stat("start_sand", "add", 60)], [&"borrowed_minute"]))
	out.append(make(&"fifth_slot", &"machines", 1, 5, [stat("slots_start", "add", 1)]))
	out.append(make(&"quartz_seed", &"machines", 3, 16,
		[{"type": "add_crystal_start", "crystal": "quartz", "count": 1, "machines_only": true}], [&"fifth_slot"], 0,
		&"waiting_for_effect"))
	out.append(make(&"longer_queue", &"victims", 1, 4, [stat("rings_start", "add", 1)]))
	out.append((CLOCKWORK_HEART as PerkDef).duplicate(true))
	var hours := make(&"pact_of_hours", &"pact", 0, 60, [
		{"type": "event_hook", "event": "victim_died", "first_per": "machine",
			"effect": {"type": "stop_sand_timed", "duration_s": 15}},
		stat("machine_cycle_mult", "mult", 0.85)], [&"deep_reserve"])
	hours.price_effects = typed([stat("start_sand", "add", -60)])
	out.append(hours)
	var flesh := make(&"pact_of_flesh", &"pact", 0, 60, [
		{"type": "event_hook", "event": "victim_died", "effect": {"type": "add_souls", "value": 5}},
		{"type": "event_hook", "event": "victim_spared", "effect": {"type": "add_blood", "value": 5}},
		stat("wave_interval_mult", "mult", 0.8)], [&"fifth_slot"])
	flesh.price_effects = typed([stat("sand_rate_mult", "mult", 1.1)])
	out.append(flesh)
	var flock := make(&"pact_of_the_flock", &"pact", 0, 60, [stat("survivor_chance_mult", "mult", 1.5)],
		[&"longer_queue"])
	flock.price_effects = typed([stat("rings_start", "add", -1)])
	out.append(flock)
	out.append(make(&"one_more_chance", &"capstone", 0, 80, [{"type": "extra_life_minute_once", "value": 30}],
		[&"pact_of_hours", &"pact_of_flesh", &"pact_of_the_flock"], 2, &"waiting_for_effect"))
	out.append(make(&"one_stays", &"helpers", 4, 24, [{"type": "flag_set", "flag": "helper_carryover", "value": true}],
		[], 0, &"waiting_for_effect"))
	return out


func install() -> void:
	_saved = (DB.defs.get(&"perks", {}) as Dictionary).duplicate()
	var bucket := {}
	for d in defs():
		bucket[d.id] = d
	DB.defs[&"perks"] = bucket


func restore() -> void:
	DB.defs[&"perks"] = _saved
