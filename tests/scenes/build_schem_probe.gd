# Sonda Warsztat → schematy (17.12.2026): MACHINES w prawym panelu → Warsztat, klik w kartę Maszyny bez schematu
# (szczegół z ceną schematu i `GET SCHEMATIC ›`), klik w przycisk → Stół kreślarski z zaznaczonym węzłem.
# Użycie: godot --path . res://tests/scenes/build_schem_probe.tscn --write-movie <out>.avi --fixed-fps 30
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
	_steps = [[1.0, "tab"], [3.0, "card"], [4.6, "get"], [7.5, "report"], [8.0, "quit"]]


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
		"tab":
			var b := _panel.tabs().button(&"machines")
			_click(b.get_global_transform_with_canvas() * (b.arch.get_center() + Vector2(0, 40)))
		"card":  # karta z odnośnikiem GET SCHEMATIC – klik w nazwę (nad odnośnikiem)
			var l := _label(get_tree().root, tr("UI_BUILD_GET_SCHEM"), true)
			if l != null:
				_click(l.get_global_rect().get_center() - Vector2(0, 90))
		"get":  # przycisk w panelu szczegółu (ostatni z tym napisem)
			var bs := _buttons(get_tree().root, tr("UI_BUILD_GET_SCHEM"))
			if not bs.is_empty():
				_click((bs.back() as Control).get_global_rect().get_center())
		"report":
			print("PROBE screens=", Run.screens)
		"quit":
			get_tree().quit()


func _label(n: Node, text: String, first: bool) -> Label:
	if n is Label and (n as Label).text == text and (n as Label).is_visible_in_tree():
		return n
	for c in n.get_children():
		var r := _label(c, text, first)
		if r != null:
			return r
	return null


func _buttons(n: Node, text: String) -> Array:
	var out: Array = []
	if n is Button and (n as Button).text == text and (n as Button).is_visible_in_tree():
		out.append(n)
	for c in n.get_children():
		out.append_array(_buttons(c, text))
	return out


func _click(at: Vector2) -> void:
	var m := InputEventMouseMotion.new()
	m.position = at
	m.global_position = at
	Input.parse_input_event(m)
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
