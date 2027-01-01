# Korzen gry z ekranem: router ekranow, staly krok, F11, Audio, ScreenFX, przeplyw startu i menu (M12).
# M1–M11: po life_settled ekran podsumowania (life_summary) → Kurs udzialow → wybor postaci (przeplyw wg
# GameAPI.between_screen – logika decyduje, router tylko pokazuje). Debug F1–F4, F6–F9 – tylko build debug
# (OS.is_debug_build()), wylacznie przez GameAPI.decide (te same akcje co boty z --allow-debug); w release akcji
# debug nie ma na liscie GameAPI.available_actions().
# M12 – start gry: od razu menu glowne (GameAPI.enter_main_menu). Brak sceny menu = jak M11: od razu zycie.
# Menu pauzy: Esc w zyciu → GameAPI.decide(open_menu) → menu_opened {kind: pause} → ekran pause_menu; RESUME
# (resume) → menu_closed → zdjety. MAIN MENU → zapis + suspend → menu_opened {kind: main}. QUIT → quit_requested →
# get_tree().quit(). CONTINUE (continue_run) → run_loaded → Piwnica. Ekrany UI otwieraja ekrany pomocnicze
# (settings, credits) przez grupe "main": get_tree().call_group(&"main", &"show_screen", &"settings").
extends Node

## M11: sceny ekranow przeplywu (Grafik) – id = GameAPI.SCREEN_*.
const FLOW_SCREENS := {
	&"character_unlock": "res://scenes/screens/character_unlock/character_unlock.tscn",
	&"character_select": "res://scenes/screens/character_select/character_select.tscn",
}
## M12: ekrany menu (Grafik, kamien §5) – id -> scena.
const MENU_SCREENS := {
	&"main_menu": "res://scenes/screens/menu/main_menu.tscn",
	&"pause_menu": "res://scenes/screens/menu/pause_menu.tscn",
	&"settings": "res://scenes/screens/menu/settings.tscn",
	&"credits": "res://scenes/screens/menu/credits.tscn",
}
## Ekrany, ktorych Esc nie zdejmuje w routerze (obsluga w main.gd: pauza → resume, menu glowne – nic).
const ESC_LOCKED: Array[StringName] = [&"main_menu", &"pause_menu",
	&"character_select"]
const DEBUG_KEYS := {
	KEY_F1: &"debug_add_sand", KEY_F2: &"debug_remove_sand", KEY_F3: &"debug_pause", KEY_F4: &"debug_end_life",
	KEY_F6: &"debug_end_life", KEY_F7: &"debug_add_scars", KEY_F9: &"debug_add_crystals",
}
const GROUP_MAIN := &"main"
## Okno samouczka (Grafik): wezel bez argumentow, slucha tutorial_* i czyta snapshot run.tutorial. Brak pliku =
## samouczek wylaczony (GameAPI.tutorial_ui).
const TUTORIAL_HUB := "res://scripts/ui/tutorial/_hub.gd"
## Kurs udzialow nad sztandarem raportu, ktory zostaje pod spodem (z_index ScreenBanner).
const SHARE_TRACK_Z := 20
## Intro (nakladka): raz na profil, przy pierwszej nowej grze, nad gotowym pytaniem o szkolenie / wyborem pracownika.
const INTRO := preload("res://scripts/ui/intro/intro_film.gd")

@onready var router: ScreenRouter = $ScreenRouter

var audio: AudioHub = null
var fx: ScreenFX = null


