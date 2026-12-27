# Zapis stanu trwalego (Meta) do user://save.json. Format v1: {"version", "meta", "rng", "settings_hash"}.
# Zapis: po rozliczeniu zycia (GameAPI._settle), po obejrzeniu Kursu udzialow (ShareTrackSystem) i przy
# zamknieciu okna. Meta ma wlasny schemat (Meta.SCHEMA_VERSION, migracja w Meta.migrate).
# M12 (D29) – zycie w toku: osobny plik user://run.json {"version", "life", "tick", "seed", "character", "circle",
# "sand_s", "life_time_s", "meta_schema", "rng", "state"} – state = JSON.from_native({run, hourglass, game_api,
# systems: {nazwa: pola}}) z SaveCodec (kazdy system: pola skryptu). save_run() tylko gdy GameAPI.run_save_block()
# == "" (zycie trwa, bez ekranu/pauzy decyzji – pauza menu dozwolona); inaczej zostaje poprzedni zapis (stan sprzed
# decyzji). Autosave co save.autosave_every_s czasu gry poza pauza (on_tick z Run.tick, zapis call_deferred – poza
# tickiem). clear_run() przy koncu zycia i porzuceniu. Odtworzenie: GameAPI.resume_from_save(d) -> apply_run_dict.
# Symulacja i testy: Save.enabled = false (runner, tests/run.gd) – zadnego pliku, autosave wylaczony.
# Specyfikacja: docs/mechaniki/ustawienia_i_zapis.md §3, API.md §5.
extends Node

const SAVE_PATH := "user://save.json"
const FORMAT_VERSION := 1
## M12: zapis zycia w toku (osobny plik – save_meta go nie nadpisuje).
const RUN_PATH := "user://run.json"
## 2 (22.12.2026): bez drzewka Maszyny – starsze zycie w toku odrzucane (run_dict_problem "version").
## 4 (22.12.2026): bez Kopert, kart, Reki, Paktow do wyboru i samouczka.
## 5 (25.12.2026): bez rzadkich ofiar i Naznaczonych; stawki automatu bitewnego, zycie Maszyn.
## 6 (25.12.2026): Maszyny = pulapki, stwory maja zycie – starsze zycie w toku odrzucane.
## 7 (27.12.2026): gniazda zamiast siatki, stwory na drogach (data/rooms.json).
const RUN_FORMAT_VERSION := 7

## false = save_meta() nic nie zapisuje (--sim, testy).
var enabled: bool = true
## Biezaca sciezka (testy podmieniaja).
var path: String = SAVE_PATH
## Ostatni problem (pusty = OK).
var last_error: String = ""
## true, gdy plik pochodzi z nowszej wersji gry – nie nadpisujemy go.
var read_only: bool = false
## M12: sciezka zapisu zycia (testy podmieniaja; zmiana czysci pamiec podreczna).
var run_path: String = RUN_PATH:
	set(v):
		run_path = v
		_run_cache = null
## Pamiec podreczna read_run() (null = nieznana) – available_actions/menu nie czytaja pliku co klatke.
var _run_cache: Variant = null
## M12: tickow (poza pauza) do nastepnego autosave; 0 = przy pierwszej okazji.
var _autosave_left: int = -1
var _autosave_queued: bool = false


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_on_exit()


## Wyjscie z gry (zamkniecie okna, QUIT): zycie w toku zapisane, jesli wolno (inaczej zostaje ostatni autosave),
## potem Meta.
func save_on_exit() -> void:
	if not save_run(&"exit"):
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
	ShareGambleSystem.resolve(false, ShareGambleSystem.BY_RELOAD)  # gra zamknieta przy ofercie = odmowa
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


# --- M12: zycie w toku (D29) -----------------------------------------------------------------------------------

