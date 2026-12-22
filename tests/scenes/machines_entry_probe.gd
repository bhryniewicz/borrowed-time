# Sonda wejścia do MASZYN (Grafik 22.12.2026): prawdziwa gra (main.tscn), prawdziwa mysz i klawiatura – kursor jedzie
# do zębatki w prawym dolnym rogu, klik → zakładka MASZYNY, Esc → Piwnica. Bez zapisu Meta, bez samouczka.
# Użycie: godot --path . res://tests/scenes/machines_entry_probe.tscn --write-movie <out>.avi --fixed-fps 30 \
#   -- [--locale=pl] [--open|--idle]   (do zrzutu, kończy --quit-after: --open – od razu otwarta, --idle – sama Piwnica)
extends Node

const MAIN := preload("res://scenes/main/main.tscn")
const START := Vector2(1100, 760)

var _open := false
var _idle := false


func _ready() -> void:
	(load("res://scripts/systems/tutorial_system.gd") as GDScript).set(&"modal_enabled", false)
	Settings.persist = false
	Save.enabled = false
	Meta.tutorial_flags = {}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--locale="):
			Settings.set_value(&"locale", a.get_slice("=", 1))
		elif a == "--open":
			_open = true
		elif a == "--idle":
			_idle = true
	Settings.set_value(&"tutorial_skip", true)
	add_child(MAIN.instantiate())
	_run.call_deferred()


func _run() -> void:
	GameAPI.start_life({"seed": 3})
	Run.earn(&"blood", 900, &"probe")
	Run.earn(&"souls", 100, &"probe")
	Run.scrap = 10
	var tabs := find_children("*", "PanelTabs", true, false)[0] as PanelTabs
	var at := tabs.button(&"machines").get_global_rect().get_center()
	if _idle:
		return
	if _open:
		await get_tree().process_frame
		await _click(at)
		return
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	var c := _Cursor.new()
	layer.add_child(c)
	await _move(c, START, START, 1.0)
	await _move(c, START, at, 0.8)
	await _move(c, at, at, 0.4)
	await _click(at)
	await _move(c, at, at, 0.8)
	await _move(c, at, START, 0.8)
	await _move(c, START, START, 1.2)
	_key(KEY_ESCAPE)
	await _move(c, START, START, 1.6)
	print("PROBE_ENTRY tab=", tabs.open_tab, " screen=", Run.screen())
	get_tree().quit()


func _move(c: Control, from: Vector2, to: Vector2, s: float) -> void:
	var t := 0.0
	while t < s:
		await get_tree().process_frame
		t += get_process_delta_time()
		c.position = from.lerp(to, smoothstep(0.0, 1.0, minf(t / s, 1.0))).round()
		var e := InputEventMouseMotion.new()
		e.position = c.position
		e.global_position = c.position
		Input.parse_input_event(e)


func _click(at: Vector2) -> void:
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = at
		e.global_position = at
		e.pressed = down
		Input.parse_input_event(e)
		await get_tree().process_frame
		await get_tree().process_frame


func _key(code: Key) -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = down
		Input.parse_input_event(e)


## Pikselowa strzałka kursora (tylko film sondy): bone z obrysem void, ×3.
class _Cursor extends Control:
	const ROWS := ["X", "XX", "XOX", "XOOX", "XOOOX", "XOOOOX", "XOOOOOX", "XOOOXXXX", "XOXOX", "XX XOX", "X  XOX",
		"    XX"]

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		for y in ROWS.size():
			var r: String = ROWS[y]
			for x in r.length():
				if r[x] == "X":
					draw_rect(Rect2(x * 3, y * 3, 3, 3), Pal.VOID)
				elif r[x] == "O":
					draw_rect(Rect2(x * 3, y * 3, 3, 3), Pal.BONE)