func _ready() -> void:
	add_to_group(GROUP_MAIN)
	audio = AudioHub.new()
	audio.name = "Audio"
	add_child(audio)
	fx = ScreenFX.new()
	fx.name = "ScreenFX"
	add_child(fx)
	router.register(&"life_summary", "res://scenes/screens/life_summary/life_summary.tscn")
	router.register(GameAPI.SCREEN_SHARE_TRACK, "res://scenes/screens/share_track/share_track.tscn")
	for id: StringName in FLOW_SCREENS:
		router.register(id, FLOW_SCREENS[id])
	for id2: StringName in MENU_SCREENS:
		router.register(id2, MENU_SCREENS[id2])
	router.esc_locked = ESC_LOCKED
	router.show(&"cellar")
	if ResourceLoader.exists(TUTORIAL_HUB):
		add_child((load(TUTORIAL_HUB) as GDScript).new())
		GameAPI.tutorial_ui = true
	GameAPI.clock_ui = DisplayServer.get_name() != "headless"
	EventBus.life_settled.connect(_on_life_settled)
	EventBus.screen_opened.connect(_on_screen_opened)
	EventBus.screen_closed.connect(_on_screen_closed)
	EventBus.life_started.connect(func(_p: Dictionary) -> void: router.back_to_base())
	EventBus.run_loaded.connect(func(_p: Dictionary) -> void: router.back_to_base())
	EventBus.menu_opened.connect(_on_menu_opened)
	EventBus.menu_closed.connect(_on_menu_closed)
	EventBus.quit_requested.connect(func(_p: Dictionary) -> void: get_tree().quit())
	if not Run.is_alive:
		_start_flow()


func _exit_tree() -> void:
	GameAPI.tutorial_ui = false
	GameAPI.clock_ui = false


## Ekran pomocniczy z UI (settings, credits…): get_tree().call_group(&"main", &"show_screen", id).
func show_screen(id: StringName, args: Dictionary = {}) -> void:
	router.show(id, args)


func close_screen() -> void:
	router.back()


## Start gry: menu glowne; brak sceny menu – od razu zycie (jak M11).
func _start_flow() -> void:
	# Intro (plansza studia, scripts/ui/studio_intro.gd) gra przed ta scena, przy kazdym starcie gry – wola je boot.gd.
	if _has_scene(&"main_menu"):
		GameAPI.enter_main_menu()
		return
	_start_life_now()


func _start_life_now() -> void:
	var life_seed := Rng.random_seed()
	if Settings.debug_log:
		EventBus.enable_log("user://logs/%d.jsonl" % life_seed)
	GameAPI.decide({"id": "begin_life", "params": {"seed": life_seed}})


func _has_scene(id: StringName) -> bool:
	return MENU_SCREENS.has(id) and ResourceLoader.exists(String(MENU_SCREENS[id]))


func _on_menu_opened(p: Dictionary) -> void:
	var kind := StringName(str(p.get("kind", "")))
	if kind == GameAPI.MENU_MAIN:
		router.back_to_base()
		router.show(&"main_menu")
	elif kind == GameAPI.MENU_PAUSE:
		router.show(&"pause_menu")


func _on_menu_closed(p: Dictionary) -> void:
	if StringName(str(p.get("kind", ""))) == GameAPI.MENU_PAUSE:
		while router.current() != &"pause_menu" and router.depth() > 1 and router.current() in MENU_SCREENS:
			router.back()
		if router.current() == &"pause_menu":
			router.back()


func _on_life_settled(summary: Dictionary) -> void:
	if GameAPI.state != GameAPI.STATE_BETWEEN_LIVES:
		return
	if str(summary.get("outcome", "")) == LevelSystem.OUTCOME_ABANDONED:
		router.back_to_base()  # menu pauzy albo glowne z drukiem porzucenia
		if GameAPI.between_screen == GameAPI.SCREEN_LIFE_SUMMARY:
			_new_job_after_abandon.call_deferred()
			return
	router.show(&"life_summary", summary)
	if GameAPI.between_screen == GameAPI.SCREEN_CHARACTER_UNLOCK:
		_show_flow(GameAPI.SCREEN_CHARACTER_UNLOCK, {"character": String(GameAPI.pending_unlocks[0])})


