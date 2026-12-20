# Zrzut kontrolny nowych ofiar (Grafik, 19.12.2026): prawdziwa gra (main.tscn), Heretyk i Handlarz przy pierścieniach
# obok istniejących ofiar (Ksiądz + losowa) – porównanie skali. Ofiary przez ChuteSystem.summon + shuffle_rings
# (kolejka przyzwań jak karty M8). Bez zapisu Meta.
# Użycie: godot --path . res://tests/scenes/victims_new_probe.tscn --write-movie <out>.png --fixed-fps 5 --quit-after 8
extends Node

const MAIN := preload("res://scenes/main/main.tscn")


func _ready() -> void:
	Save.enabled = false
	Meta.tutorial_flags = {}
	Settings.persist = false
	(load("res://scripts/systems/tutorial_system.gd") as GDScript).set(&"modal_enabled", false)  # bez okna samouczka
	add_child(MAIN.instantiate())
	_setup.call_deferred()


func _setup() -> void:
	GameAPI.start_life({"seed": 3})
	for w: StringName in [&"special_heretic", &"special_priest", &"special_peddler", &"medium"]:
		Run.chute.summon(w, 1.0, &"probe")
	Run.chute.shuffle_rings(&"probe")
	Meta.tutorial_flags = {}