## Systemy zycia: pola Run z obiektem RefCounted (EffectSystem, MachineSystem…) – korzenie SaveCodec.
static func run_roots() -> Dictionary:
	var out := {}
	for p: Dictionary in Run.get_property_list():
		if int(p["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE == 0:
			continue
		var v: Variant = Run.get(StringName(str(p["name"])))
		if v is RefCounted and v != null:
			out[str(p["name"])] = v
	var sorted := {}
	var names := out.keys()
	names.sort()
	for n: Variant in names:
		sorted[n] = out[n]
	return sorted


## Stan zycia w toku jako slownik JSON (bez plikow). Pauza menu nie trafia do zapisu.
func run_to_dict() -> Dictionary:
	var roots := run_roots()
	var codec := SaveCodec.new(roots)
	var hg := codec.encode_fields(Hourglass)
	var pauses: Dictionary = (hg.get("_pauses", {}) as Dictionary).duplicate()
	pauses.erase(&"menu")
	pauses.erase("menu")
	# Wybor Ocalonego z automatu: pauze wklada UI z powrotem po run_loaded – w zapisie zostalaby wiszaca.
	pauses.erase(Hourglass.PAUSE_REELS_SURVIVOR_ANIM)
	pauses.erase(String(Hourglass.PAUSE_REELS_SURVIVOR_ANIM))
	hg["_pauses"] = pauses
	var systems := {}
	for name: Variant in roots:
		systems[name] = codec.encode_fields(roots[name])
	var state := {
		"run": codec.encode_fields(Run), "hourglass": hg, "systems": systems,
	}
	for e in codec.errors:
		push_warning("Save.run_to_dict: " + e)
	return {
		"version": RUN_FORMAT_VERSION, "life": Run.life_index, "tick": Run.tick_count, "seed": Run.run_seed,
		"character": String(Run.character), "circle": Run.circle, "difficulty": String(Run.difficulty),
		"sand_s": Hourglass.sand_s(),
		"life_time_s": DB.balance.ticks_to_s(Run.life_time_ticks), "meta_schema": Meta.SCHEMA_VERSION,
		"rng": Rng.state(), "state": JSON.from_native(state),
	}


## Odtwarza zycie ze slownika run_to_dict (bez zdarzen – EventBus wyciszony): nowe systemy (Run.start), pola
## z zapisu, Rng. Nie rozlicza poprzedniego zycia. "" = OK, inaczej powod bledu (stan jak po Run.start).
func apply_run_dict(d: Dictionary) -> String:
	var why := run_dict_problem(d)
	if why != "":
		return why
	var state: Variant = JSON.to_native(d["state"])
	if not state is Dictionary:
		return "state"
	var st: Dictionary = state
	# Zapis dawnej gry (bez petli pietra) – nie ma czego wznowic.
	if int(((st.get("systems", {}) as Dictionary).get("phase", {}) as Dictionary).get("depth", 0)) <= 0:
		return "old_game"
	EventBus.mute()
	Rng.set_seed(int(d.get("seed", 0)))
	Hourglass.reset()
	Run.start({"seed": int(d.get("seed", 0)), "life_index": int(d.get("life", 1)),
		"character": str(d.get("character", Meta.DEFAULT_CHARACTER)), "circle": int(d.get("circle", 1)),
		"difficulty": str(d.get("difficulty", ""))})
	Run.tutorial.reset()  # trwala instancja: zapis bez samouczka = nieaktywny
	var roots := run_roots()
	var codec := SaveCodec.new(roots)
	codec.decode_fields(Run, st.get("run", {}))
	codec.decode_fields(Hourglass, st.get("hourglass", {}))
	# D237: zapisy sprzed 14.11 moga miec pauzy ekranow (build, counter...) – nikt ich juz nie zdejmie.
	Hourglass.drop_unknown_pauses()
	var systems: Dictionary = st.get("systems", {})
	for name: Variant in systems:
		if roots.has(str(name)):
			codec.decode_fields(roots[str(name)], systems[name])
	codec.finish()
	Rng.restore(d.get("rng", {}))
	EventBus.unmute()
	for e in codec.errors:
		push_warning("Save.apply_run_dict: " + e)
	return "" if codec.errors.is_empty() else "codec"


## Problem z zapisem zycia ("" = da sie wczytac): wersja, zgodnosc z Meta (to samo zycie), pola.
func run_dict_problem(d: Dictionary) -> String:
	if d.is_empty():
		return "empty"
	if int(d.get("version", 0)) != RUN_FORMAT_VERSION:
		return "version"
	if int(d.get("meta_schema", 0)) > Meta.SCHEMA_VERSION:
		return "meta_schema"
	if int(d.get("life", 0)) != Meta.lives_played + 1:
		return "stale"
	if not d.get("state", null) is Dictionary:
		return "state"
	return ""


## Zapisuje zycie w toku (+ Meta). false = wylaczony, nie wolno teraz (GameAPI.run_save_block) albo blad I/O.
func save_run(reason: StringName = &"manual") -> bool:
	if not enabled or read_only:
		return false
	var block := GameAPI.run_save_block()
	if block != &"":
		return false
	var d := run_to_dict()
	_run_cache = null
	if not _write_atomic(run_path, JSON.stringify(d)):
		return false
	_run_cache = JSON.parse_string(JSON.stringify(d))
	save_meta()
	_autosave_left = _autosave_ticks()
	EventBus.emit(&"run_saved", {"life": Run.life_index, "tick": Run.tick_count, "reason": String(reason),
		"sand_s": Hourglass.sand_s()})
	return true


## Wczytuje zapis zycia i wznawia je (GameAPI.resume_from_save). false = brak/nieaktualny/uszkodzony zapis.
func load_run() -> bool:
	var d := read_run()
	if d.is_empty():
		return false
	return bool(GameAPI.resume_from_save(d).get("ok", false))


## Slownik z pliku zycia ({} = brak albo nieczytelny/nieaktualny).
func read_run() -> Dictionary:
	if not enabled:
		return {}
	if _run_cache is Dictionary:
		var c: Dictionary = _run_cache
		return {} if c.is_empty() or run_dict_problem(c) != "" else c
	_run_cache = {}
	if not FileAccess.file_exists(run_path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(run_path))
	if not parsed is Dictionary:
		return {}
	_run_cache = parsed
	return {} if run_dict_problem(parsed) != "" else parsed


## Jest zapis zycia, ktory da sie kontynuowac (CONTINUE w menu).
func has_run() -> bool:
	return not read_run().is_empty()


## Naglowek zapisu dla menu (CONTINUE): {life, character, circle, difficulty, sand_s, life_time_s} albo {}.
func run_info() -> Dictionary:
	var d := read_run()
	if d.is_empty():
		return {}
	var out := {"life": int(d["life"]), "character": str(d.get("character", "")), "circle": int(d.get("circle", 1)),
		"difficulty": str(d.get("difficulty", "")),
		"sand_s": float(d.get("sand_s", 0.0)), "life_time_s": float(d.get("life_time_s", 0.0))}
	return out


## Usuwa zapis zycia (koniec zycia, porzucenie) -> run_cleared {reason}, gdy plik byl.
func clear_run(reason: StringName = &"life_ended") -> void:
	if not enabled or not FileAccess.file_exists(run_path):
		_run_cache = null
		return
	DirAccess.remove_absolute(run_path)
	_run_cache = null
	EventBus.emit(&"run_cleared", {"reason": String(reason)})


## Autosave: wolane z Run.tick() (poza pauza; czekanie na PLAY liczy sie jak gra). Gdy minie save.autosave_every_s,
## zapis call_deferred (poza tickiem); zablokowany (ekran decyzji) – proba w kolejnych tickach.
func on_tick() -> void:
	if not enabled or Hourglass.is_blocked():
		return
	if _autosave_left < 0:
		_autosave_left = _autosave_ticks()
	if _autosave_left > 0:
		_autosave_left -= 1
		return
	if _autosave_queued or GameAPI.run_save_block() != &"":
		return
	_autosave_queued = true
	_autosave.call_deferred()


func reset_autosave() -> void:
	_autosave_left = _autosave_ticks()


func _autosave() -> void:
	_autosave_queued = false
	if not save_run(&"autosave"):
		_autosave_left = 0


func _autosave_ticks() -> int:
	return maxi(1, DB.balance.s_to_ticks(float(DB.balance.get_value("save.autosave_every_s", 0.0))))


func _write_atomic(target: String, text: String) -> bool:
	var tmp := target + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		last_error = "nie moge otworzyc %s (%s)" % [tmp, error_string(FileAccess.get_open_error())]
		push_warning("Save: " + last_error)
		return false
	f.store_string(text)
	f.close()
	if FileAccess.file_exists(target):
		DirAccess.remove_absolute(target)
	var err := DirAccess.rename_absolute(tmp, target)
	if err != OK:
		last_error = "nie moge podmienic %s (%s)" % [target, error_string(err)]
		push_warning("Save: " + last_error)
		return false
	last_error = ""
	return true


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