## Zerwane zlecenie (autor 24.12.2026): bez raportu i Udzialow, od razu wybor postaci. Ta sama droga co z menu
## glownego (main_menu -> next_life), wiec wstecz z wyboru postaci wraca do menu. W tej samej klatce, co porzucenie.
func _new_job_after_abandon() -> void:
	if GameAPI.state != GameAPI.STATE_BETWEEN_LIVES:
		return
	GameAPI.decide({"id": "main_menu"})
	GameAPI.decide({"id": "next_life"})


func _on_screen_opened(p: Dictionary) -> void:
	var id := StringName(str(p.get("id", "")))
	if id == GameAPI.SCREEN_SHARE_TRACK:
		_show_share_track()
	elif FLOW_SCREENS.has(id):
		_show_flow(id, p)
	if (id == Run.TutorialSystem.SCREEN_ASK or id == GameAPI.SCREEN_CHARACTER_SELECT) and INTRO.wanted():
		play_intro()


func play_intro() -> void:
	if has_node(^"Intro"):
		return
	var film := INTRO.new()
	film.name = "Intro"
	film.closing.connect(func() -> void:
		Meta.intro_seen = true
		Save.save_meta())
	add_child(film)


func _on_screen_closed(p: Dictionary) -> void:
	var id := StringName(str(p.get("id", "")))
	if id == GameAPI.SCREEN_SHARE_TRACK and router.current() == id:
		router.back()
	elif FLOW_SCREENS.has(id) and router.current() == id:
		router.back()


## Kurs udzialow (24.12.2026, zamiast Akt): dane ze snapshotu; dorysowany do konca -> share_track_seen, strzalka
## wstecz -> close_share_track (logika decyduje: menu albo wybor postaci).
func _show_share_track() -> void:
	var scr := router.show(GameAPI.SCREEN_SHARE_TRACK, ShareTrackSystem.to_json()) as ShareTrackScreen
	if scr == null:
		return
	scr.z_index = SHARE_TRACK_Z
	scr.back_pressed.connect(func() -> void: GameAPI.decide({"id": "close_share_track"}))
	scr.caught_up.connect(func(_shares: int) -> void: _mark_track_seen())
	if not scr.playing():
		_mark_track_seen()  # bez dorysowania ekran zglosil caught_up jeszcze w _ready


func _mark_track_seen() -> void:
	if _listed_enabled(&"share_track_seen"):
		GameAPI.decide({"id": "share_track_seen"})


## Ekran przeplywu M11 (plansza odblokowania, wybor postaci). Brak sceny – ta sama akcja logiki.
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
			GameAPI.decide.call_deferred({"id": "choose_character", "params": {"character": args2["selected"]}})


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
	elif event.is_action_pressed(&"ui_cancel") and router.current() == GameAPI.SCREEN_CHARACTER_SELECT:
		GameAPI.decide({"id": "back_from_characters"})
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"ui_cancel") and GameAPI.between_screen == Run.TutorialSystem.SCREEN_ASK:
		GameAPI.decide({"id": "main_menu"})  # pytanie wroci przy nastepnej nowej grze
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"ui_cancel"):
		# Esc na ekranie bazowym w zyciu = menu pauzy; w menu pauzy = RESUME (router tego ekranu nie zdejmuje).
		var act := &"resume" if GameAPI.menu_open else &"open_menu"
		if Run.is_alive and _listed_enabled(act):
			GameAPI.decide({"id": act})
			get_viewport().set_input_as_handled()


func _listed_enabled(id: StringName) -> bool:
	for a in GameAPI.available_actions():
		if a["id"] == id:
			return bool(a["enabled"])
	return false


## Akcja debug z listy (params z available_actions(), np. krok piasku z balance.json → debug.sand_step_s).
func _debug_decide(id: StringName) -> void:
	for a in GameAPI.available_actions():
		if a["id"] == id:
			GameAPI.decide({"id": id, "params": a["params"]})
			return
