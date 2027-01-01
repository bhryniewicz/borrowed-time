# Przegrupowanie (spotkanie `regroup`; autor 01.01.2027: przerwa przy Maszynach, wybor jednej z trzech kart): zawsze
# trzy rozne opcje z wag regroup.options, za darmo i bez kary. Wyjscie bez wyboru = nic.
#   service – naprawa wszystkich Maszyn do pelna, takze zepsutych;
#   upgrade – wylosowana Maszyna o poziom wyzej (machine_level.gd);
#   supplies – waluta albo krysztal z regroup.supplies;
#   rest – dodatkowy czas pietra (tylko gdy phase.time_sources wpuszcza zrodlo regroup).
# Gdy nie ma czego naprawic albo ulepszyc, opcja daje zamiennik (pole fallback w danych), a supplies nie powtarza
# rodzaju zamiennika.
# data = {name_key, desc_key (historyjka), options: [{index, id, kind (repair|upgrade|blood|souls|scrap|crystal|time),
# amount (repair: ile Maszyn, upgrade: 1, time: sekundy), fallback, name_key, desc_key, desc_args, machine (-1 = zadna),
# def, machine_name_key, art_id, level_from, level_to, hp_from, hp_to (pelne zycie), crystal, crystal_name_key,
# icon_id}]}; pola, ktore nie dotycza opcji, sa puste. result = wybrana opcja.
extends RefCounted

const Route := preload("res://scripts/systems/floor_route.gd")
const Level := preload("res://scripts/systems/machine_level.gd")
const PATH := Route.ENCOUNTER_PATH + "regroup."
const STREAM := Route.ENCOUNTER_STREAM
const ACTION: StringName = &"regroup_pick"
## Zrodlo czasu (phase.time_sources), walut, krysztalow, naprawy i poziomu.
const SOURCE: StringName = &"regroup"
const SERVICE := "service"
const UPGRADE := "upgrade"
const SUPPLIES := "supplies"
const REST := "rest"
const OPTIONS: Array[String] = [SERVICE, UPGRADE, SUPPLIES, REST]
const WITH_FALLBACK: Array[String] = [SERVICE, UPGRADE]
const PICKS := 3
const REPAIR := "repair"
const TIME := "time"
const CRYSTAL := "crystal"
const CURRENCIES: Array[String] = ["blood", "souls", "scrap"]
const NO_MACHINE := -1


static func _value(key: String, default: Variant = 0) -> Variant:
	return DB.balance.get_value(PATH + key, default)


static func draw() -> Dictionary:
	var ids: Array = OPTIONS.filter(func(id: String) -> bool:
		return id != REST or PhaseSystem.time_allowed(SOURCE))
	var picked: Array = []
	for _i in PICKS:
		var id := str(Rng.pick_weighted(STREAM, ids, ids.map(func(k: String) -> float:
			return float(_value("options.%s.weight" % k)))))
		ids.erase(id)
		picked.append(id)
	var made := {}
	for id: String in picked:
		if id != SUPPLIES:
			made[id] = _make(id)
	if picked.has(SUPPLIES):
		made[SUPPLIES] = _supplies(made.values().map(func(o: Dictionary) -> String: return str(o["kind"])))
	var options: Array = []
	for id: String in picked:
		options.append((made[id] as Dictionary).merged({"index": options.size()}, true))
	return {"name_key": str(_value("name_key", "")), "desc_key": str(_value("story_key", "")), "options": options}


static func _make(id: String) -> Dictionary:
	match id:
		SERVICE:
			return _service()
		UPGRADE:
			return _upgrade()
	var s := int(_value("options.rest.seconds"))
	return _option(REST, TIME, s, {"desc_args": {"n": s}})


static func _option(id: String, kind: String, amount: int, more: Dictionary = {}) -> Dictionary:
	return {"index": 0, "id": id, "kind": kind, "amount": amount, "fallback": false,
		"name_key": str(_value("options.%s.name_key" % id, "")),
		"desc_key": str(_value("options.%s.desc_key" % id, "")), "desc_args": {"n": amount}, "machine": NO_MACHINE,
		"def": "", "machine_name_key": "", "art_id": "", "level_from": 0, "level_to": 0, "hp_from": 0, "hp_to": 0,
		"crystal": "", "crystal_name_key": "", "icon_id": ""}.merged(more, true)


static func _damaged() -> Array:
	return Run.machines.instances.filter(func(m: MachineSystem.MachineInst) -> bool:
		return MachineHealth.points(m) < m.hp_max)


static func _service() -> Dictionary:
	var n := _damaged().size()
	return _option(SERVICE, REPAIR, n) if n > 0 else _fallback(SERVICE)


static func _upgrade() -> Dictionary:
	var list := Level.upgradable()
	if list.is_empty():
		return _fallback(UPGRADE)
	var m := list[Rng.randi_range(STREAM, 0, list.size() - 1)]
	var def := DB.machine(m.def_id) as MachineDef
	return _option(UPGRADE, UPGRADE, 1, {"machine": m.id, "def": String(m.def_id), "machine_name_key": def.name_key,
		"art_id": String(def.art_id), "icon_id": String(def.icon_id), "level_from": m.level, "level_to": m.level + 1,
		"hp_from": m.hp_max, "hp_to": Level.hp_at(m, m.level + 1),
		"desc_args": TextFmt.args({"p": ["@power_pct", "pct"], "h": ["@hp_pct", "pct"]},
			DB.balance.get_value("phase.machine_level"))})


