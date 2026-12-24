# Zrzuty i film ekranów przerobionych na styl menu głównego (23.12.2026): twórcy, druk
# „Zerwanie zlecenia”, pole gry w pauzie bez menu. Prawdziwa gra (main.tscn) i akcje GameAPI.
# Użycie: HOME=<scratch> godot --path . tests/scenes/menu_old_probe.tscn --write-movie <out>.png --fixed-fps 5 \
#   --quit-after 15 -- --state=<stan> [--locale=pl] [--motion=reduced]
# Stany: credits, confirm, confirm_film, abandon_film, paused, pause_decision, tour
#   (film: menu → pytanie → twórcy); abandon_film: gra → pauza → menu → druk → raport → wybór postaci.
extends Node

const MAIN := preload("res://scenes/main/main.tscn")

var _state := "credits"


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
	MainMenuScreen.skip_intro = true
	Save.enabled = _state in ["confirm", "confirm_film", "abandon_film", "tour"]
	Save.clear_run(&"test")
	Meta.reset()
	if _state == "tour":  # zapis do pytania o porzucenie, zanim ruszy przepływ startu
		await _saved_life()
	add_child(MAIN.instantiate())
	_after.call_deferred()


func _after() -> void:
	await _wait(0.4)
	match _state:
		"credits":
			get_tree().call_group(&"main", &"show_screen", &"credits")
		"confirm":
			await _saved_life()
			(_find("MainMenuScreen") as MainMenuScreen)._show_confirm()
		"confirm_film":
			await _saved_life()
			await _abandon_film()
		"abandon_film":
			await _start_life()
			await _wait(4.0)
			GameAPI.decide({"id": "open_menu"})
			await _wait(1.0)
			GameAPI.decide({"id": "main_menu"})
			await _abandon_film()
			await _wait(6.5)
			await _press(KEY_ENTER, 4.0)  # raport → Kurs udziałów
			await _press(KEY_ESCAPE, 3.0)
			get_tree().quit()
		"paused":
			await _start_life()
			await _wait(1.0)
			Hourglass.push_pause(&"probe")
		"pause_decision":
			await _start_life()
			Hourglass.push_pause(&"probe")
			GameAPI.decide({"id": "open_menu"})
		"tour":
			await _tour()


func _tour() -> void:
	await _wait(1.6)
	await _press(KEY_DOWN)
	await _press(KEY_ENTER, 1.4)  # pytanie
	await _press(KEY_LEFT)
	await _press(KEY_RIGHT)
	await _press(KEY_ESCAPE, 1.0)
	get_tree().call_group(&"main", &"show_screen", &"credits")
	await _wait(1.8)
	await _press(KEY_ESCAPE, 1.0)


## Druk porzucenia: otwarcie, wskazanie strzałki i pola myszą, klik → stempel → raport → Kurs → wybór postaci.
func _abandon_film() -> void:
	await _wait(0.8)
	var menu := _find("MainMenuScreen") as MainMenuScreen
	menu._on_begin()
	await _wait(1.2)
	for f: Control in [menu._confirm.back, menu._confirm.seal]:
		_mouse(f.get_global_rect().get_center(), false)
		await _wait(0.8)
	_mouse(menu._confirm.seal.get_global_rect().get_center(), true)


func _mouse(at: Vector2, click: bool) -> void:
	var mv := InputEventMouseMotion.new()
	mv.position = at
	mv.global_position = at
	get_viewport().push_input(mv)
	if not click:
		return
	for down: bool in [true, false]:
		var b := InputEventMouseButton.new()
		b.button_index = MOUSE_BUTTON_LEFT
		b.position = at
		b.global_position = at
		b.pressed = down
		get_viewport().push_input(b)


func _saved_life() -> void:
	await _start_life()
	await _wait(0.6)
	GameAPI.decide({"id": "open_menu"})
	GameAPI.decide({"id": "main_menu"})
	await _wait(0.4)


func _start_life() -> void:
	GameAPI.decide({"id": "next_life"})
	GameAPI.decide({"id": "begin_life", "params": {"seed": 7}})
	await _wait(0.3)


func _find(cls: String) -> Node:
	var found := get_tree().root.find_children("*", cls, true, false)
	return found.back() if not found.is_empty() else null


func _press(code: Key, wait := 0.7) -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = down
		get_viewport().push_input(e)
	await _wait(wait)


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout
