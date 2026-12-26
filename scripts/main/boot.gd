# Start gry: ustawienia, zapis Meta, potem main.tscn. Tryb --sim nie przechodzi przez boot
# (scripts/sim/headless_runner.gd). M12: ostrzezenie o tresciach i menu glowne – scripts/main/main.gd.
# Miedzy boot a main.tscn stoi plansza studia (26.12.2026) – sama przechodzi dalej; bez niej w testach i headless.
extends Node

const MAIN_SCENE := "res://scenes/main/main.tscn"
const STUDIO_SCENE := "res://scenes/main/studio_intro.tscn"
const STUDIO := preload("res://scripts/ui/studio_intro.gd")


func _ready() -> void:
	Settings.load_settings()
	Settings.apply()
	Save.load_meta()
	if OS.get_cmdline_user_args().has("--sim"):
		return
	get_tree().change_scene_to_file.call_deferred(first_scene())


static func first_scene() -> String:
	return STUDIO_SCENE if STUDIO.wanted() else MAIN_SCENE
