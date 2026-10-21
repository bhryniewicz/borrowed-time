# Scena do zrzutow HUD piwnicy (regresja wizualna, nie test GUT).
# Uzycie: godot --path . res://tests/scenes/hud_alarm_shot.tscn --write-movie <plik>.png --fixed-fps 5 --quit-after 3
extends Node

const TEST_REASON := &"test_shot"

## "alarm" – piasek 25 s; "pause" – pauza przy pelnym piasku; "alarm_pause" – oba.
@export var mode: String = "alarm"


func _ready() -> void:
	if mode.begins_with("alarm"):
		Hourglass.add_sand(-155.0, TEST_REASON)
	if mode.ends_with("pause"):
		Hourglass.push_pause(TEST_REASON)


func _exit_tree() -> void:
	if Hourglass.has_pause(TEST_REASON):
		Hourglass.pop_pause(TEST_REASON)
