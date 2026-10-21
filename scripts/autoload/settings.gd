# Ustawienia gracza -> user://settings.cfg.
extends Node

signal changed

const PATH := "user://settings.cfg"

var blood_full: bool = true   # false = "Krew: ograniczona"
var reduce_motion: bool = false
var volume: float = 1.0
var locale: String = "pl"


func _ready() -> void:
	load_settings()
	TranslationServer.set_locale(locale)


func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PATH) != OK:
		return
	blood_full = cfg.get_value("content", "blood_full", blood_full)
	reduce_motion = cfg.get_value("display", "reduce_motion", reduce_motion)
	volume = cfg.get_value("audio", "volume", volume)
	locale = cfg.get_value("general", "locale", locale)


func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("content", "blood_full", blood_full)
	cfg.set_value("display", "reduce_motion", reduce_motion)
	cfg.set_value("audio", "volume", volume)
	cfg.set_value("general", "locale", locale)
	cfg.save(PATH)
	changed.emit()
