# Sonda zakładki MASZYNY (MachinesScreen, 17.12.2026): prawdziwa gra (main.tscn), klik myszą w MACHINES → przegląd
# eksponatów (wybór kilku Maszyn) → BUILD na gotowej → Maszyna bez schematu → ZDOBĄDŹ SCHEMAT › (sklep, półka
# schematów) → Esc (powrót do Piwnicy). Bez zapisu Meta, bez samouczka; zasoby – tylko to, co daje start życia.
# Użycie: godot --path . res://tests/scenes/machines_probe.tscn --write-movie <out>.avi --fixed-fps 30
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
		[1.0, "hover_tab", &"machines"], [1.5, "click_tab", &"machines"],
		[3.2, "hover_m", 1], [3.8, "pick", 1], [5.0, "pick", 5], [6.2, "pick", 9],
		[7.4, "pick_ready"], [8.4, "click", "Build"],
		[10.4, "pick_locked"], [11.6, "click", "GetSchematic"],
		[14.6, "esc"], [16.4, "quit"],
	]


func _setup() -> void:
	GameAPI.start_life({"seed": 1})


func _process(delta: float) -> void:
	_t += delta
	while not _steps.is_empty() and _t >= float(_steps[0][0]):
		_run(_steps.pop_front())


func _screen() -> MachinesScreen:
	return _find_type(get_tree().root, &"MachinesScreen") as MachinesScreen


func _run(s: Array) -> void:
	if _panel == null:
		_panel = _find_type(get_tree().root, &"SidePanelJ4") as SidePanelJ4
	match str(s[1]):
		"hover_tab":
			_move(_btn_center(s[2]))
		"click_tab":
			_click(_btn_center(s[2]))
		"hover_m", "pick":
			var ms := _screen()
			if ms != null:
				var hits := ms.find_children("Hit_*", "", true, false)
				if int(s[2]) < hits.size():
					var at := (hits[int(s[2])] as Control).get_global_rect().get_center()
					if str(s[1]) == "pick":
						_click(at)
					else:
						_move(at)
		"pick_ready", "pick_locked":
			var ms := _screen()
			if ms == null:
				return
			for a: Dictionary in GameAPI.available_actions():
				if a["id"] != &"build_machine":
					continue
				var id := StringName(str(a["params"]["machine"]))
				if (str(s[1]) == "pick_ready") == bool(a.get("enabled", false)) and str(s[1]) == "pick_ready":
					_click_hit(ms, id)
					return
			if str(s[1]) == "pick_locked":
				var have := {}
				for a: Dictionary in GameAPI.available_actions():
					if a["id"] == &"build_machine":
						have[StringName(str(a["params"]["machine"]))] = true
				for h: Node in ms.find_children("Hit_*", "", true, false):
					var id := StringName(h.name.substr(4))
					if not have.has(id):
						_click_hit(ms, id)
						return
		"click":
			var ms := _screen()
			if ms != null:
				var b := ms.find_child(str(s[2]), true, false) as Control
				if b != null:
					_click(b.get_global_rect().get_center())
		"esc":
			var k := InputEventAction.new()
			k.action = &"ui_cancel"
			k.pressed = true
			Input.parse_input_event(k)
		"quit":
			get_tree().quit()


func _click_hit(ms: MachinesScreen, id: StringName) -> void:
	var h := ms.find_child("Hit_%s" % String(id), true, false) as Control
	if h != null:
		_click(h.get_global_rect().get_center())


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
	_move(at)
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = at
		e.global_position = at
		e.pressed = down
		Input.parse_input_event(e)


func _find_type(n: Node, cls: StringName) -> Node:
	var sc := n.get_script() as Script
	if sc != null and sc.get_global_name() == cls:
		return n
	for c in n.get_children():
		var r := _find_type(c, cls)
		if r != null:
			return r
	return null
