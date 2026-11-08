# Korzen gry z ekranem: router ekranow, staly krok, F11. Otwiera Piwnice i zaczyna zycie (M0: bez menu).
# M1: po life_settled od razu nowe zycie (ekran konca zycia – M3); debug F1 +60 s, F2 −60 s, F3 pauza, F4 koniec
# zycia – tylko build debug, wylacznie przez GameAPI.decide (te same akcje co boty z --allow-debug).
# M3: F6 = koniec zycia z rozliczeniem (jak F4), F7 = +50 Blizn (debug.scars_step). M4: F8 = +1 klucz, F9 = +1 kazdy
# krysztal. Po life_settled ekran
# podsumowania (life_summary) → SCAR TREE (open/close_scar_tree → screen_opened/closed) → BEGIN LIFE (begin_life →
# life_started zdejmuje ekrany do Piwnicy). Bez automatycznego restartu (Q-060, zmiana Grafika za zgoda Rezysera).
# M11: przeplyw postaci i Paktu wg GameAPI.between_screen (logika decyduje, router tylko pokazuje):
# start gry / BEGIN LIFE → next_life → [pact_choice] → [character_select] → begin_life {character};
# po life_settled [character_unlock × n] (screen_opened/closed) → life_summary. Swieze konto: od razu Skazaniec.
# Brak sceny ekranu – krok pomijany przez te same akcje (continue_unlock / begin_life ostatnia postacia)
# z ostrzezeniem; ekran Paktu bez zaslepki (scena M11 Grafika).
extends Node

## M11: sceny ekranow przeplywu (Grafik) – id = GameAPI.SCREEN_*.
const FLOW_SCREENS := {
	&"character_unlock": "res://scenes/screens/character_unlock/character_unlock.tscn",
	&"character_select": "res://scenes/screens/character_select/character_select.tscn",
	&"pact_choice": "res://scenes/screens/pact_choice/pact_choice.tscn",
}
const DEBUG_KEYS := {
	KEY_F1: &"debug_add_sand", KEY_F2: &"debug_remove_sand", KEY_F3: &"debug_pause", KEY_F4: &"debug_end_life",
	KEY_F6: &"debug_end_life", KEY_F7: &"debug_add_scars", KEY_F8: &"debug_add_key", KEY_F9: &"debug_add_crystals",
}

@onready var router: ScreenRouter = $ScreenRouter


func _ready() -> void:
	router.register(&"life_summary", "res://scenes/screens/life_summary/life_summary.tscn")
	router.register(&"scar_tree", "res://scenes/screens/scar_tree/scar_tree.tscn")
	for id: StringName in FLOW_SCREENS:
		router.register(id, FLOW_SCREENS[id])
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
		# M11: swieze konto (1 postac, Krag < V) – next_life startuje od razu Skazancem z tym seedem.
		GameAPI.decide({"id": "next_life", "params": {"seed": life_seed}})


func _on_life_settled(summary: Dictionary) -> void:
	if GameAPI.state != GameAPI.STATE_BETWEEN_LIVES:
		return
	router.show(&"life_summary", summary)
	if GameAPI.between_screen == GameAPI.SCREEN_CHARACTER_UNLOCK:
		_show_flow(GameAPI.SCREEN_CHARACTER_UNLOCK, {"character": String(GameAPI.pending_unlocks[0])})


func _on_screen_opened(p: Dictionary) -> void:
	var id := StringName(str(p.get("id", "")))
	if id == GameAPI.SCREEN_SCAR_TREE:
		router.show(&"scar_tree")
	elif FLOW_SCREENS.has(id):
		_show_flow(id, p)


func _on_screen_closed(p: Dictionary) -> void:
	var id := StringName(str(p.get("id", "")))
	if id == GameAPI.SCREEN_SCAR_TREE and router.current() == &"scar_tree":
		router.back()
	elif FLOW_SCREENS.has(id) and router.current() == id:
		router.back()
	# Ekran Paktu bez wyboru postaci (1 odblokowana) – zycie startuje od razu.
	if id == GameAPI.SCREEN_PACT_CHOICE and GameAPI.between_screen != GameAPI.SCREEN_CHARACTER_SELECT \
			and GameAPI.state == GameAPI.STATE_BETWEEN_LIVES:
		GameAPI.decide({"id": "begin_life"})


## Ekran przeplywu M11 (plansza odblokowania, wybor postaci, wybor Paktu). Brak sceny – ta sama akcja logiki.
func _show_flow(id: StringName, args: Dictionary) -> void:
	var args2 := args.duplicate()
	args2["selected"] = String(CharacterSystem.default_character())
	if ResourceLoader.exists(String(FLOW_SCREENS[id])):
		router.show(id, args2)
		return
	push_warning("main: brak sceny %s – krok %s pominiety akcja logiki" % [FLOW_SCREENS[id], id])
	match id:
		GameAPI.SCREEN_CHARACTER_UNLOCK:
			GameAPI.decide.call_deferred({"id": "continue_unlock"})
		GameAPI.SCREEN_CHARACTER_SELECT:
			GameAPI.decide.call_deferred({"id": "begin_life", "params": {"character": args2["selected"]}})
		# M11: zaślepka wyboru Paktu zdjęta – ScreenPactChoice istnieje (Grafik), gracz wybiera sam.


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
