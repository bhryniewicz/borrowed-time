# Sonda gniazd (27.12.2026): prawdziwa gra i prawdziwa mysz. Zębatka → klik druku → sala z gniazdami i kołem zasięgu →
# klik gniazda; potem drugi zakup i rezygnacja Esc; potem PRZENIEŚ z karty stojącej Maszyny.
#   xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --audio-driver Dummy --path .
#     res://tests/scenes/nests_probe.tscn --write-movie <avi> --fixed-fps 20 -- [--shots=<kat>] [--locale=en] [--rm]
#   --rooms: bez filmu, wskazywanie w sześciu salach (tylko tło), --support: pułapka wspierająca i działająca na salę.
extends Node

const MAIN := preload("res://scenes/main/main.tscn")
const HUB := preload("res://scripts/ui/nests/_hub.gd")
const TRAPS: Array[StringName] = [&"salt_pump", &"exorcism_bell", &"relic_mill", &"sigil_projector"]
const HAND_S := 0.45
const HAND: Array[Vector2] = [Vector2(0, 0), Vector2(0, 30), Vector2(7, 23), Vector2(12, 35), Vector2(17, 33),
	Vector2(12, 21), Vector2(22, 21)]

var _o := {"shots": "", "locale": "pl"}
var _panel: SidePanelJ4
var _nests: HUB
var _at := Vector2(1100, 860)
var _hand := Polygon2D.new()


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		_o[a.trim_prefix("--").get_slice("=", 0)] = a.get_slice("=", 1)
	Save.enabled = false
	Settings.persist = false
	Settings.reduce_motion = _o.has("rm")
	Meta.reset()
	TranslationServer.set_locale(_o["locale"])
	var main := MAIN.instantiate()
	(main.get_node("Debug") as CanvasLayer).visible = false
	add_child(main)
	var top := CanvasLayer.new()
	top.layer = 120
	_hand.polygon = PackedVector2Array(HAND)
	_hand.color = Pal.BONE
	var edge := Line2D.new()
	edge.points = _hand.polygon
	edge.closed = true
	edge.width = 2.0
	edge.default_color = Pal.INK
	_hand.add_child(edge)
	top.add_child(_hand)
	add_child(top)
	RenderingServer.render_loop_enabled = false
	_run.call_deferred()


func _run() -> void:
	GameAPI.decide({"id": "begin_life", "params": {"seed": 11}})
	await _wait(1.0)
	_panel = get_tree().root.find_children("*", "SidePanelJ4", true, false)[0]
	_nests = get_tree().root.find_child("Cellar", true, false).get_node(^"Nests")
	for i in 900:
		await get_tree().process_frame
		if not SceneTransition3D.covering(get_tree()) and not Hourglass.is_paused_by(Hourglass.PAUSE_CLOCK_START) \
				and StartButton.of(self).ready_to_press():
			break
	Run.earn(&"blood", 400, &"probe")
	Run.earn(&"souls", 200, &"probe")
	for t in TRAPS:
		Run.schematics.grant(t, &"debug")
	Run.machines.build(&"fear_condenser", true, 4)
	GameAPI.decide({"id": "schematics_mark_seen", "params": {"ids": Run.schematics.new_ids.duplicate()}})
	await _wait(0.5)
	print("klatka ", Engine.get_process_frames())
	RenderingServer.render_loop_enabled = true
	_mouse(_at)
	await _wait(0.6)
	await _shot("0_sala")
	if _o.has("rooms"):
		await _rooms()
	elif _o.has("support"):
		await _support()
	else:
		await _film()
	get_tree().quit()


