# Start gry: ustawienia, zapis Meta, potem main.tscn. Tryb --sim nie przechodzi przez boot
# (scripts/sim/headless_runner.gd). M12: ostrzezenie o tresciach, intro i menu glowne – scripts/main/main.gd.
extends Node

const MAIN_SCENE := "res://scenes/main/main.tscn"


func _ready() -> void:
	Settings.load_settings()
	Settings.apply()
	Save.load_meta()
	if OS.get_cmdline_user_args().has("--sim"):
		return
	get_tree().change_scene_to_file.call_deferred(MAIN_SCENE)
