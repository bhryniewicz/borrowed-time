# Zapis/odczyt stanu trwalego (Meta) do user://save.json (M5). Specyfikacja: docs/mechaniki/between_lives.md.
# Format: {"version": FORMAT_VERSION, "meta": Meta.to_dict(), "rng_seed": int, "rng_state": "<int jako tekst>"}.
# Kiedy: wczytanie przy starcie; zapis po rozliczeniu zycia, po zakupie perka, przy zamknieciu okna.
# Biezace zycie NIE jest zapisywane (wyjscie w trakcie zycia = zycie przepada, Meta zostaje; ROBOCZE do M9).
extends Node

const PATH := "user://save.json"
## Plik w testach GUT (zeby testy nie nadpisywaly zapisu gracza).
const TEST_PATH := "user://test_save.json"
const FORMAT_VERSION := 1
## F10 w buildzie debug: wyzerowanie postepu (bez UI do M9).
const DEBUG_RESET_KEY := KEY_F10

## Biezaca sciezka pliku (testy moga ja podmienic).
var path: String = PATH
## Ostatni problem (pusty = OK) – diagnostyka.
var last_error: String = ""
## true, gdy plik ma wersje nowsza niz ta gra – wtedy nie nadpisujemy go.
var read_only: bool = false


func _ready() -> void:
	set_process_unhandled_input(OS.is_debug_build())
	if is_running_tests():
		path = TEST_PATH
		return
	load_game()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_game()


## Czy proces to testy GUT (gut_cmdln.gd w argumentach).
static func is_running_tests() -> bool:
	for a in OS.get_cmdline_args():
		if a.contains("gut_cmdln"):
			return true
	return false


func to_dict() -> Dictionary:
	return {
		"version": FORMAT_VERSION,
		"meta": Meta.to_dict(),
		"rng_seed": Rng.seed_value,
		"rng_state": str(Rng.get_state()),
	}


## Zapisuje Meta (atomowo: plik .tmp, potem podmiana). false = blad (last_error).
func save_game() -> bool:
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


## Wczytuje Meta z pliku. Brak pliku / uszkodzony -> czysta Meta, false.
## Uszkodzony plik trafia do <path>.bad. Wersja nowsza niz FORMAT_VERSION -> false, bez zmian Meta, read_only.
func load_game() -> bool:
	read_only = false
	last_error = ""
	if not FileAccess.file_exists(path):
		Meta.reset()
		Events.meta_loaded.emit()
		return false
	var text := FileAccess.get_file_as_string(path)
	var json := JSON.new()
	var parsed: Variant = json.data if json.parse(text) == OK else null
	if not parsed is Dictionary:
		_quarantine("uszkodzony JSON")
		return false
	var d := parsed as Dictionary
	var version := int(d.get("version", 0))
	if version > FORMAT_VERSION:
		read_only = true
		last_error = "plik w wersji %d, gra obsluguje %d – nie wczytuje i nie nadpisuje" % [version, FORMAT_VERSION]
		push_warning("Save: " + last_error)
		return false
	d = migrate(d)
	var meta: Variant = d.get("meta", {})
	if not meta is Dictionary:
		_quarantine("brak slownika meta")
		return false
	Meta.from_dict(meta as Dictionary)
	if d.has("rng_seed"):
		Rng.set_seed(int(d.rng_seed))
	if d.has("rng_state") and String(str(d.rng_state)).is_valid_int():
		Rng.set_state(String(str(d.rng_state)).to_int())
	Events.meta_loaded.emit()
	return true


## Migracja do FORMAT_VERSION. Wersja 0 = plik bez pola version (sama Meta na wierzchu).
static func migrate(d: Dictionary) -> Dictionary:
	var out := d.duplicate(true)
	var version := int(out.get("version", 0))
	if version < 1:
		if not out.has("meta"):
			var meta := out.duplicate(true)
			meta.erase("version")
			out = {"meta": meta}
		out["version"] = 1
	return out


func delete_save() -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)


## Debug: zeruje postep (Meta), zapisuje czysty plik i zaczyna nowe zycie. Tylko build debug.
func debug_reset() -> void:
	if not OS.is_debug_build():
		return
	read_only = false
	Meta.reset()
	save_game()
	Events.meta_loaded.emit()
	print("Save: debug reset postepu (%s)" % path)
	LifeSystem.start_new_life()


func _unhandled_input(event: InputEvent) -> void:
	if not OS.is_debug_build():
		return
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo or key.keycode != DEBUG_RESET_KEY:
		return
	debug_reset()
	get_viewport().set_input_as_handled()


func _quarantine(reason: String) -> void:
	last_error = "%s – kopia w %s.bad, start z czysta Meta" % [reason, path]
	push_warning("Save: " + last_error)
	var bad := path + ".bad"
	if FileAccess.file_exists(bad):
		DirAccess.remove_absolute(bad)
	DirAccess.rename_absolute(path, bad)
	Meta.reset()
	Events.meta_loaded.emit()
