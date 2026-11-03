# Korzen gry z ekranem: router ekranow, staly krok, F11. Otwiera Piwnice i zaczyna zycie (M0: bez menu).
# M1: po life_settled od razu nowe zycie (ekran konca zycia – M3); debug F1 +60 s, F2 −60 s, F3 pauza, F4 koniec
# zycia – tylko build debug, wylacznie przez GameAPI.decide (te same akcje co boty z --allow-debug).
# M3: F6 = koniec zycia z rozliczeniem (jak F4), F7 = +50 Blizn (debug.scars_step). M4: F8 = +1 klucz, F9 = +1 kazdy
# krysztal. Po life_settled ekran
# podsumowania (life_summary) → SCAR TREE (open/close_scar_tree → screen_opened/closed) → BEGIN LIFE (begin_life →
# life_started zdejmuje ekrany do Piwnicy). Bez automatycznego restartu (Q-060, zmiana Grafika za zgoda Rezysera).
extends Node

const DEBUG_KEYS := {
	KEY_F1: &"debug_add_sand", KEY_F2: &"debug_remove_sand", KEY_F3: &"debug_pause", KEY_F4: &"debug_end_life",
	KEY_F6: &"debug_end_life", KEY_F7: &"debug_add_scars", KEY_F8: &"debug_add_key", KEY_F9: &"debug_add_crystals",
}

@onready var router: ScreenRouter = $ScreenRouter


func _ready() -> void:
	router.register(&"life_summary", "res://scenes/screens/life_summary/life_summary.tscn")
	router.register(&"scar_tree", "res://scenes/screens/scar_tree/scar_tree.tscn")
	router.show(&"cellar")
	EventBus.life_settled.connect(_on_life_settled)
	EventBus.screen_opened.connect(_on_screen_opened)
	EventBus.screen_closed.connect(_on_screen_closed)
	EventBus.life_started.connect(func(_p: Dictionary) -> void:
		while router.back():
			pass)
	if not Run.is_alive:
		var life_seed := Rng.random_seed()
		if Settings.debug_log:
			EventBus.enable_log("user://logs/%d.jsonl" % life_seed)
		GameAPI.start_life({"seed": life_seed})


func _on_life_settled(summary: Dictionary) -> void:
	if GameAPI.state == GameAPI.STATE_BETWEEN_LIVES:
		router.show(&"life_summary", summary)


func _on_screen_opened(p: Dictionary) -> void:
	if str(p.get("id", "")) == String(GameAPI.SCREEN_SCAR_TREE):
		router.show(&"scar_tree")


func _on_screen_closed(p: Dictionary) -> void:
	if str(p.get("id", "")) == String(GameAPI.SCREEN_SCAR_TREE) and router.current() == &"scar_tree":
		router.back()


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
