# Poziom trudnosci zlecenia (decyzja autora 26.12.2026): wybor przed startem, wszystkie poziomy dostepne od razu.
# Lista i liczby: balance.json → difficulty.levels [{id, creature_hp_mult, floor_time_mult, shares_mult}]; pierwszy
# wpis = domyslny (boty, samouczek). Mnozniki to mody statow o tych samych nazwach (zrodlo difficulty:<id>), nakladane
# na starcie zycia. Wybor: akcja set_difficulty {difficulty} (Meta.last_difficulty), w zyciu Run.difficulty (zapis).
# Teksty: DIFFICULTY_<ID>_NAME, DIFFICULTY_<ID>_DESC ({hp}, {time}, {shares} – procenty z danych).
# Bez wlasnego stanu i ticku (jak LevelSystem). UI: StartFlow.difficulties().
extends RefCounted

const ACTION: StringName = &"set_difficulty"
const WHY_UNKNOWN: StringName = &"unknown_difficulty"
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


## Poziom nastepnego zlecenia: ostatnio wybrany.
static func selected() -> StringName:
	return resolve(Meta.last_difficulty)


static func select(id: StringName) -> Dictionary:
	var before := selected()
	Meta.last_difficulty = id
	if before != id:
		Save.save_meta()
		EventBus.emit(&"difficulty_selected", {"difficulty": String(id), "previous": String(before)})
	return {"difficulty": String(id)}


## set_difficulty per poziom (miedzy zyciami).
static func actions(out: Array[Dictionary]) -> void:
	for j in to_json():
		var a := GameAPI._action(ACTION, GameAPI.KIND_META, {"difficulty": j["id"]}, {}, true, &"",
			"ACTION_SET_DIFFICULTY")
		a["preview"] = j
		out.append(a)


## Start zycia: mnozniki rozne od 1 jako mody statow.
static func apply(effects: EffectSystem, id: StringName) -> void:
	var def := def_of(id)
	for stat in STATS:
		var v := float(def.get(String(stat), 1.0))
		if not is_equal_approx(v, 1.0):
			effects.add_mod(stat, &"mult", v, StringName(SOURCE_PREFIX + String(id)))


## Lista dla UI i botow: [{id, index, selected, name_key, desc_key, desc_args {hp, time, shares},
## creature_hp_mult, floor_time_mult, shares_mult}].
static func to_json() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var cur := selected()
	for l: Dictionary in levels():
		var id := str(l.get("id", ""))
		var key := "DIFFICULTY_%s_" % id.to_upper()
		var j := {"id": id, "index": out.size(), "selected": id == String(cur), "name_key": key + "NAME",
			"desc_key": key + "DESC", "desc_args": {"hp": _pct(l, STATS[0]), "time": _pct(l, STATS[1]),
			"shares": _pct(l, STATS[-1])}}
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
