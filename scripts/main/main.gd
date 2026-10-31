# Korzen gry z ekranem: router ekranow, staly krok, F11. Otwiera Piwnice i zaczyna zycie (M0: bez menu).
extends Node

@onready var router: ScreenRouter = $ScreenRouter


func _ready() -> void:
	router.show(&"cellar")
	if not Run.is_alive:
		var life_seed := Rng.random_seed()
		if Settings.debug_log:
			EventBus.enable_log("user://logs/%d.jsonl" % life_seed)
		GameAPI.start_life({"seed": life_seed})


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"toggle_fullscreen"):
		Settings.set_value(&"fullscreen", not Settings.fullscreen)
		get_viewport().set_input_as_handled()
