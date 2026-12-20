# Sonda zakładek prawego panelu (PanelTabs, 17.12.2026): prawdziwa gra (main.tscn), klik myszą (zdarzenia wejścia)
# w MACHINES → Warsztat → Esc, ALEMBIC → BACK, SHOP (jeśli scena istnieje) → Esc. Bez zapisu Meta, bez samouczka.
# Użycie: godot --path . res://tests/scenes/panel_tabs_probe.tscn --write-movie <out>.avi --fixed-fps 60
extends Node

const MAIN := preload("res://scenes/main/main.tscn")

var _t := 0.0
var _steps: Array = []
var _panel: SidePanelJ4


func _ready() -> void:
	(load("res://scripts/systems/tutorial_system.gd") as GDScript).set(&"modal_enabled", false)
	Save.enabled = false
	Settings.persist = false
	Meta.tutorial_flags = {}
	add_child(MAIN.instantiate())
	_setup.call_deferred()
	_steps = [
		[1.0, "hover", &"machines"], [1.6, "click", &"machines"], [4.6, "esc"],
		[6.4, "hover", &"alembic"], [7.0, "click", &"alembic"], [9.6, "back"],
		[11.4, "hover", &"shop"], [12.0, "click", &"shop"], [15.0, "esc"],
		[17.0, "quit"],
	]


func _setup() -> void:
	GameAPI.start_life({"seed": 1})


func _process(delta: float) -> void:
	_t += delta
	while not _steps.is_empty() and _t >= float(_steps[0][0]):
		_run(_steps.pop_front())


func _run(s: Array) -> void:
	if _panel == null:
		_panel = _find(get_tree().root)
	match str(s[1]):
		"hover":
			_move(_btn_center(s[2]))
		"click":
			var at := _btn_center(s[2])
			_move(at)
			_click(at)
		"esc":
			var k := InputEventAction.new()
			k.action = &"ui_cancel"
			k.pressed = true
			Input.parse_input_event(k)
		"back":
			var b := _panel.tabs().find_child("Back", true, false) as Control
			if b != null:
				var at := b.get_global_rect().get_center()
				_move(at)
				_click(at)
		"quit":
			get_tree().quit()


func _btn_center(id: StringName) -> Vector2:
	if _panel == null or _panel.tabs() == null or _panel.tabs().button(id) == null:
		return Vector2.ZERO
	var b := _panel.tabs().button(id)
	return b.get_global_transform_with_canvas() * (b.arch.get_center() + Vector2(0, 40))


func _move(at: Vector2) -> void:
	var m := InputEventMouseMotion.new()
	m.position = at
	m.global_position = at
	Input.parse_input_event(m)


func _click(at: Vector2) -> void:
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = at
		e.global_position = at
		e.pressed = down
		Input.parse_input_event(e)


func _find(n: Node) -> SidePanelJ4:
	if n is SidePanelJ4:
		return n
	for c in n.get_children():
		var r := _find(c)
		if r != null:
			return r
	return null
