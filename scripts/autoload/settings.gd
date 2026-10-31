# Ustawienia gracza -> user://settings.cfg (osobno od zapisu gry). Zmiana: set_value(key, v) -> settings_changed.
# Systemy nie czytaja blood_mode (to sprawa komponentow UI, D51). Wczytuje boot.gd, nie _ready (testy i symulacja
# nie dotykaja pliku gracza). Specyfikacja: docs/mechaniki/API.md §Settings; pelne ustawienia – M12.
extends Node

const PATH := "user://settings.cfg"
const BLOOD_MODES: Array[StringName] = [&"full", &"reduced"]
## D27: domyslnie pelny ekran bez pasow (fractional); integer = opcja.
const SCALE_MODES: Array[StringName] = [&"fractional", &"integer"]
## Klucze dozwolone w set_value (= nazwy pol).
const KEYS: Array[StringName] = [
	&"blood_mode", &"reduce_motion", &"screen_shake", &"volume_master", &"volume_music", &"volume_sfx",
	&"locale", &"fullscreen", &"scale_mode", &"debug_log",
]

var path: String = PATH
## false = set_value nie zapisuje pliku (testy, symulacja).
var persist: bool = true

var blood_mode: StringName = &"full"
var reduce_motion: bool = false
var screen_shake: bool = true
var volume_master: float = 1.0
var volume_music: float = 1.0
var volume_sfx: float = 1.0
var locale: String = "en"
var fullscreen: bool = false
var scale_mode: StringName = &"fractional"
## Dziennik zdarzen do user://logs/<seed>.jsonl w grze z ekranem (M0 §7.7).
var debug_log: bool = false


func to_dict() -> Dictionary:
	var out := {}
	for key: StringName in KEYS:
		var v: Variant = get(key)
		out[String(key)] = String(v) if v is StringName else v
	return out


## Wczytuje plik (brak pliku = wartosci domyslne). Zwraca true, gdy plik byl.
func load_settings() -> bool:
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		return false
	for key: StringName in KEYS:
		if cfg.has_section_key("settings", String(key)):
			_assign(key, cfg.get_value("settings", String(key)))
	return true


func save_settings() -> bool:
	var cfg := ConfigFile.new()
	var d := to_dict()
	for key: String in d:
		cfg.set_value("settings", key, d[key])
	return cfg.save(path) == OK


func reset() -> void:
	blood_mode = &"full"
	reduce_motion = false
	screen_shake = true
	volume_master = 1.0
	volume_music = 1.0
	volume_sfx = 1.0
	locale = "en"
	fullscreen = false
	scale_mode = &"fractional"
	debug_log = false


## Intencja UI: zmienia jedno ustawienie, stosuje i zapisuje. Nieznany klucz = blad, false.
func set_value(key: StringName, value: Variant) -> bool:
	if not KEYS.has(key):
		push_error("Settings.set_value: nieznany klucz '%s'" % key)
		return false
	_assign(key, value)
	apply()
	if persist:
		save_settings()
	var v: Variant = get(key)
	EventBus.emit(&"settings_changed", {"key": String(key), "value": String(v) if v is StringName else v})
	return true


## Stosuje jezyk, okno i skale (w trybie headless okno pomijane). Glosnosci szyn – M12.
func apply() -> void:
	TranslationServer.set_locale(locale)
	if DisplayServer.get_name() == "headless":
		return
	var tree := get_tree()
	if tree != null and tree.root != null:
		tree.root.content_scale_stretch = (
			Window.CONTENT_SCALE_STRETCH_INTEGER if scale_mode == &"integer"
			else Window.CONTENT_SCALE_STRETCH_FRACTIONAL
		)
	var now := DisplayServer.window_get_mode()
	var is_full := now == DisplayServer.WINDOW_MODE_FULLSCREEN or now == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
	if fullscreen != is_full:
		DisplayServer.window_set_mode(
			DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
		)


func _assign(key: StringName, value: Variant) -> void:
	match key:
		&"blood_mode":
			var m := StringName(str(value))
			blood_mode = m if BLOOD_MODES.has(m) else &"full"
		&"scale_mode":
			var s := StringName(str(value))
			scale_mode = s if SCALE_MODES.has(s) else &"fractional"
		&"volume_master", &"volume_music", &"volume_sfx":
			set(key, clampf(float(value), 0.0, 1.0))
		&"locale":
			locale = str(value)
		_:
			set(key, bool(value))
