# Sonda stanu AKTYWNEJ zakładki (Grafik, 18.12.2026): prawdziwa gra (main.tscn), otwiera kolejno MASZYNY, SKLEP,
# ALEMBIK klikiem myszy i robi kadry pełnego ekranu; potem stany przycisku: zwykły, najechany, aktywny,
# aktywny+najechany, przygaszony, zablokowany, ze znacznikiem (Alembik gotowy) – kadry do przycięcia.
# Użycie: xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --path . \
#   res://tests/scenes/panel_tab_active_probe.tscn -- --shots=<katalog> [--lang=pl] [--tab-style=1|2|3|4]
# `reels_hover` – kursor na bębnach (bez podpowiedzi).
extends Node

const MAIN := preload("res://scenes/main/main.tscn")

var _panel: SidePanelJ4
var _shots := ""
var _lang := "pl"


func _ready() -> void:
	(load("res://scripts/systems/tutorial_system.gd") as GDScript).set(&"modal_enabled", false)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			_shots = a.get_slice("=", 1)
		elif a.begins_with("--lang="):
			_lang = a.get_slice("=", 1)
		elif a.begins_with("--tab-style="):
			PanelTabButton.style = clampi(int(a.get_slice("=", 1)), 1, 4)
	Save.enabled = false
	Settings.persist = false
	Meta.tutorial_flags = {}
	TranslationServer.set_locale(_lang)
	add_child(MAIN.instantiate())
	_run.call_deferred()


func _process(_d: float) -> void:
	for n in find_children("*", "Control", true, false):
		if n is TutorialHint:
			(n as CanvasItem).visible = false


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _run() -> void:
	await _wait(0.3)
	_panel = _find(get_tree().root)
	GameAPI.start_life({"seed": 2})
	for a in GameAPI.available_actions():
		if a["id"] == &"skip_tutorial" and bool(a.get("enabled", false)):
			GameAPI.decide({"id": "skip_tutorial", "params": a.get("params", {})})
	await _wait(1.0)
	var tabs := _panel.tabs()
	_move(Vector2(700, 600))
	await _wait(0.3)
	_shot("st_normal")
	_move(_panel.get_global_transform_with_canvas() * _panel.reels().grid_rect().get_center())
	await _wait(1.5)
	_shot("reels_hover")
	_move(_center(&"shop"))
	await _wait(0.4)
	_shot("st_hover")
	for id: StringName in [&"machines", &"shop", &"alembic"]:
		_click(_center(id))
		_move(Vector2(700, 600))
		await _wait(1.6)
		_shot("open_%s" % id)
	_move(_center(&"alembic"))
	await _wait(0.4)
	_shot("st_active_hover")
	_move(_center(&"machines"))
	await _wait(0.4)
	_shot("st_dim_hover")
	_click(_center(&"alembic"))  # klik w aktywną – zamyka
	_move(Vector2(700, 600))
	await _wait(1.4)
	_shot("closed_by_click")
	print("PROBE open_tab after click on active: '%s'" % tabs.open_tab)
	tabs.button(&"alembic").marked = true
	tabs.button(&"shop").disabled = true
	tabs.set_process(false)
	await _wait(0.3)
	_shot("st_marked_disabled")
	get_tree().quit()


func _center(id: StringName) -> Vector2:
	var b := _panel.tabs().button(id)
	return b.get_global_transform_with_canvas() * b.arch.get_center()


func _move(at: Vector2) -> void:
	var m := InputEventMouseMotion.new()
	m.position = at
	m.global_position = at
	Input.parse_input_event(m)


func _click(at: Vector2) -> void:
	_move(at)
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = at
		e.global_position = at
		e.pressed = down
		Input.parse_input_event(e)


func _shot(n: String) -> void:
	if _shots == "":
		return
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_shots, n])


func _find(n: Node) -> SidePanelJ4:
	if n is SidePanelJ4:
		return n
	for c in n.get_children():
		var r := _find(c)
		if r != null:
			return r
	return null