static func _fallback(id: String) -> Dictionary:
	var row: Dictionary = _value("options.%s.fallback" % id, {})
	return _option(id, str(row["kind"]), int(row["amount"]), _goods(row).merged({"fallback": true,
		"desc_key": str(row["desc_key"])}))


## Z wag regroup.supplies, bez rodzajow z `taken`; kwota od min do max co step.
static func _supplies(taken: Array) -> Dictionary:
	var rows: Array = (_value("supplies", []) as Array).filter(func(r: Dictionary) -> bool:
		return not taken.has(str(r["kind"])))
	var row: Dictionary = Rng.pick_weighted(STREAM, rows, rows.map(func(r: Dictionary) -> float:
		return float(r["weight"])))
	var steps := floori((int(row["max"]) - int(row["min"])) / float(row["step"]))
	var amount := int(row["min"]) + int(row["step"]) * Rng.randi_range(STREAM, 0, steps)
	return _option(SUPPLIES, str(row["kind"]), amount, _goods(row))


static func _goods(row: Dictionary) -> Dictionary:
	if row["kind"] != CRYSTAL:
		return {}
	var c := DB.crystal(StringName(str(row["crystal"]))) as CrystalDef
	return {"crystal": String(c.id), "crystal_name_key": c.name_key, "icon_id": String(c.icon_id)}


static func actions(data: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for o: Dictionary in data["options"]:
		var a := PhaseSystem.Encounter.action(ACTION, {"index": o["index"]}, {}, &"")
		a["preview"] = o.duplicate(true)
		out.append(a)
	return out


static func decide(data: Dictionary, params: Dictionary) -> Dictionary:
	var o: Dictionary = data["options"][int(params["index"])]
	match str(o["kind"]):
		REPAIR:
			Run.phase.health.repair_all(1.0, SOURCE)
		UPGRADE:
			Level.up(Run.machines.get_inst(int(o["machine"])), SOURCE)
		TIME:
			Hourglass.add_sand(DB.balance.s_to_ticks(float(o["amount"])), SOURCE)
		CRYSTAL:
			Run.add_crystal(StringName(str(o["crystal"])), int(o["amount"]), SOURCE)
		_:
			Run.earn(StringName(str(o["kind"])), int(o["amount"]), SOURCE)
	EventBus.emit(&"regroup_picked", {"depth": Run.phase.depth, "option": o["id"], "kind": o["kind"],
		"amount": o["amount"], "fallback": o["fallback"], "machine": o["machine"], "def": o["def"],
		"level_from": o["level_from"], "level_to": o["level_to"], "crystal": o["crystal"]})
	return o.duplicate(true)


static func validate(where: String, keys: Dictionary) -> Array[String]:
	var out: Array[String] = []
	if not keys.has(str(_value("story_key", ""))):
		out.append(where + ".story_key: brak klucza w strings.csv")
	if not (DB.balance.get_value("phase.time_sources", []) as Array).has(String(SOURCE)):
		out.append("%s: brak '%s' w phase.time_sources" % [where, SOURCE])
	for id in OPTIONS:
		var at := "%s.options.%s" % [where, id]
		var row: Dictionary = _value("options." + id, {})
		if float(row.get("weight", 0.0)) <= 0.0:
			out.append(at + ".weight musi byc > 0")
		PhaseSystem.Encounter.check_keys(out, at, row, keys)
		if WITH_FALLBACK.has(id):
			var instead: Dictionary = row.get("fallback", {})
			_check_goods(out, at + ".fallback", instead)
			if int(instead.get("amount", 0)) < 1 or not keys.has(str(instead.get("desc_key", ""))):
				out.append(at + ".fallback: amount >= 1 i desc_key z strings.csv")
	if int(_value("options.rest.seconds")) < 1:
		out.append(where + ".options.rest.seconds >= 1")
	var kinds := {}
	for row: Dictionary in _value("supplies", []):
		kinds[row.get("kind", "")] = true
		_check_goods(out, where + ".supplies", row)
		if float(row.get("weight", 0.0)) <= 0.0 or int(row.get("step", 0)) < 1 or int(row.get("min", 0)) < 1 \
				or int(row.get("max", 0)) < int(row.get("min", 0)):
			out.append("%s.supplies %s: weight > 0, step >= 1, 1 <= min <= max" % [where, row.get("kind", "")])
	if kinds.size() <= WITH_FALLBACK.size():
		out.append(where + ".supplies: wiecej rodzajow niz zamiennikow")
	return out


static func _check_goods(out: Array[String], where: String, row: Dictionary) -> void:
	var kind := str(row.get("kind", ""))
	if not (CURRENCIES + [CRYSTAL]).has(kind) \
			or (kind == CRYSTAL and DB.crystal(StringName(str(row.get("crystal", "")))) == null):
		out.append("%s: kind blood|souls|scrap|crystal (z polem crystal)" % where)