func _film() -> void:
	await _open_permit(&"salt_pump", "1_spis")
	await _go(_nest(6))
	await _wait(0.7)
	await _shot("2_wskazanie_brzeg")
	await _go(_nest(4))
	await _wait(0.7)
	await _shot("3_zajete")
	await _go(_nest(1))
	await _wait(1.0)
	await _shot("4_wskazanie")
	print("przed: krew=", Run.blood, " piasek=", Hourglass.sand_s(), " maszyn=", Run.machines.instances.size())
	await _click()
	print("po: krew=", Run.blood, " piasek=", Hourglass.sand_s(), " gniazda=", _slots())
	await _wait(2.4)
	await _shot("5_stoi")
	await _open_permit(&"exorcism_bell", "")
	await _go(_nest(2))
	await _wait(0.9)
	await _shot("6_cala_sala")
	var n := Run.machines.instances.size()
	var blood := Run.blood
	await _key(KEY_ENTER, true)  # Enter stawia tylko po wskazaniu; PLAY i fala stoją
	await _key(KEY_ESCAPE)
	await _wait(0.8)
	print("Esc: maszyn ", n, " -> ", Run.machines.instances.size(), ", krew ", blood, " -> ", Run.blood, ", faza ",
		Run.phase.phase, ", menu=", GameAPI.menu_open)
	await _shot("7_po_esc")
	await _go(_nest(1))
	await _click(true)
	await _wait(1.3)
	var move := _nests.get_tree().root.find_child("Move", true, false)
	await _go((move.get_node(^"Field") as Control).get_global_rect().get_center())
	await _wait(0.4)
	await _shot("8_karta")
	await _click()
	await _wait(1.0)
	await _go(_nest(8))
	await _wait(0.6)
	await _shot("9_przenoszenie_skraj")
	await _go(_nest(0) + Vector2(0, 230))
	await _wait(0.6)
	await _shot("10_przenoszenie")
	await _click()
	print("przeniesiona: ", _slots(), " krew=", Run.blood)
	await _wait(1.2)
	await _shot("11_przeniesiona")


func _rooms() -> void:
	await _open_permit(&"salt_pump", "")
	await _go(_nest(1))
	var hub := get_tree().root.find_child("Transitions", true, false)
	for i in 5:
		hub.call(&"show_floor", i + 1)
		await _wait(0.5)
		await _shot("sala_%d" % (i + 1))
	(get_tree().root.find_child("Floor", true, false) as FloorView).set_art(&"room_floor_abyss_v3")
	await _wait(0.3)
	await _shot("sala_dno")
	_nests.mode.cancel()
	await _wait(0.8)
	await _shot("sala_dno_spokoj")


func _support() -> void:
	await _open_permit(&"relic_mill", "")
	for i: int in [1, 7]:
		await _go(_nest(i))
		await _wait(0.6)
		await _shot("wspiera_%d" % i)


func _open_permit(id: StringName, shot: String) -> void:
	await _go(_panel.tabs().button(&"machines").get_global_rect().get_center())
	await _click()
	await _wait(1.2)
	var ms := _panel.tabs().find_child("MachinesScreen", true, false) as MachinesScreen
	var fam := (DB.machine(id) as MachineDef).family
	if ms.slot(id) == null:
		await _go(ms.family_tab(fam).get_global_rect().get_center())
		await _click()
		await _wait(0.5)
	await _go(ms.build_rect(id).get_center())
	await _wait(0.6)
	if shot != "":
		await _shot(shot)
	await _click()
	for i in 200:
		await get_tree().process_frame
		if _nests.mode.active():
			break
	print("wskazywanie: ", id, " ", _nests.mode.active(), " zasięg=", _nests.mode.radius())
	await _wait(0.8)


func _slots() -> Array:
	return Run.machines.instances.map(func(m: Object) -> String: return "%s@%s" % [m.get(&"def_id"), m.get(&"cells")])


func _nest(i: int) -> Vector2:
	return _nests.mode.nest_rect(i).get_center()


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _go(to: Vector2) -> void:
	var from := _at
	var t := 0.0
	while t < HAND_S:
		await get_tree().process_frame
		t += get_process_delta_time()
		_mouse(from.lerp(to, smoothstep(0.0, 1.0, minf(1.0, t / HAND_S))))
	_mouse(to)
	await get_tree().process_frame


func _mouse(at: Vector2) -> void:
	var m := InputEventMouseMotion.new()
	m.position = at
	m.global_position = at
	m.relative = at - _at
	_at = at
	_hand.position = at
	Input.parse_input_event(m)
	get_viewport().warp_mouse(at)


func _click(twice := false) -> void:
	for i in 2 if twice else 1:
		for down: bool in [true, false]:
			var b := InputEventMouseButton.new()
			b.button_index = MOUSE_BUTTON_LEFT
			b.pressed = down
			b.double_click = i == 1 and down
			b.position = _at
			b.global_position = _at
			Input.parse_input_event(b)
			await get_tree().process_frame


func _key(code: Key, off := false) -> void:
	if off and _nests.mode.over() >= 0:
		_mouse(Vector2(700, 20))  # poza gniazdami Enter nic nie robi
		await get_tree().process_frame
	for down: bool in [true, false]:
		var k := InputEventKey.new()
		k.keycode = code
		k.physical_keycode = code
		k.pressed = down
		Input.parse_input_event(k)
		await get_tree().process_frame


func _shot(n: String) -> void:
	if _o["shots"] == "":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_o["shots"], n])
	print(n)
