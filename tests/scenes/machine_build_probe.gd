# Sonda wbudowania Maszyny (machine_build_fx.gd) na posadzce sali: trzy różne Maszyny po kolei w swoich gniazdach,
# potem pierwsza z bliska. Po `finished` w tym samym miejscu stoi zwykły MachineView (widać, czy coś przeskakuje).
#   xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --audio-driver Dummy --path .
#     res://tests/scenes/machine_build_probe.tscn --write-movie <avi> [-- --rm --room=room_floor_crypt_v3 --audio=1]
extends Node2D

const FX := preload("res://scripts/ui/machine_build_fx.gd")
const NEST := preload("res://scripts/ui/nests/nest_view.gd")
const MACHINE := preload("res://scenes/ui/components/machine_view.tscn")
const TRAPS: Array[StringName] = [&"salt_pump", &"sigil_projector", &"exorcism_bell"]
const SPOTS: Array[Vector2] = [Vector2(520, 560), Vector2(800, 640), Vector2(1080, 560)]
const PAUSE_S := 0.4
const TAIL_S := 1.0
const ZOOM := 3.0

var _room := &"room_floor_cellar_v3"
var _nests := NEST.new()
var _cells: Array = []
var _views: Array[Node] = []


func _ready() -> void:
	Settings.persist = false
	for a in OS.get_cmdline_user_args():
		if a == "--rm":
			Settings.reduce_motion = true
		elif a == "--audio=1":
			add_child(AudioHub.new())
		elif a.begins_with("--room="):
			_room = StringName(a.get_slice("=", 1))
	add_child(UiAssets.sprite(_room))
	for p in SPOTS:
		_cells.append({"nest": "n", "base_x": p.x, "base_y": p.y, "machine": -1})
	add_child(_nests)
	_run.call_deferred()


func _process(delta: float) -> void:
	_nests.sync(_cells, false, delta)


func _run() -> void:
	await _wait(PAUSE_S)
	for i in TRAPS.size():
		await _build(i, TRAPS[i])
	for v in _views:
		v.queue_free()
	for c: Dictionary in _cells:
		c["machine"] = -1
	scale = Vector2.ONE * ZOOM
	position = get_viewport_rect().size * Vector2(0.5, 0.6) - (SPOTS[1] + Vector2(0, -20)) * ZOOM
	await _wait(PAUSE_S)
	await _build(1, TRAPS[0])
	await _wait(TAIL_S)  # dźwięk wybrzmiewa
	get_tree().quit()


func _build(i: int, id: StringName) -> void:
	_cells[i]["machine"] = i
	var fx := FX.new()
	add_child(fx)
	print("start ", id, " klatka ", Engine.get_process_frames())
	fx.play(SPOTS[i], id)
	await fx.finished
	var v := MACHINE.instantiate() as MachineView
	add_child(v)
	v.setup({"id": i, "def": id})
	v.position = SPOTS[i] - Vector2(MachineView.SIZE.x * 0.5, MachineView.SIZE.y)
	_views.append(v)
	await _wait(PAUSE_S)


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout
