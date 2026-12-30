# Sonda przycisku startu (scripts/ui/route/start_button.gd) w prawdziwej grze: czekanie przed falą 1, dymek, klik, fala,
# czekanie przed mini-bossem i bossem. Klika prawdziwą myszą.
#   xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --audio-driver Dummy --path .
#     --fixed-fps 10 res://tests/scenes/start_button_probe.tscn -- --shots=<kat> [--letters=N]
# Film (--write-movie): ... -- --film – kursor najeżdża, klika, fala rusza.
# Cały obieg w jednym wariancie panelu bojowego, bez skracania fal (klik, fala, czekanie, klik):
#   ... -- --shots=<kat> --cycle --variant=old|a|b   (wypisuje OBIEG OK / OBIEG BŁĄD; 60 Dusz dostaje na start)
extends Node

const MAIN := preload("res://scenes/main/main.tscn")
const MAX_STEPS := 4000

var _dir := ""
var _cycle := false
var _film := false
var _letters := 0
var _btn: StartButton


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			_dir = a.get_slice("=", 1)
		elif a.begins_with("--variant="):
			DB.balance.override("ui.battle_panel.variant", a.get_slice("=", 1))
		elif a.begins_with("--letters="):
			_letters = int(a.get_slice("=", 1))
		elif a == "--cycle":
			_cycle = true
		elif a == "--film":
			_film = true
	Save.enabled = false
	Settings.persist = false
	Meta.reset()
	TranslationServer.set_locale("pl")
	add_child(MAIN.instantiate())
	RenderingServer.render_loop_enabled = _film
	_run.call_deferred()


func _run() -> void:
	GameAPI.decide({"id": "begin_life", "params": {"seed": 11}})
	await _wait(1.0)
	_btn = StartButton.of(self)
	Run.phase.wanted.add(_letters)
	await _settled()
	if _film:
		await _start_film()
		get_tree().quit()
		return
	if _cycle:
		await _full_cycle()
		get_tree().quit()
		return
	await _shot("1_czekanie")
	_mouse(_btn.get_global_rect().get_center())
	await _wait(1.2)
	await _shot("2_dymek")
	_click(true)
	await _wait(0.1)
	await _shot("3_wcisniety")
	_click(false)
	await _wait(0.2)
	print("po kliku: ", Run.phase.phase)
	await _shot("4_start")
	await _wait(3.0)
	_mouse(Vector2(700, 600))
	await _shot("5_fala")
	for kind: String in ["horde", "boss"]:
		if not await _until(kind):
			print("nie doszlo do ", kind)
			break
		await _settled()
		_mouse(_btn.get_global_rect().get_center())
		await _wait(1.2)
		await _shot("6_" + kind)
		_mouse(Vector2(700, 600))
	get_tree().quit()


## Klatka startu filmu idzie na stdout – sonda najpierw przechodzi planszę piętra.
func _start_film() -> void:
	var cur := ProbeCursor.add_to(self, Vector2(980, 640))
	print("START ", Engine.get_frames_drawn())
	await _wait(1.0)
	var from := cur.at()
	for i in 31:
		_mouse(from.lerp(_btn.get_global_rect().get_center(), smoothstep(0.0, 1.0, i / 30.0)).round())
		await get_tree().process_frame
	await _wait(1.2)
	_click(true)
	await _wait(0.15)
	_click(false)
	await _wait(4.7)
	print("KONIEC ", Engine.get_frames_drawn(), " ", Run.phase.phase)


## Dwie fale z rzędu samymi kliknięciami; zegar stoi w czekaniu i leci w fali.
func _full_cycle() -> void:
	Run.souls = 60
	for n: int in [1, 2]:
		await _settled()
		var clock: int = Run.sand_ticks
		await _wait(3.0)
		var stood: bool = Run.sand_ticks == clock and Hourglass.is_paused_by(Hourglass.PAUSE_WAVE_READY)
		await _shot("%d_czekanie" % n)
		_mouse(_btn.get_global_rect().get_center())
		await _wait(0.3)
		_click(true)
		await _wait(0.1)
		_click(false)
		if n == 1:
			for i in 7:
				await _shot("%d_przejscie%d" % [n, i])
		await _wait(3.0)
		var ran: bool = Run.sand_ticks < clock and Run.phase.phase == &"wave"
		_mouse(Vector2(700, 600))
		var souls: float = Run.souls
		var pull: Dictionary = GameAPI.decide({"id": "battle_pull"})
		await _wait(0.8)
		await _shot("%d_kreci" % n)
		await _wait(6.0)
		await _shot("%d_fala" % n)
		print("FALA %d: stoi=%s leci=%s pociagniecie=%s Dusze %s->%s" % [n, stood, ran, pull.get("ok"), souls, Run.souls])
		if not stood or not ran:
			print("OBIEG BŁĄD ", Run.phase.phase)
			return
		if not await _wave_over():
			print("OBIEG BŁĄD: po fali %d nie ma czekania, faza %s, zyje %s" % [n, Run.phase.phase, Run.is_alive])
			return
	await _settled()
	await _shot("3_czekanie")
	print("OBIEG OK")


func _wave_over() -> bool:
	for i in MAX_STEPS:
		await get_tree().process_frame
		if bool(Run.phase.play.to_json()["waiting"]):
			return true
		if not Run.is_alive:
			return false
	return false


func _until(kind: String) -> bool:
	for i in MAX_STEPS:
		var play: Dictionary = Run.phase.play.to_json()
		if bool(play["waiting"]) and str(play["next"].get("kind", "")) == kind:
			return true
		if not Run.is_alive:
			break
		if bool(play["waiting"]):
			GameAPI.decide({"id": play["action"]})
		GameAPI.decide({"id": "debug_skip_phase"})
		for a: Dictionary in GameAPI.available_actions():
			if String(a["id"]) in ["pick_reward", "side_deal_decline", "boss_card_done", "descend_floor", "choice_pick"] \
					and a["enabled"]:
				GameAPI.decide({"id": a["id"], "params": a["params"]})
				break
		await get_tree().process_frame
	return false


## Plansza piętra zeszła, czas wpadł do licznika, przycisk stoi.
func _settled() -> void:
	for i in 600:
		await get_tree().process_frame
		if not SceneTransition3D.covering(get_tree()) and not Hourglass.is_paused_by(Hourglass.PAUSE_CLOCK_START) \
				and _btn.ready_to_press():
			break
	await _wait(0.6)


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _mouse(at: Vector2) -> void:
	var m := InputEventMouseMotion.new()
	m.position = at
	m.global_position = at
	m.relative = Vector2.ONE
	Input.parse_input_event(m)
	get_viewport().warp_mouse(at)


func _click(down: bool) -> void:
	var b := InputEventMouseButton.new()
	b.button_index = MOUSE_BUTTON_LEFT
	b.pressed = down
	b.position = _btn.get_global_rect().get_center()
	b.global_position = b.position
	Input.parse_input_event(b)


func _shot(n: String) -> void:
	RenderingServer.render_loop_enabled = true
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_dir, n])
	RenderingServer.render_loop_enabled = false  # programowy OpenGL jest wolny
	print(n, " ", Run.phase.phase, " ", Run.phase.play.to_json())
