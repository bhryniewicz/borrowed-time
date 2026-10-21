# Walidator i eksporter danych gry (.tres w res://data) dla harnessu.
# Uruchamia go tools/harness/validate_data.py:
#   godot --headless --path . --script res://tools/harness/validate_data.gd -- [--export <plik.json>]
# Wyjscie: linie "HARNESS|ERROR|...", "HARNESS|WARN|...", "HARNESS|INFO|...".
#
# Sprawdzenia ogolne (dla kazdego zasobu):
#   - plik sie wczytuje,
#   - pole `id` (jesli jest) w snake_case i unikalne w obrebie klasy,
#   - pola `*_key` (String/StringName) istnieja w localization/strings.csv,
#   - pola Texture2D nie sa puste (UWAGA),
#   - metoda `_validate() -> PackedStringArray` klasy: kazdy wpis to blad,
#     wpis zaczynajacy sie od "UWAGA:" to ostrzezenie.
# --export zapisuje wszystkie zasoby jako JSON {klasa: [ {pole: wartosc} ]} dla symulatora balansu.
extends SceneTree

const DATA_DIR := "res://data"
const CSV_PATH := "res://localization/strings.csv"

var _keys: Dictionary = {}
var _ids: Dictionary = {}  # klasa -> {id: sciezka}
var _export: Dictionary = {}
var _count: int = 0
var _snake := RegEx.new()


func _initialize() -> void:
	_snake.compile("^[a-z][a-z0-9_]*$")
	var args := OS.get_cmdline_user_args()
	var export_path := ""
	var i := args.find("--export")
	if i != -1 and i + 1 < args.size():
		export_path = args[i + 1]
	_load_keys()
	if DirAccess.dir_exists_absolute(DATA_DIR):
		_walk(DATA_DIR)
	_out("INFO", "zasobow .tres w data/: %d" % _count)
	if export_path != "":
		var f := FileAccess.open(export_path, FileAccess.WRITE)
		if f == null:
			_out("ERROR", "nie moge zapisac eksportu: %s" % export_path)
		else:
			f.store_string(JSON.stringify(_export, " "))
	quit(0)


func _out(level: String, msg: String) -> void:
	print("HARNESS|%s|%s" % [level, msg.replace("\n", " ")])


func _load_keys() -> void:
	var f := FileAccess.open(CSV_PATH, FileAccess.READ)
	if f == null:
		return
	f.get_csv_line()  # naglowek
	while not f.eof_reached():
		var row := f.get_csv_line()
		if row.size() > 0 and row[0] != "":
			_keys[row[0]] = true


func _walk(dir_path: String) -> void:
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return
	for sub in dir.get_directories():
		_walk(dir_path.path_join(sub))
	for file in dir.get_files():
		if file.ends_with(".tres"):
			_check(dir_path.path_join(file))


func _class_of(res: Resource) -> String:
	var script := res.get_script() as Script
	if script != null and script.get_global_name() != &"":
		return String(script.get_global_name())
	return res.get_class()


func _check(path: String) -> void:
	_count += 1
	var rel := path.trim_prefix("res://")
	var res := ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE)
	if res == null:
		_out("ERROR", "%s: nie da sie wczytac (bledna skladnia albo brak klasy/skryptu)" % rel)
		return
	var cls := _class_of(res)
	var props := _storage_props(res)
	if "id" in props:
		var id := String(res.get("id"))
		if not _snake.search(id):
			_out("ERROR", "%s: id '%s' musi byc snake_case" % [rel, id])
		var seen: Dictionary = _ids.get_or_add(cls, {})
		if seen.has(id):
			_out("ERROR", "%s: zdublowane id '%s' (%s ma to samo)" % [rel, id, seen[id]])
		seen[id] = rel
	for p in props:
		var v: Variant = res.get(p)
		if p.ends_with("_key") and (v is String or v is StringName):
			if String(v) == "":
				_out("ERROR", "%s: puste pole %s" % [rel, p])
			elif not _keys.has(String(v)):
				_out("ERROR", "%s: klucz '%s' (%s) nie istnieje w localization/strings.csv" % [rel, v, p])
		elif props[p] == TYPE_OBJECT and _is_texture_prop(res, p) and v == null:
			_out("WARN", "%s: puste pole grafiki %s (placeholder? dopisz do listy do narysowania)" % [rel, p])
	if res.has_method("_validate"):
		var problems: PackedStringArray = res.call("_validate")
		for msg in problems:
			if msg.begins_with("UWAGA:"):
				_out("WARN", "%s: %s" % [rel, msg.trim_prefix("UWAGA:").strip_edges()])
			else:
				_out("ERROR", "%s: %s" % [rel, msg])
	var list: Array = _export.get_or_add(cls, [])
	var row := _to_json(res, 0) as Dictionary
	row["_path"] = rel
	list.append(row)


func _storage_props(obj: Object) -> Dictionary:
	var out := {}
	for p in obj.get_property_list():
		if p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and p.usage & PROPERTY_USAGE_STORAGE:
			out[p.name] = p.type
	return out


func _is_texture_prop(obj: Object, prop: String) -> bool:
	for p in obj.get_property_list():
		if p.name == prop:
			return p.hint_string == "Texture2D"
	return false


func _to_json(v: Variant, depth: int) -> Variant:
	if depth > 8:
		return null
	if v is Texture2D:
		return (v as Texture2D).resource_path
	if v is Resource:
		var res := v as Resource
		var d := {"_class": _class_of(res)}
		for p in _storage_props(res):
			d[p] = _to_json(res.get(p), depth + 1)
		return d
	if v is Array:
		var a := []
		for x in v:
			a.append(_to_json(x, depth + 1))
		return a
	if v is Dictionary:
		var d2 := {}
		for k in v:
			d2[str(k)] = _to_json(v[k], depth + 1)
		return d2
	if v is StringName:
		return String(v)
	if v is Color:
		return "#" + (v as Color).to_html(false)
	if v is Vector2 or v is Vector2i:
		return [v.x, v.y]
	return v
