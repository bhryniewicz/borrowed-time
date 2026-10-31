# Ustawienia gracza -> user://settings.cfg (osobno od zapisu gry; NOWA GRA ich nie kasuje).
# Specyfikacja: docs/mechaniki/game_flow.md (§ Ustawienia). UI zmienia je przez set_value(key, value).
extends Node

signal changed

const PATH := "user://settings.cfg"
const TEST_PATH := "user://test_settings.cfg"
## Klucze dozwolone w set_value (= nazwy pol).
const KEYS: Array[StringName] = [&"master_volume", &"music_volume", &"sfx_volume", &"blood_full",
	&"reduce_motion", &"fullscreen", &"locale"]

var path: String = PATH

var blood_full: bool = true   # false = "Krew: ograniczona"
var reduce_motion: bool = false
var fullscreen: bool = false
## Glosnosci liniowe 0..1 (szyny Master / Music / SFX).
var master_volume: float = 1.0
var music_volume: float = 1.0
var sfx_volume: float = 1.0
var locale: String = "pl"


func _ready() -> void:
	if Save.is_running_tests():
		path = TEST_PATH
	load_settings()
	TranslationServer.set_locale(locale)
	apply()


## Wczytuje plik (brak pliku = wartosci domyslne). Stary klucz audio/volume (M1) -> master_volume.
func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		return
	blood_full = bool(cfg.get_value("content", "blood_full", blood_full))
	reduce_motion = bool(cfg.get_value("display", "reduce_motion", reduce_motion))
	fullscreen = bool(cfg.get_value("display", "fullscreen", fullscreen))
	var legacy: float = float(cfg.get_value("audio", "volume", master_volume))
	master_volume = clampf(float(cfg.get_value("audio", "master_volume", legacy)), 0.0, 1.0)
	music_volume = clampf(float(cfg.get_value("audio", "music_volume", music_volume)), 0.0, 1.0)
	sfx_volume = clampf(float(cfg.get_value("audio", "sfx_volume", sfx_volume)), 0.0, 1.0)
	locale = String(cfg.get_value("general", "locale", locale))


func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("content", "blood_full", blood_full)
	cfg.set_value("display", "reduce_motion", reduce_motion)
	cfg.set_value("display", "fullscreen", fullscreen)
	cfg.set_value("audio", "master_volume", master_volume)
	cfg.set_value("audio", "music_volume", music_volume)
	cfg.set_value("audio", "sfx_volume", sfx_volume)
	cfg.set_value("general", "locale", locale)
	cfg.save(path)
	changed.emit()


## Intencja UI: zmienia jedno ustawienie, stosuje (szyny, okno, jezyk) i zapisuje. Nieznany klucz = blad.
func set_value(key: StringName, value: Variant) -> void:
	if not KEYS.has(key):
		push_error("Settings.set_value: nieznany klucz '%s'" % key)
		return
	match key:
		&"master_volume", &"music_volume", &"sfx_volume":
			set(key, clampf(float(value), 0.0, 1.0))
		&"locale":
			locale = String(value)
			TranslationServer.set_locale(locale)
		_:
			set(key, bool(value))
	apply()
	save_settings()


## Stosuje glosnosci na szynach i tryb okna (w trybie headless okno pomijane).
func apply() -> void:
	AudioBuses.set_linear(AudioBuses.MASTER, master_volume)
	AudioBuses.set_linear(AudioBuses.MUSIC, music_volume)
	AudioBuses.set_linear(AudioBuses.SFX, sfx_volume)
	if DisplayServer.get_name() == "headless":
		return
	var want := DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	var now := DisplayServer.window_get_mode()
	var is_full := now == DisplayServer.WINDOW_MODE_FULLSCREEN or now == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
	if fullscreen != is_full:
		DisplayServer.window_set_mode(want)
