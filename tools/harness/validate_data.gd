# Walidator danych gry (.tres w res://data) dla harnessu (część `dane`).
# Uruchamia go tools/harness/validate_data.py:
#   godot --headless --path . -s res://tools/harness/validate_data.gd
# Wyjście: linie "HARNESS|ERROR|...", "HARNESS|WARN|...", "HARNESS|INFO|...". Kod wyjścia 1 przy błędach.
#
# 1. Każdy plik .tres w data/ się wczytuje; `_validate() -> PackedStringArray` klasy:
#    wpis = błąd, wpis zaczynający się od "UWAGA:" = ostrzeżenie; `id` unikalne w obrębie klasy.
# 2. Autoload `DB` (dostępny dopiero po pierwszej klatce) → `DB.validate()` (lista błędów).
#    Gdy DB nie istnieje – czytelny błąd zamiast crasha.
extends SceneTree

const DATA_DIR := "res://data"

var _errors: int = 0
var _count: int = 0
var _ids: Dictionary = {}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	if DirAccess.dir_exists_absolute(DATA_DIR):
		_walk(DATA_DIR)
	_out("INFO", "zasobów .tres w data/: %d" % _count)
	_check_db()
	quit(1 if _errors > 0 else 0)


func _out(level: String, msg: String) -> void:
	if level == "ERROR":
		_errors += 1
	print("HARNESS|%s|%s" % [level, msg.replace("\n", " ")])


func _walk(dir_path: String) -> void:
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return
	var subs := Array(dir.get_directories())
	subs.sort()
	for sub in subs:
		_walk(dir_path.path_join(sub))
	var files := Array(dir.get_files())
	files.sort()
	for file in files:
		if file.ends_with(".tres"):
			_check(dir_path.path_join(file))


func _check(path: String) -> void:
	_count += 1
	var rel := path.trim_prefix("res://")
	var res := ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE)
	if res == null:
		_out("ERROR", "%s: nie da się wczytać (błędna składnia albo brak klasy/skryptu)" % rel)
		return
	var cls := res.get_class()
	var script := res.get_script() as Script
	if script != null and script.get_global_name() != &"":
		cls = String(script.get_global_name())
	if "id" in res:
		var id := String(res.get("id"))
		var seen: Dictionary = _ids.get_or_add(cls, {})
		if id == "":
			_out("ERROR", "%s: puste id" % rel)
		elif seen.has(id):
			_out("ERROR", "%s: zdublowane id '%s' (%s ma to samo)" % [rel, id, seen[id]])
		seen[id] = rel
	if res.has_method("_validate"):
		var problems: Variant = res.call("_validate")
		if problems is PackedStringArray or problems is Array:
			for msg in problems:
				var s := String(msg)
				if s.begins_with("UWAGA:"):
					_out("WARN", "%s: %s" % [rel, s.trim_prefix("UWAGA:").strip_edges()])
				else:
					_out("ERROR", "%s: %s" % [rel, s])


func _check_db() -> void:
	var db := root.get_node_or_null("DB")
	if db == null:
		_out("ERROR", "brak autoloadu DB (scripts/autoload/db.gd powstaje w M0 – Mechanik)")
		return
	if not db.has_method("validate"):
		_out("ERROR", "autoload DB nie ma metody validate()")
		return
	var result: Variant = db.call("validate")
	var problems: Array = []
	if result is Array or result is PackedStringArray:
		problems = Array(result)
	elif result is Dictionary:
		problems = Array(result.get("errors", []))
		for w in result.get("warnings", []):
			_out("WARN", "DB.validate: %s" % String(w))
	elif result is bool:
		if not result:
			problems = ["DB.validate() zwróciło false"]
	for msg in problems:
		_out("ERROR", "DB.validate: %s" % String(msg))
	_out("INFO", "DB.validate(): %d błędów" % problems.size())
	# Q-095: liczby wpisane na sztywno w opisach (ostrzeżenie, nie błąd).
	if db.has_method("desc_warnings"):
		for w in db.call("desc_warnings"):
			_out("WARN", "DB.desc_warnings: %s" % String(w).trim_prefix("UWAGA:").strip_edges())
