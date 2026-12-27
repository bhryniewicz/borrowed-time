# Poziom trudnosci zlecenia (decyzje autora 26–27.12.2026): wybor przed startem. Poziom z needs_all_bosses jest
# zamkniety, dopoki DANA POSTAC nie pokona wszystkich bossow glownych (Depth.all_beaten); na liscie
# zostaje z powodem.
# Lista i liczby: balance.json → difficulty.levels [{id, needs_all_bosses?, creature_hp_mult, floor_time_mult,
# shares_mult}]; pierwszy wpis = domyslny (boty, samouczek), zawsze otwarty. shares_mult liczy sie tylko za wykonane
# zlecenie (LifeSystem.settle). Mnozniki to mody statow o tych samych nazwach (zrodlo difficulty:<id>), nakladane
# na starcie zycia. Wybor: akcja set_difficulty {difficulty, character?} (Meta.last_difficulty), w zyciu Run.difficulty
# (zapis). Ostatni wybor zamkniety dla postaci = u niej poziom domyslny.
# Teksty: DIFFICULTY_<ID>_NAME, DIFFICULTY_<ID>_DESC ({hp}, {time}, {shares} – procenty z danych).
# Bez wlasnego stanu i ticku (jak LevelSystem). UI: StartFlow.difficulties().
extends RefCounted

const ACTION: StringName = &"set_difficulty"
const WHY_UNKNOWN: StringName = &"unknown_difficulty"
const WHY_LOCKED: StringName = &"difficulty_locked"
const LOCKED_KEY := "DIFFICULTY_LOCKED_FMT"
const NEEDS_BOSSES := "needs_all_bosses"
const SOURCE_PREFIX := "difficulty:"
const LEVELS_PATH := "difficulty.levels"
const STATS: Array[StringName] = [&"creature_hp_mult", &"floor_time_mult", &"shares_mult"]
const PERCENT := 100.0


static func levels() -> Array:
	var list: Variant = DB.balance.get_value(LEVELS_PATH, [])
	return list if list is Array else []


## Definicja poziomu z danych; {} = nieznany.
static func def_of(id: StringName) -> Dictionary:
	for l: Dictionary in levels():
		if str(l.get("id", "")) == String(id):
			return l
	return {}


static func default_id() -> StringName:
	return StringName(str((levels()[0] as Dictionary).get("id", ""))) if not levels().is_empty() else &""


## Znany poziom bez zmian, inaczej domyslny (stare zapisy, usuniete poziomy).
static func resolve(id: StringName) -> StringName:
	return default_id() if def_of(id).is_empty() else id


## Powod, dla ktorego `who` nie moze wziac tego poziomu (&"" = moze).
static func why_not(id: StringName, who: StringName) -> StringName:
	var def := def_of(id)
	if def.is_empty():
		return WHY_UNKNOWN
	return WHY_LOCKED if bool(def.get(NEEDS_BOSSES, false)) and not PhaseSystem.Depth.all_beaten(who) else &""


## Poziomy zamkniete dla postaci.
static func locked_ids(who: StringName) -> Array:
	return levels().map(func(l: Dictionary) -> String: return str(l.get("id", ""))) \
		.filter(func(id: String) -> bool: return why_not(StringName(id), who) == WHY_LOCKED)


## Poziom nastepnego zlecenia tej postaci: ostatnio wybrany, a zamkniety dla niej = domyslny.
static func selected(who: StringName = CharacterSystem.default_character()) -> StringName:
	var id := resolve(Meta.last_difficulty)
	return id if why_not(id, who) == &"" else default_id()


static func select(id: StringName) -> Dictionary:
	var before := resolve(Meta.last_difficulty)
	Meta.last_difficulty = id
	if before != id:
		Save.save_meta()
		EventBus.emit(&"difficulty_selected", {"difficulty": String(id), "previous": String(before)})
	return {"difficulty": String(id)}


