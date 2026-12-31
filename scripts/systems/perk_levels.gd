# Poziomy perkow w biegu (decyzja autora 31.12.2026). Poziom posiadanego perka: Run.perk_levels (Run.perk_level),
# wartosci poziomow: PerkDef.levels. Jedyne wejscie zmiany poziomu: advance() – posiadany +1, nieposiadany wchodzi na 1
# (jackpot bebna bonusowego, Mentor, nagroda po hordzie) -> perk_leveled.
# Podniesienie: efekty starego poziomu schodza (remove_source), nowe wchodza; efekty jednorazowe (ONE_OFF) daja tylko
# roznice miedzy poziomami; zuzyty ratunek i wartosci first_per policzone przez hook zostaja zuzyte.
extends RefCounted

const KIND_UPGRADE := "upgrade"
const KIND_NEW := "new"


## Perki, ktore da sie teraz podniesc: ponizej maksimum, bez martwych efektow, nie zablokowane rozporzadzeniem.
static func upgradable() -> Array[StringName]:
	return Run.perks.filter(can_upgrade)


static func can_upgrade(id: StringName) -> bool:
	var def := DB.perk(id) as PerkDef
	return def != null and Run.perks.has(id) and Run.perk_level(id) < def.max_level() \
		and not _blocked(id) and not EffectSystem.any_dead(def.effects)


static func _blocked(id: StringName) -> bool:
	return Run.years_sys != null and Run.years_sys.blocks.any(func(b: Dictionary) -> bool:
		return str((b["offer"] as Dictionary).get("perk", "")) == String(id))


## Podnosi perk o poziom albo daje nowy na poziomie 1. Zwraca {perk, kind, level_from, level_to}; perk na maksimum
## (albo zablokowany) zostaje bez zmian: level_to = level_from.
static func advance(id: StringName, source: StringName) -> Dictionary:
	var from := Run.perk_level(id)
	var out := {"perk": String(id), "kind": KIND_UPGRADE if from > 0 else KIND_NEW, "level_from": from,
		"level_to": from}
	if from == 0:
		Run.perks.append(id)
		Run.perk_levels[id] = 1
		Run.effects.apply_perk(id)
	elif can_upgrade(id):
		Run.perk_levels[id] = from + 1
		_replace(id, from)
	else:
		return out
	out["level_to"] = Run.perk_level(id)
	EventBus.emit(&"perk_leveled", out.merged({"source": String(source)}))
	return out


static func _replace(id: StringName, from: int) -> void:
	var def := DB.perk(id) as PerkDef
	var source := PerkBlock.source_of(id)
	var e := Run.effects
	var mine := func(d: Dictionary) -> bool: return StringName(str(d["source"])) == source
	var rescues := e.rescues.filter(mine)
	var hooks := e.hooks.filter(mine)
	e.remove_source(source)
	var old := def.at_level(from).effects
	var now := def.at_level(from + 1).effects
	for i in now.size():
		var amount := str(PerkDef.ONE_OFF.get(str(now[i]["type"]), ""))
		var eff := now[i].duplicate(true)
		if amount != "":
			eff[amount] = float(eff.get(amount, 1)) - float(old[i].get(amount, 1))
			if float(eff[amount]) <= 0.0:
				continue
		e.apply_effect(eff, source)
	var new_rescues := e.rescues.filter(mine)
	for i in mini(rescues.size(), new_rescues.size()):
		new_rescues[i]["used"] = rescues[i]["used"]
	var new_hooks := e.hooks.filter(mine)
	for i in mini(hooks.size(), new_hooks.size()):
		new_hooks[i]["seen"] = hooks[i]["seen"]


## Karta perka dla UI i botow: {perk, kind, level_from (0 = nowy), level_to, max_level, name_key, desc_key, icon_id,
## desc_args (liczby opisu na level_to), desc_args_from (na level_from; {} przy nowym)}.
static func card(id: StringName) -> Dictionary:
	var def := DB.perk(id) as PerkDef
	var from := Run.perk_level(id)
	var to := mini(from + 1, def.max_level())
	return {"perk": String(id), "kind": KIND_UPGRADE if from > 0 else KIND_NEW, "level_from": from, "level_to": to,
		"max_level": def.max_level(), "name_key": def.name_key, "desc_key": def.desc_key,
		"icon_id": String(def.icon_id), "desc_args": args_at(def, to),
		"desc_args_from": args_at(def, from) if from > 0 else {}}


static func args_at(def: PerkDef, level: int) -> Dictionary:
	return TextFmt.args(def.desc_args, def.at_level(level))


## Bledy danych poziomow (DB.validate; ksztalt sprawdza PerkDef._validate): liczba, ktora rosnie z poziomem, stoi
## w opisie EN i PL, a stat na kazdym poziomie naprawde sie zmienia (zakres ze stats.json go nie scina).
static func validate() -> Array[String]:
	var out: Array[String] = []
	for r: Resource in DB.all(&"perks"):
		var def := r as PerkDef
		if def.levels.is_empty() or not def._validate().is_empty():
			continue
		var texts := DB._string_row(def.desc_key)
		for path: String in def.levels:
			var ph: Variant = def.desc_args.find_key(def.desc_args.values().filter(func(a: Array) -> bool:
				return str(a[0]) == "@" + path).front())
			if texts.any(func(t: String) -> bool: return not t.contains("{%s}" % ph)):
				out.append("perks/%s: opis bez {%s} – liczby z levels '%s'" % [def.id, ph, path])
		out.append_array(_clamped(def))
	return out


static func _clamped(def: PerkDef) -> Array[String]:
	var out: Array[String] = []
	for i in def.effects.size():
		if str(def.effects[i]["type"]) != "stat_mod" or not def.levels.has("effects.%d.value" % i):
			continue
		var stat := StringName(str(def.effects[i]["stat"]))
		var last := EffectSystem.base_value(stat)
		for n in range(1, def.max_level() + 1):
			var layer := StatLayer.new(DB.stats)
			layer.mods.append({"stat": stat, "op": StringName(str(def.effects[i].get("op", "add"))),
				"value": float(def.at_level(n).effects[i]["value"]), "source": &"validate", "until_tick": 0})
			if is_equal_approx(layer.value(stat), last):
				out.append("perks/%s: poziom %d nie zmienia statu '%s' (zakres w stats.json)" % [def.id, n, stat])
			last = layer.value(stat)
	return out
