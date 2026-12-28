# Blokada perka do odwolania (Rozporzadzenie block_perk): zdejmuje z EffectSystem wszystko ze zrodla perk:<id> i oddaje
# jako schowek (typy do zapisu zycia), a restore() wklada to z powrotem w tym samym stanie – zuzyte ladunki, hooki
# i ratunki zostaja zuzyte (ponowne apply_perk dawaloby je drugi raz). Efekty jednorazowe perka (krysztal, czas) nie
# maja wpisu, wiec perka tylko z takimi nie da sie zablokowac (can_block false).
class_name PerkBlock
extends RefCounted

const FLAGS := "flags"
const MODS := "mods"
const HOOKS := "hooks"


static func source_of(perk: StringName) -> StringName:
	return StringName("perk:%s" % perk)


## Listy EffectSystem z polem source (te same, ktore czysci remove_source).
static func _lists() -> Dictionary:
	var e := Run.effects
	return {MODS: e.layer.mods, HOOKS: e.hooks, "rescues": e.rescues, "start_helpers": e.start_helpers,
		"machine_boosts": e.machine_boosts, "periodics": e.periodics, "timers": e.timers,
		"battle_parts": e.battle_parts, "battle_slots": e.battle_slots}


static func _collect(source: StringName) -> Dictionary:
	var out := {}
	var lists := _lists()
	for name: String in lists:
		var mine: Array = (lists[name] as Array).filter(
			func(d: Dictionary) -> bool: return StringName(str(d["source"])) == source)
		if not mine.is_empty():
			out[name] = mine.duplicate(true)
	var flags := {}
	for f: StringName in Run.effects.flags:
		if StringName(str(Run.effects.flags[f]["source"])) == source:
			flags[f] = (Run.effects.flags[f] as Dictionary).duplicate(true)
	if not flags.is_empty():
		out[FLAGS] = flags
	return out


static func can_block(perk: StringName) -> bool:
	return Run.perks.has(perk) and not _collect(source_of(perk)).is_empty()


## Wylacza perk; zwraca schowek do restore().
static func block(perk: StringName) -> Dictionary:
	var stash := _collect(source_of(perk))
	Run.effects.remove_source(source_of(perk))
	return stash


static func restore(stash: Dictionary) -> void:
	var lists := _lists()
	for name: String in lists:
		for d: Dictionary in stash.get(name, []):
			if name == HOOKS:
				_insert_hook(d)
			else:
				(lists[name] as Array).append(d)
	var flags: Dictionary = stash.get(FLAGS, {})
	for f: Variant in flags:
		if not Run.effects.flags.has(StringName(str(f))):
			Run.effects.flags[StringName(str(f))] = flags[f]
	Run.effects.after_load()  # podlacza zdarzenia hookow
	for m: Dictionary in stash.get(MODS, []):
		EventBus.emit(&"effect_added", {
			"source": String(m["source"]), "stat": String(m["stat"]), "op": String(m["op"]), "value": m["value"],
			"duration_s": DB.balance.ticks_to_s(maxi(0, int(m["until_tick"]) - Run.life_time_ticks)),
			"stat_value": Run.effects.stat(m["stat"]), "charges": int(m.get("charges", 0)),
			"on": String(m.get("on", &"")), "where": (m.get("where", {}) as Dictionary).duplicate(true),
		})


## Kolejnosc hookow po zrodle, jak w EffectSystem.add_hook.
static func _insert_hook(h: Dictionary) -> void:
	var hooks := Run.effects.hooks
	var at := hooks.size()
	for i in hooks.size():
		if String(hooks[i]["source"]) > String(h["source"]):
			at = i
			break
	hooks.insert(at, h)
