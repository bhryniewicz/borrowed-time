# Zapis stanu trwalego (Meta) do user://save.json. Format v1: {"version", "meta", "rng", "settings_hash"}.
# Zapis: po rozliczeniu zycia (GameAPI._settle), przy zakupie perka i resecie drzewa (ScarTreeSystem) i przy
# zamknieciu okna. Meta ma wlasny schemat (Meta.SCHEMA_VERSION 2, migracja w Meta.migrate). Zycie w toku – M12 (D29).
# Symulacja i testy: Save.enabled = false (runner, tests/run.gd). Specyfikacja: docs/mechaniki/API.md §Save.
extends Node

const SAVE_PATH := "user://save.json"
const FORMAT_VERSION := 1

## false = save_meta() nic nie zapisuje (--sim, testy).
var enabled: bool = true
## Biezaca sciezka (testy podmieniaja).
var path: String = SAVE_PATH
## Ostatni problem (pusty = OK).
var last_error: String = ""
## true, gdy plik pochodzi z nowszej wersji gry – nie nadpisujemy go.
var read_only: bool = false


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_meta()


func has_save() -> bool:
	return FileAccess.file_exists(path)


func to_dict() -> Dictionary:
	return {
		"version": FORMAT_VERSION,
		"meta": Meta.to_dict(),
		"rng": Rng.state(),
		"settings_hash": hash(Settings.to_dict()),
	}


## Zapisuje Meta atomowo (.tmp + podmiana). false = wylaczony albo blad (last_error).
func save_meta() -> bool:
	if not enabled:
		return false
	if read_only:
		last_error = "zapis zablokowany: plik z nowszej wersji gry"
		push_warning("Save: " + last_error)
		return false
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		last_error = "nie moge otworzyc %s (%s)" % [tmp, error_string(FileAccess.get_open_error())]
		push_warning("Save: " + last_error)
		return false
	f.store_string(JSON.stringify(to_dict(), "\t"))
	f.close()
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
	var err := DirAccess.rename_absolute(tmp, path)
	if err != OK:
		last_error = "nie moge podmienic %s (%s)" % [path, error_string(err)]
		push_warning("Save: " + last_error)
		return false
	last_error = ""
	return true


## Wczytuje Meta. Brak pliku = swieza Meta, false. Uszkodzony = kopia <path>.bad, swieza Meta, false.
## Wersja nowsza niz FORMAT_VERSION = read_only, Meta bez zmian, false.
func load_meta() -> bool:
	read_only = false
	last_error = ""
	if not FileAccess.file_exists(path):
		Meta.reset()
		return false
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not parsed is Dictionary:
		_quarantine("uszkodzony JSON")
		return false
	var d: Dictionary = parsed
	var version := int(d.get("version", 0))
	if version > FORMAT_VERSION:
		read_only = true
		last_error = "plik w wersji %d, gra obsluguje %d – nie wczytuje i nie nadpisuje" % [version, FORMAT_VERSION]
		push_warning("Save: " + last_error)
		return false
	d = migrate(d, version)
	var meta: Variant = d.get("meta", {})
	if not meta is Dictionary:
		_quarantine("brak slownika meta")
		return false
	var schema := int((meta as Dictionary).get("schema", 1))
	if schema > Meta.SCHEMA_VERSION:
		read_only = true
		last_error = "Meta w schemacie %d, gra obsluguje %d – nie wczytuje i nie nadpisuje" % [schema, Meta.SCHEMA_VERSION]
		push_warning("Save: " + last_error)
		return false
	Meta.load_from_dict(meta)
	var rng_state: Variant = d.get("rng", {})
	if rng_state is Dictionary and not (rng_state as Dictionary).is_empty():
		Rng.restore(rng_state)
	return true


## Migracja do FORMAT_VERSION. Wersja 0 = plik bez pola version (sama Meta na wierzchu).
static func migrate(d: Dictionary, from_version: int) -> Dictionary:
	var out := d.duplicate(true)
	if from_version < 1:
		if not out.has("meta"):
			var meta := out.duplicate(true)
			meta.erase("version")
			out = {"meta": meta}
		out["version"] = 1
	return out


func delete_save() -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)


func _quarantine(reason: String) -> void:
	last_error = "%s – kopia w %s.bad, start ze swieza Meta" % [reason, path]
	push_warning("Save: " + last_error)
	var bad := path + ".bad"
	if FileAccess.file_exists(bad):
		DirAccess.remove_absolute(bad)
	DirAccess.rename_absolute(path, bad)
	Meta.reset()
