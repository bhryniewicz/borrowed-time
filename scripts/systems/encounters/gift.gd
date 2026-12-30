# Dar (spotkanie `gift`): ktos spotkany po drodze daje jedna rzecz za darmo. Kto (gift.variants) i co (gift.rewards,
# z wag) – losowe i niezalezne od siebie. Nagroda `item` to towar Sklepu z listy gift.items, ktory da sie teraz przyznac
# (bez zaplaty i bez licznika zakupow); gdy zadnego nie ma – krysztal crystal_fallback.
# data = {variant, name_key, desc_key, reward: {kind: blood|souls|scrap|item|crystal, amount, item, crystal, name_key,
# desc_key, desc_args, icon_id}}; pola, ktore nie dotycza nagrody, sa puste.
extends RefCounted

const Route := preload("res://scripts/systems/floor_route.gd")
const PATH := Route.ENCOUNTER_PATH + "gift."
const STREAM := Route.ENCOUNTER_STREAM
const ACTION: StringName = &"gift_take"
const SOURCE: StringName = &"gift"
const ITEM := "item"
const CRYSTAL := "crystal"
const CURRENCIES: Array[String] = ["blood", "souls", "scrap"]


static func _value(key: String, default: Variant = 0) -> Variant:
	return DB.balance.get_value(PATH + key, default)


static func draw() -> Dictionary:
	var variants: Array = _value("variants", [])
	var who: Dictionary = variants[Rng.randi_range(STREAM, 0, variants.size() - 1)]
	var rewards: Dictionary = _value("rewards", {})
	var what := str(Rng.pick_weighted(STREAM, rewards.keys(), rewards.values().map(func(r: Dictionary) -> float:
		return float(r["weight"]))))
	return {"variant": str(who["id"]), "name_key": str(who["name_key"]), "desc_key": str(who["desc_key"]),
		"reward": _item() if what == ITEM else _money(what, rewards[what])}


static func _reward(kind: String, amount: int) -> Dictionary:
	return {"kind": kind, "amount": amount, "item": "", "crystal": "", "name_key": "", "desc_key": "", "desc_args": {},
		"icon_id": ""}


## Kwota od min do max, co step.
static func _money(currency: String, row: Dictionary) -> Dictionary:
	var step := int(row["step"])
	var steps := floori((int(row["max"]) - int(row["min"])) / float(step))
	return _reward(currency, int(row["min"]) + step * Rng.randi_range(STREAM, 0, steps))


static func _item() -> Dictionary:
	var out := _reward(ITEM, 1)
	var allowed := Run.counter.pool()
	var ids: Array = (_value("items", []) as Array).filter(func(id: String) -> bool: return allowed.has(StringName(id)))
	if ids.is_empty():
		var id := str(_value("crystal_fallback", ""))
		var c := DB.crystal(StringName(id)) as CrystalDef
		out.merge({"kind": CRYSTAL, "crystal": id, "name_key": c.name_key, "icon_id": String(c.icon_id)}, true)
		return out
	var it := DB.counter_item(StringName(str(ids[Rng.randi_range(STREAM, 0, ids.size() - 1)])))
	out.merge({"item": str(it["id"]), "name_key": str(it["name_key"]), "desc_key": str(it["desc_key"]),
		"desc_args": TextFmt.args(it.get("desc_args", {}), it), "icon_id": str(it["icon_id"])}, true)
	return out


static func actions(data: Dictionary) -> Array[Dictionary]:
	var a := PhaseSystem.Encounter.action(ACTION, {}, {}, &"")
	a["preview"] = (data["reward"] as Dictionary).duplicate(true)
	return [a]


static func decide(data: Dictionary, _params: Dictionary) -> Dictionary:
	var r: Dictionary = data["reward"]
	match str(r["kind"]):
		ITEM:
			Run.counter.grant(StringName(str(r["item"])), StringName("%s:%s" % [SOURCE, r["item"]]))
		CRYSTAL:
			Run.add_crystal(StringName(str(r["crystal"])), int(r["amount"]), SOURCE)
		_:
			Run.earn(StringName(str(r["kind"])), int(r["amount"]), SOURCE)
	EventBus.emit(&"gift_taken", {"depth": Run.phase.depth, "variant": data["variant"], "kind": r["kind"],
		"amount": r["amount"], "item": r["item"], "crystal": r["crystal"]})
	return r.duplicate(true)


static func validate(where: String, keys: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var variants: Array = _value("variants", [])
	if variants.is_empty():
		out.append(where + ".variants: co najmniej jeden")
	for v: Dictionary in variants:
		PhaseSystem.Encounter.check_keys(out, "%s.variants '%s'" % [where, v.get("id", "")], v, keys)
	var rewards: Dictionary = _value("rewards", {})
	for id: String in rewards:
		var r: Dictionary = rewards[id]
		if not (CURRENCIES + [ITEM]).has(id) or float(r.get("weight", 0.0)) <= 0.0:
			out.append("%s.rewards.%s: blood|souls|scrap|item, weight > 0" % [where, id])
		elif id != ITEM and (int(r.get("step", 0)) < 1 or int(r.get("min", 0)) < 1
				or int(r.get("max", 0)) < int(r["min"])):
			out.append("%s.rewards.%s: step >= 1, 1 <= min <= max" % [where, id])
	if rewards.is_empty():
		out.append(where + ".rewards: pusta lista")
	for id: String in _value("items", []):
		var it := DB.counter_item(StringName(id))
		if it.is_empty() or it.has("target"):
			out.append("%s.items: '%s' – towar Sklepu bez wyboru celu" % [where, id])
	if DB.crystal(StringName(str(_value("crystal_fallback", "")))) == null:
		out.append(where + ".crystal_fallback: nieznany krysztal")
	return out
