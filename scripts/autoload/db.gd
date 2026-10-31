# Rejestr danych: balance.json, stats.json, effects_catalog.json i definicje .tres z data/<kategoria>/.
# Nadpisania tylko w pamieci (wym. 7): DB.balance.override(path, v), DB.override_def("machines/id", pole, v).
# Specyfikacja: docs/mechaniki/ARCHITEKTURA.md §DB, docs/mechaniki/API.md §Autoloady.
extends Node

const DATA_DIR := "res://data"
const STATS_PATH := "res://data/stats.json"
const EFFECTS_PATH := "res://data/effects_catalog.json"
## Kategorie definicji (= foldery w data/). Puste/nieistniejace foldery sa dozwolone.
const CATEGORIES: Array[StringName] = [
	&"machines", &"crystals", &"parts", &"sins", &"victims", &"helpers", &"rooms", &"characters",
	&"schematics", &"envelopes", &"fate_cards", &"perks", &"upgrade_nodes", &"shackles", &"pacts",
]

var balance: Balance = null
## kategoria -> {id -> Resource}
var defs: Dictionary = {}
## Wpisy z data/stats.json -> "stats".
var stats: Array = []
## Wpisy z data/effects_catalog.json -> "effects".
var effects: Array = []
## "kategoria/id" -> {pole -> wartosc}; stosowane po scan().
var _def_overrides: Dictionary = {}


func _ready() -> void:
	reload()


## Wczytuje wszystko od nowa z plikow (kasuje nadpisania balansu; nadpisania definicji stosuje ponownie).
func reload() -> void:
	load_balance()
	stats = _load_list(STATS_PATH, "stats")
	effects = _load_list(EFFECTS_PATH, "effects")
	defs.clear()
	for category: StringName in CATEGORIES:
		scan("%s/%s" % [DATA_DIR, category], category)
	_apply_def_overrides()


func load_balance() -> void:
	balance = Balance.from_json(Balance.PATH)


## Czysci nadpisania definicji i wczytuje dane od nowa (testy, kolejne przebiegi).
func reset_overrides() -> void:
	_def_overrides.clear()
	reload()


## Laduje .tres z folderu po posortowanych nazwach (determinizm). W eksporcie obsluguje .remap.
func scan(folder: String, category: StringName) -> void:
	var bucket: Dictionary = {}
	defs[category] = bucket
	if not DirAccess.dir_exists_absolute(folder):
		return
	var names: Array[String] = []
	for f in DirAccess.get_files_at(folder):
		var file := f.trim_suffix(".remap")
		if (file.ends_with(".tres") or file.ends_with(".res")) and not names.has(file):
			names.append(file)
	names.sort()
	for file in names:
		var res := ResourceLoader.load("%s/%s" % [folder, file], "", ResourceLoader.CACHE_MODE_REPLACE)
		if res == null:
			push_error("DB: nie moge wczytac %s/%s" % [folder, file])
			continue
		var id_value: Variant = res.get("id")
		var id := StringName(str(id_value)) if id_value != null and str(id_value) != "" else StringName(file.get_basename())
		bucket[id] = res


func get_def(category: StringName, id: StringName) -> Resource:
	var bucket: Dictionary = defs.get(category, {})
	return bucket.get(id, null)


func all(category: StringName) -> Array:
	var bucket: Dictionary = defs.get(category, {})
	return bucket.values()


func machine(id: StringName) -> Resource:
	return get_def(&"machines", id)


func machines_by_family(family: StringName) -> Array:
	var out: Array = []
	for m: Resource in all(&"machines"):
		if StringName(str(m.get("family"))) == family:
			out.append(m)
	return out


## Nadpisanie pola definicji w pamieci: path = "kategoria/id". Zwraca true, gdy definicja jest juz wczytana.
func override_def(path: String, field: String, value: Variant) -> bool:
	if not _def_overrides.has(path):
		_def_overrides[path] = {}
	(_def_overrides[path] as Dictionary)[field] = value
	return _apply_one_override(path, field, value)


func def_overrides() -> Dictionary:
	return _def_overrides.duplicate(true)


## Bledy danych (puste = OK). Wpisy z prefiksem "UWAGA:" to ostrzezenia.
func validate() -> Array[String]:
	var out: Array[String] = []
	if balance == null:
		out.append("balance: nie wczytany")
	else:
		for msg in balance._validate():
			out.append("balance.json: " + msg)
	for category: StringName in defs:
		var bucket: Dictionary = defs[category]
		for id: StringName in bucket:
			var res: Resource = bucket[id]
			if res.has_method("_validate"):
				for msg: String in res.call("_validate"):
					out.append("%s/%s: %s" % [category, id, msg])
	return out


func _apply_def_overrides() -> void:
	for path: String in _def_overrides:
		var fields: Dictionary = _def_overrides[path]
		for field: String in fields:
			_apply_one_override(path, field, fields[field])


func _apply_one_override(path: String, field: String, value: Variant) -> bool:
	var parts := path.split("/")
	if parts.size() != 2:
		push_error("DB.override_def: sciezka '%s' ma byc 'kategoria/id'" % path)
		return false
	var res := get_def(StringName(parts[0]), StringName(parts[1]))
	if res == null:
		return false
	if not field in res:
		push_error("DB.override_def: %s nie ma pola '%s'" % [path, field])
		return false
	res.set(field, value)
	return true


func _load_list(path: String, key: String) -> Array:
	if not FileAccess.file_exists(path):
		return []
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not parsed is Dictionary:
		push_error("DB: %s nie jest obiektem JSON" % path)
		return []
	var list: Variant = (parsed as Dictionary).get(key, [])
	return list if list is Array else []
