# Sonda nagrania ścieżki „New Game” na czystym zapisie: startuje prawdziwy boot.tscn i klika myszą po kolei
# (ostrzeżenie → menu → NEW LIFE → postać → stempel → Piwnica → pierwsza ofiara na Maszynę). Niczego nie ustawia
# w Settings/Meta – czysty stan daje osobny katalog użytkownika (XDG_DATA_HOME). Log kroków: linie `NGP t=…`.
# Użycie: XDG_DATA_HOME=<pusty> xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --path . \
#   res://tests/scenes/new_game_path_probe.tscn --write-movie X.avi --fixed-fps 30 \
#   [-- --locale=pl] [--menu] [--play=<s>] [--shots=<katalog>]
#   --skip-logo – menu od razu gotowe (bez czerni i lotu znaku)
#   --menu – ostrzeżenie już widziane
#   --play – sekundy gry w Piwnicy (0 – koniec po wejściu); --shots – zrzuty kluczowych kroków
extends Node

const BOOT := "res://scenes/main/boot.tscn"
const FPS := 30.0

var _f0 := 0
var _cursor: Polygon2D
var _play_s := 16.0
var _speed := 1.0
var _shots := ""
var _failed := false
var _menu := false


func _ready() -> void:
	# sonda przestaje być bieżącą sceną, żeby przeżyła change_scene_to_file (boot → main)
	_move.call_deferred()


func _move() -> void:
	var tree := get_tree()
	var root := tree.root
	if get_parent() != root:
		get_parent().remove_child(self)
		root.add_child(self)
	if tree.current_scene == self:
		tree.current_scene = null
	_f0 = Engine.get_process_frames()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--locale="):
			Settings.set_value(&"locale", a.get_slice("=", 1))
		elif a.begins_with("--speed="):
			_speed = float(a.get_slice("=", 1))
		elif a.begins_with("--play="):
			_play_s = float(a.get_slice("=", 1))
		elif a.begins_with("--shots="):
			_shots = a.get_slice("=", 1)
		elif a == "--skip-logo":
			MainMenuScreen.skip_intro = true
		elif a == "--menu":
			_menu = true
			Settings.content_warning_seen = true
	var layer := CanvasLayer.new()
	layer.layer = SceneTransition3D.LAYER + 1
	add_child(layer)
	_cursor = Polygon2D.new()
	_cursor.polygon = PackedVector2Array([Vector2(0, 0), Vector2(0, 30), Vector2(8, 23), Vector2(14, 36),
		Vector2(19, 34), Vector2(13, 21), Vector2(23, 21)])
	_cursor.color = Color.WHITE
	var edge := Line2D.new()
	edge.points = _cursor.polygon
	edge.closed = true
	edge.width = 2.0
	edge.default_color = Color.BLACK
	_cursor.add_child(edge)
	_cursor.position = Vector2(1500, 900)
	layer.add_child(_cursor)
	for sig: StringName in [&"screen_changed", &"life_started", &"victim_arrived",
			&"machine_cycle_started", &"menu_opened", &"screen_opened", &"screen_closed"]:
		EventBus.connect(sig, _on_event.bind(sig))
	_log("start boot")
	tree.change_scene_to_file(BOOT)
	_run.call_deferred()


func _on_event(p: Dictionary, sig: StringName) -> void:
	var keep := {}
	for k: String in ["id", "from", "flag", "index", "count", "key", "hint_target", "kind", "character", "machine"]:
		if p.has(k):
			keep[k] = p[k]
	_log("event %s %s" % [sig, keep])


func _log(s: String) -> void:
	print("NGP t=%.2f %s" % [(Engine.get_process_frames() - _f0) / FPS, s])


