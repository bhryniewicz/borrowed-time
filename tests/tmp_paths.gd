extends RefCounted
## Sciezki user:// dla testow – osobny katalog na proces (user://test_tmp/<pid>/), zeby dwa procesy Godota
## uruchomione naraz (np. harness + recznie GUT) nie nadpisywaly sobie dziennikow i zapisow.
## tests/run.gd czysci katalog procesu na starcie i przy wyjsciu.

const ROOT := "user://test_tmp"


static func dir() -> String:
	return "%s/%d" % [ROOT, OS.get_process_id()]


## Sciezka pliku testowego w katalogu procesu (katalog tworzony przy pierwszym uzyciu).
static func path(file_name: String) -> String:
	var d := dir()
	if not DirAccess.dir_exists_absolute(d):
		DirAccess.make_dir_recursive_absolute(d)
	return d + "/" + file_name


## Kasuje pliki (pomija nieistniejace).
static func remove(paths: Array) -> void:
	for p: String in paths:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)


## Usuwa katalog procesu razem z zawartoscia (rekurencyjnie).
static func clear() -> void:
	_remove_tree(dir())


static func _remove_tree(d: String) -> void:
	if not DirAccess.dir_exists_absolute(d):
		return
	for sub in DirAccess.get_directories_at(d):
		_remove_tree(d + "/" + sub)
	for f in DirAccess.get_files_at(d):
		DirAccess.remove_absolute(d + "/" + f)
	DirAccess.remove_absolute(d)