## set_difficulty per poziom (miedzy zyciami), dla postaci domyslnej; inna podaje sie w `character` (listed).
static func actions(out: Array[Dictionary]) -> void:
	for l: Dictionary in levels():
		out.append(listed({"difficulty": str(l.get("id", ""))}))


## Akcja set_difficulty {difficulty, character?}: zamkniety albo nieznany poziom -> enabled false z powodem.
static func listed(params: Dictionary) -> Dictionary:
	var who := StringName(str(params.get("character", CharacterSystem.default_character())))
	var id := str(params.get("difficulty", ""))
	var why := why_not(StringName(id), who)
	var a := GameAPI._action(ACTION, GameAPI.KIND_META, params, {}, why == &"", why, "ACTION_SET_DIFFICULTY")
	for j in to_json(who):
		if j["id"] == id:
			a["preview"] = j
	return a


## Start zycia: mnozniki rozne od 1 jako mody statow.
static func apply(effects: EffectSystem, id: StringName) -> void:
	var def := def_of(id)
	for stat in STATS:
		var v := float(def.get(String(stat), 1.0))
		if not is_equal_approx(v, 1.0):
			effects.add_mod(stat, &"mult", v, StringName(SOURCE_PREFIX + String(id)))


## Lista dla UI i botow, dla postaci `who`: [{id, index, selected, locked, why ("" | difficulty_locked), locked_key,
## locked_args {n (pokonani bossowie), of}, name_key, desc_key, desc_args {hp, time, shares}, creature_hp_mult,
## floor_time_mult, shares_mult}]; locked_key "" = otwarty.
static func to_json(who: StringName = CharacterSystem.default_character()) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var cur := selected(who)
	for l: Dictionary in levels():
		var id := str(l.get("id", ""))
		var key := "DIFFICULTY_%s_" % id.to_upper()
		var j := {"id": id, "index": out.size(), "selected": id == String(cur), "name_key": key + "NAME",
			"desc_key": key + "DESC", "desc_args": {"hp": _pct(l, STATS[0]), "time": _pct(l, STATS[1]),
			"shares": _pct(l, STATS[-1])}}
		var why := why_not(StringName(id), who)
		j.merge({"locked": why != &"", "why": String(why), "locked_key": LOCKED_KEY if why != &"" else "",
			"locked_args": {"n": PhaseSystem.Depth.done_level(who), "of": PhaseSystem.Depth.boss_floors().size()}})
		for stat in STATS:
			j[String(stat)] = float(l.get(String(stat), 1.0))
		out.append(j)
	return out


static func _pct(l: Dictionary, stat: StringName) -> int:
	return roundi(float(l.get(String(stat), 1.0)) * PERCENT)


## Bledy danych (DB.validate); keys = klucze strings.csv.
static func validate(keys: Dictionary) -> Array[String]:
	var out: Array[String] = []
	if levels().is_empty():
		out.append("balance.json %s: pusta lista" % LEVELS_PATH)
	elif bool((levels()[0] as Dictionary).get(NEEDS_BOSSES, false)):
		out.append("balance.json %s: pierwszy poziom musi byc otwarty" % LEVELS_PATH)
	if not keys.has(LOCKED_KEY):
		out.append("strings.csv: brak %s" % LOCKED_KEY)
	var seen := {}
	for l: Dictionary in levels():
		var id := str(l.get("id", ""))
		if id == "" or seen.has(id):
			out.append("balance.json %s: puste albo powtorzone id '%s'" % [LEVELS_PATH, id])
		seen[id] = true
		for stat in STATS:
			if float(l.get(String(stat), 0.0)) <= 0.0:
				out.append("balance.json %s.%s.%s: wartosc > 0" % [LEVELS_PATH, id, stat])
		for part: String in ["NAME", "DESC"]:
			var key := "DIFFICULTY_%s_%s" % [id.to_upper(), part]
			if not keys.has(key):
				out.append("strings.csv: brak %s" % key)
	return out
