# Korzen gry z ekranem: router ekranow, staly krok, F11. Otwiera Piwnice i zaczyna zycie (M0: bez menu).
# M1: po life_settled od razu nowe zycie (ekran konca zycia – M3); debug F1 +60 s, F2 −60 s, F3 pauza, F4 koniec
# zycia – tylko build debug, wylacznie przez GameAPI.decide (te same akcje co boty z --allow-debug).
extends Node

const DEBUG_KEYS := {
	KEY_F1: &"debug_add_sand", KEY_F2: &"debug_remove_sand", KEY_F3: &"debug_pause", KEY_F4: &"debug_end_life",
}

@onready var router: ScreenRouter = $ScreenRouter


func _ready() -> void:
	router.show(&"cellar")
	EventBus.life_settled.connect(_on_life_settled)
	if not Run.is_alive:
		var life_seed := Rng.random_seed()
		if Settings.debug_log:
			EventBus.enable_log("user://logs/%d.jsonl" % life_seed)
		GameAPI.start_life({"seed": life_seed})


func _on_life_settled(_summary: Dictionary) -> void:
	_start_next_life.call_deferred()


func _start_next_life() -> void:
	if not Run.is_alive:
		GameAPI.start_life({"seed": Rng.random_seed()})


func _unhandled_input(event: InputEvent) -> void:
	if OS.is_debug_build() and event is InputEventKey and event.pressed and not event.echo:
		var id: Variant = DEBUG_KEYS.get((event as InputEventKey).keycode, null)
		if id != null:
			_debug_decide(id)
			get_viewport().set_input_as_handled()
			return
	if event.is_action_pressed(&"toggle_fullscreen"):
		Settings.set_value(&"fullscreen", not Settings.fullscreen)
		get_viewport().set_input_as_handled()


## Akcja debug z listy (params z available_actions(), np. krok piasku z balance.json → debug.sand_step_s).
func _debug_decide(id: StringName) -> void:
	for a in GameAPI.available_actions():
		if a["id"] == id:
			GameAPI.decide({"id": id, "params": a["params"]})
			return