func _run() -> void:
	# 1. ostrzeżenie o treściach
	var warn := await _wait_for(ContentWarningScreen, 0.1 if _menu else 6.0) as ContentWarningScreen
	if warn != null:
		_log("SCREEN content_warning")
		await _wait(3.0)
		await _press(warn._continue)
	else:
		_log("content_warning NOT shown")
	# 2. menu główne
	var menu := await _wait_for(MainMenuScreen, 5.0) as MainMenuScreen
	if menu == null:
		_log("main_menu NOT shown")
		get_tree().quit()
		return
	_log("SCREEN main_menu; buttons=%s" % [menu._buttons.get_children().map(func(c: Node) -> String: return c.name)])
	await _wait(2.5)  # animacja nabicia logo połyka pierwszy klik
	_shot("1_menu")
	var nl := menu._buttons.get_node_or_null("NewLife") as Control
	await _press(nl)
	_log("clicked NEW LIFE; state=%s between=%s alive=%s" % [GameAPI.state, GameAPI.between_screen, Run.is_alive])
	await _choose_path()
	if _failed:
		_log("STOP: ścieżka przerwana")
		get_tree().quit(1)
		return
	if _play_s <= 0.0:
		await _wait(1.0)
		get_tree().quit()
		return
	# 5. Piwnica + pierwsze decyzje
	var placed := 0
	var play_t := 0.0
	var first_free_t := -1.0
	while play_t < _play_s:
		if first_free_t < 0.0 and Run.is_alive:
			first_free_t = (Engine.get_process_frames() - _f0) / FPS
			_log("FIRST FREE CONTROL sand=%s" % [GameAPI.snapshot().get("sand", "?")])
		# pierwsza decyzja: Maszyna → ofiara
		if placed < 2 and _has_place():
			var m := _first_visible("MachineView")
			var v := _first_visible("Damned")
			if m != null and v != null:
				await _wait(0.8)
				await _click_at(m.get_global_rect().get_center())
				await _wait(0.9)
				v = _first_visible("Damned")
				if v != null:
					await _click_at((v as Damned)._sprite.get_global_rect().get_center())
					placed += 1
					_log("DECISION place attempt %d" % placed)
				await _wait(0.5)
				play_t += 2.2
				continue
		await _wait(0.25)
		play_t += 0.25
	_log("END placed=%d" % placed)
	await _wait(0.5)
	get_tree().quit()


## 4. postać → stempel → Piwnica.
func _choose_path() -> void:
	if not await _confirm_character():
		return
	var guard := 0.0
	while not Run.is_alive and guard < 8.0:
		await _wait(0.1)
		guard += 0.1
	_log("LIFE; alive=%s circle=%s character=%s" % [Run.is_alive, Run.circle, Run.character])
	if not Run.is_alive:
		_fail("życie nie ruszyło")
		return
	await _wait(0.5)
	_shot("3_piwnica")


func _confirm_character() -> bool:
	var cs := await _wait_for(CharacterSelectScreen, 4.0) as CharacterSelectScreen
	if cs == null:
		_fail("brak wyboru postaci")
		return false
	_log("SCREEN character_select; %s" % cs._cur().get("id", ""))
	await _wait(1.6)
	_shot("2_postac")
	await _press(cs.get_node(^"BeginLife") as Control)
	return true


func _fail(s: String) -> void:
	_failed = true
	_log("FAIL " + s)


func _shot(shot_name: String) -> void:
	if _shots == "":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s_%s.png" % [_shots, shot_name, Settings.locale])


func _has_place() -> bool:
	for a in GameAPI.available_actions():
		if a["id"] == &"place_victim" and bool(a.get("enabled", false)):
			return true
	return false


func _first_visible(type_name: String) -> Control:
	for n: Node in get_tree().root.find_children("*", type_name, true, false):
		if n is Control and (n as Control).is_visible_in_tree() and (n as Control).get_global_rect().has_area():
			return n as Control
	return null


func _wait_for(cls: Variant, max_s: float) -> Node:
	var t := 0.0
	while t < max_s:
		var n := _find(cls)
		if n != null and n.is_node_ready():
			return n
		await _wait(0.1)
		t += 0.1
	return null


func _find(cls: Variant) -> Node:
	for n in get_tree().root.find_children("*", "", true, false):
		if is_instance_of(n, cls) and not n.is_queued_for_deletion():
			return n
	return null


func _press(c: Control) -> void:
	if c == null or not is_instance_valid(c):
		_log("press: no control")
		return
	await _click_at(c.get_global_rect().get_center())


func _move_to(at: Vector2) -> void:
	var from := _cursor.position
	for i in 14:
		var k := smoothstep(0.0, 1.0, (i + 1) / 14.0)
		_cursor.position = from.lerp(at, k)
		_motion(_cursor.position)
		await get_tree().process_frame


## Ruch widocznego kursora do punktu (0,45 s) i prawdziwe kliknięcie myszą.
func _click_at(at: Vector2) -> void:
	await _move_to(at)
	await _wait(0.25)
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.position = at
		e.global_position = at
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		get_tree().root.push_input(e)
		_cursor.scale = Vector2(0.8, 0.8) if down else Vector2.ONE
		await _wait(0.08)


func _motion(at: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = at
	e.global_position = at
	get_tree().root.push_input(e)


func _wait(s: float) -> void:
	await get_tree().create_timer(s / _speed).timeout
