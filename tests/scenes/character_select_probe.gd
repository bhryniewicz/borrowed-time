# Nagranie wyboru postaci „Szereg skazańców” (Grafik, 18.12.2026) na prawdziwym stanie: gra (main.tscn), Meta jak
# w makiecie (3 z 5 odblokowane), BEGIN z menu → wybór postaci; strzałki w prawo przez wszystkie 5 postaci (w tym
# zablokowane), w lewo, klik w postać z boku, w prawo na Rzeźnika i start życia (Enter).
# Użycie: xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --path . \
#   res://tests/scenes/character_select_probe.tscn --write-movie <out>.avi --fixed-fps 60 -- [--locale=pl] \
#   [--motion=reduced] [--hold=<s>]
extends Node

const MAIN := preload("res://scenes/main/main.tscn")

var _hold := 1.2


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--locale="):
			TranslationServer.set_locale(a.get_slice("=", 1))
		elif a == "--motion=reduced":
			Settings.reduce_motion = true
		elif a.begins_with("--hold="):
			_hold = float(a.get_slice("=", 1))
	Settings.persist = false
	Settings.content_warning_seen = true
	Settings.intro_seen = true
	Settings.tutorial_skip = true
	Save.enabled = false
	Meta.reset()
	Meta.tutorial_flags = {}
	Meta.scars = 34
	Meta.best_years = 9
	Meta.best_life_s = 312
	Meta.lives_played = 2
	Meta.characters_unlocked = [&"condemned", &"butcher", &"penitent"] as Array[StringName]
	Meta.character_goals = {"recruited_total": 6, "lives_by_character": {"condemned": 1, "penitent": 1}}
	add_child(MAIN.instantiate())
	_run.call_deferred()


func _run() -> void:
	await _wait(0.3)
	for a: Dictionary in GameAPI.available_actions():
		if a["id"] == &"next_life" and a.get("enabled", true):
			GameAPI.decide({"id": "next_life"})
			break
	await _wait(0.6)
	print("probe character_select: screen=%s" % GameAPI.between_screen)
	await _wait(_hold)
	for i in 5:  # pełne koło w prawo: Rzeźnik, Pokutnik, Hazardzista (zabl.), Zegarmistrz (zabl.), Skazaniec
		_key(KEY_RIGHT)
		await _wait(_hold)
	_key(KEY_LEFT)
	await _wait(_hold)
	_click(Vector2(1280, 420))  # postać po prawej (Skazaniec)
	await _wait(_hold)
	_key(KEY_RIGHT)  # Rzeźnik
	await _wait(_hold)
	_key(KEY_ENTER)
	await _wait(1.5)
	print("probe character_select: after begin screen=%s alive=%s char=%s" % [GameAPI.between_screen, Run.is_alive,
		Run.character])
	get_tree().quit()


func _key(k: Key) -> void:
	for pressed in [true, false]:
		var e := InputEventKey.new()
		e.keycode = k
		e.physical_keycode = k
		e.pressed = pressed
		Input.parse_input_event(e)


func _click(p: Vector2) -> void:
	for pressed in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = p
		e.global_position = p
		e.pressed = pressed
		Input.parse_input_event(e)


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout
