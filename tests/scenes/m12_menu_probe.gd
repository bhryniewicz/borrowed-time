# Zrzuty kontrolne M12 (Grafik): ostrzeżenie, intro, menu główne, ustawienia, pauza, credits, podświetlenie
# samouczka – NA PRAWDZIWYM STANIE: gra (main.tscn) + Settings/Meta ustawione przed startem (bez zapisu pliku
# ustawień) + akcje GameAPI. Zapis życia (menu_save) – tylko z osobnym HOME (user:// w scratchpadzie).
# Użycie: HOME=<scratch>/home godot --path . res://tests/scenes/m12_menu_probe.tscn --write-movie <out>.png \
#   --fixed-fps 5 --quit-after 14 -- --state=<stan> [--locale=pl] [--motion=reduced]
# Stany: warning, warning_pick (wybrana krew ograniczona), intro, intro3 (plansza 3), menu, menu_save (zapisane
#   życie, 3 Kręgi), confirm (BEGIN przy zapisie), settings_game|video|audio|controls, pause, pause_decision
#   (otwarta decyzja – MAIN MENU zablokowane), corner (menu w rogu: najechanie, klik, góra/dół, Esc), center (menu na
#   środku: najechanie, klik w ikonę, najechanie po pozycjach, klik w ikonę),
#   pause_hover (najechana druga pozycja), pause_tour (film: ikona → pozycje myszą → klawiatura → Esc),
#   credits, hint (podświetlenie celu `hourglass`), hint_chute.
extends Node

const MAIN := preload("res://scenes/main/main.tscn")

var _state := "menu"


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--state="):
			_state = a.get_slice("=", 1)
		elif a.begins_with("--locale="):
			Settings.locale = a.get_slice("=", 1)
			TranslationServer.set_locale(Settings.locale)
		elif a == "--motion=reduced":
			Settings.reduce_motion = true
	Settings.persist = false
	Settings.content_warning_seen = not _state.begins_with("warning")
	Settings.intro_seen = not (_state.begins_with("warning") or _state.begins_with("intro"))
	Save.enabled = _state in ["menu_save", "confirm"]
	Save.clear_run(&"test")
	Meta.reset()
	Meta.tutorial_flags = {}
	Meta.scars = 34
	if _state in ["menu_save", "confirm"]:
		Meta.circle_unlocked = 3
	add_child(MAIN.instantiate())
	_after.call_deferred()


func _after() -> void:
	await _wait(0.4)
	if _state in ["pause", "pause_hover", "pause_tour"]:
		await _pause_shots()
		return
	match _state:
		"warning_pick":
			_key(KEY_RIGHT)
		"intro3":
			var s := _find(IntroScreen) as IntroScreen
			if s != null:
				s._show(2)
		"menu_save", "confirm":
			await _start_life()
			await _wait(1.0)
			GameAPI.decide({"id": "open_menu"})
			await _wait(0.2)
			GameAPI.decide({"id": "main_menu"})
			await _wait(0.4)
			if _state == "confirm":
				var m := _find(MainMenuScreen) as MainMenuScreen
				if m != null:
					m._show_confirm()
		"settings_game", "settings_video", "settings_audio", "settings_controls":
			SettingsScreen.last_tab = StringName(_state.get_slice("_", 1))
			get_tree().call_group(&"main", &"show_screen", &"settings")
		"credits":
			get_tree().call_group(&"main", &"show_screen", &"credits")
		"corner":  # 18.12.2026: menu w rogu (HudMenuCorner) – najechanie, klik, nawigacja, Esc
			Settings.tutorial_skip = true
			await _start_life()
			await _wait(1.0)
			var c := get_tree().get_first_node_in_group(HudMenuCorner.GROUP) as Control
			var at := c.get_global_rect().get_center() if c != null else Vector2(1888, 34)
			_mouse(at - Vector2(120, 0))
			await _wait(0.6)
			_mouse(at)
			await _wait(1.4)
			_click(at)
			await _wait(1.4)
			for k: Key in [KEY_DOWN, KEY_DOWN, KEY_DOWN, KEY_UP]:
				_key(k)
				await _wait(0.8)
			_key(KEY_ESCAPE)
		"center":  # 19.12.2026: menu na środku – najechanie na ikonę, klik, najechanie po pozycjach, klik w ikonę
			Settings.tutorial_skip = true
			await _start_life()
			await _wait(1.0)
			var c := get_tree().get_first_node_in_group(HudMenuCorner.GROUP) as Control
			var at := c.get_global_rect().get_center() if c != null else Vector2(1888, 34)
			_mouse(at - Vector2(160, 40))
			await _wait(0.6)
			_mouse(at)
			await _wait(1.2)
			_click(at)
			await _wait(1.2)
			var p := _find(PauseMenuScreen) as PauseMenuScreen
			if p != null:
				for r: Button in p.rows():
					_mouse(r.get_global_rect().get_center())
					await _wait(0.9)
			_mouse(at)
			await _wait(0.8)
			_click(at)
			await _wait(0.6)
			_mouse(at - Vector2(160, 40))
		"pause_decision":
			await _start_life()
			await _wait(0.5)
			Hourglass.push_pause(&"probe")  # dowolna otwarta decyzja – zapis zablokowany
			await _wait(0.3)
			GameAPI.decide({"id": "open_menu"})
		"hint", "hint_chute":
			await _start_life()
			await _wait(0.6)
			EventBus.emit(&"tutorial_hint", {"flag": "PROBE", "target": "hourglass" if _state == "hint" else "chute",
				"ttl_s": 10.0})


func _pause_shots() -> void:
	Settings.tutorial_skip = true
	await _start_life()
	await _wait(1.0)
	var c := get_tree().get_first_node_in_group(HudMenuCorner.GROUP) as Control
	var at := c.get_global_rect().get_center() if c != null else Vector2(1888, 34)
	if _state != "pause_tour":
		GameAPI.decide({"id": "open_menu"})
		await _wait(0.6)
	else:
		_mouse(at)
		await _wait(0.6)
		_click(at)
		await _wait(1.0)
	var p := _find(PauseMenuScreen) as PauseMenuScreen
	if p == null or _state == "pause":
		return
	if _state == "pause_hover":
		_mouse(p.rows()[1].get_global_rect().get_center())
		return
	for r: Button in p.rows():
		_mouse(r.get_global_rect().get_center())
		await _wait(0.7)
	for k: Key in [KEY_UP, KEY_DOWN, KEY_DOWN, KEY_UP]:
		_key(k)
		await _wait(0.6)
	_key(KEY_ESCAPE)


func _start_life() -> void:
	GameAPI.decide({"id": "next_life"})
	GameAPI.decide({"id": "begin_life", "params": {"seed": 7}})
	await _wait(0.3)


func _find(cls: Variant) -> Node:
	for n in get_tree().root.find_children("*", "", true, false):
		if is_instance_of(n, cls):
			return n
	return null


func _key(code: Key) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.pressed = true
	Input.parse_input_event(e)


func _mouse(at: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = at
	e.global_position = at
	get_viewport().push_input(e)


func _click(at: Vector2) -> void:
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.position = at
		e.global_position = at
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		get_viewport().push_input(e)


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout
