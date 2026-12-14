# Zrzut kontrolny Piwnicy M1 (Grafik): prawdziwa gra (main.tscn) w wybranym stanie, ustawionym wyłącznie
# przez GameAPI (start_life z nadpisaniem + akcje debug). Bez zapisu Meta.
# Użycie: godot --path . res://tests/scenes/cellar_state_probe.tscn --write-movie <out>.png --fixed-fps 5 \
#   --quit-after 20 -- --state=normal|alarm|pause|reduced
extends Node

const MAIN := preload("res://scenes/main/main.tscn")

var _state := "normal"


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--state="):
			_state = a.get_slice("=", 1)
		if a == "--no-tutorial":  # zrzut bez okna samouczka (przyciemnienie + pauza)
			(load("res://scripts/systems/tutorial_system.gd") as GDScript).set(&"modal_enabled", false)
	Save.enabled = false
	Meta.tutorial_flags = {}  # pierwsza kwestia demona na dolnym pasku
	if _state == "reduced":
		Settings.persist = false  # Q-266: sonda/test nie zapisuje pliku gracza
		Settings.reduce_motion = true
	add_child(MAIN.instantiate())
	_setup.call_deferred()


func _setup() -> void:
	match _state:
		"alarm", "reduced":
			GameAPI.start_life({"seed": 1, "overrides": {"hourglass.start_sand": 85}})
			_decide(&"debug_remove_sand")
		"pause":
			GameAPI.start_life({"seed": 1})
			_decide(&"debug_pause")
		_:
			GameAPI.start_life({"seed": 1})


func _decide(id: StringName) -> void:
	for a in GameAPI.available_actions():
		if a["id"] == id:
			GameAPI.decide({"id": id, "params": a["params"]})
			return
