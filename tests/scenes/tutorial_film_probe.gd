# Film z całego szkolenia (29.12.2026): ta sama gra i narzędzia co tutorial_probe.gd, ale każdy krok robi prawdziwa mysz
# (rysowany kursor pokazuje, gdzie klika). Między krokami walka jest przewijana (GameAPI.advance), a koniec zlecenia
# przyspiesza skrócony zegar. Wypisuje `F <klatka> <co>` – po tym montuje się film (przerwy do wycięcia: GAP → STEP).
# --blind – cały przebieg bez rysowania (szybka próba); --from=<krok> – rysuje dopiero od tego kroku (montaż z części).
# Użycie: HOME=<osobny> xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --audio-driver Dummy \
#   --path . res://tests/scenes/tutorial_film_probe.tscn --write-movie X.avi --fixed-fps 30 -- [--seed=N] [--shots=…]
extends "res://tests/scenes/tutorial_probe.gd"

const CHAR_S := 0.008  # szybsze pisanie niż w grze
const READ_S := 1.25  # kwestia stoi po napisaniu
const MOVE_S := 0.4
const FF_AFTER_S := 1.2  # tyle zwykłego biegu, potem przewijanie bez rysowania
const FF_TICKS := 12
const END_SAND_S := 2.5
const GAP_MAX := 2500
const ARROW: PackedVector2Array = [Vector2(0, 0), Vector2(0, 34), Vector2(8, 27), Vector2(14, 41), Vector2(20, 38),
	Vector2(14, 25), Vector2(25, 25)]

var _cur: Node2D
var _ff := 40  # FF_AFTER_S w klatkach
var _blind := false
var _dead := {}  # krok -> ile razy klik nic nie dał


func _run() -> void:
	DB.balance.override("ui.tutorial_char_s", CHAR_S)
	_add_cursor()
	_blind = _args.has("blind") or _args.has("from")
	_draw_on(true)
	for d: CanvasLayer in get_tree().root.find_children("Debug", "CanvasLayer", true, false):
		d.visible = false  # licznik ticków tylko dla nas
	await _wait(0.5)
	_ff = roundi(FF_AFTER_S / get_process_delta_time())
	_act([&"next_life"])
	await _wait(0.3)
	_mark("STEP ask")
	await _wait(2.0)
	await _click(_hub().call_screen.ask.choices[0].get_global_rect().get_center())
	_mark("GAP ask")
	for i in GAP_MAX:
		if _hub().call_screen.view == VIEWS.RING:
			break
		await get_tree().process_frame
	_mark("STEP ring")
	await _wait(2.8)
	await _click(_hub().call_screen.buttons[0].get_global_rect().get_center())
	print("KLIK %s ODBIERZ" % ("OK" if Run.tutorial.to_json()["call_state"] == "call" else "NIC"))
	Rng.set_seed(int(_args["seed"]))
	await _film()
	_mark("STEP bye")
	await _wait(3.0)
	_mark("END")
	get_tree().quit()


func _film() -> void:
	var idle := 0
	var gap := false
	while idle < GAP_MAX:
		var t := Run.tutorial.to_json()
		if not t["active"]:
			return
		var id := _id(t)
		if id != "" and int(_dead.get(id, 0)) < 3:
			_draw_on(true)
			if await _settle(id):
				if id == str(_args.get("from", "")):
					_blind = false
					_draw_on(true)
				_mark("STEP " + id)
				gap = false
				idle = 0
				await _wait(READ_S)
				if _id(Run.tutorial.to_json()) == id:
					await _do(id)
				continue
		if not gap:
			gap = true
			_mark("GAP")
		idle += 1
		if idle > _ff and Run.is_alive and _running():
			_draw_on(false)
			GameAPI.advance(FF_TICKS)
		if idle > _ff and idle % 30 == 0 and Run.is_alive and not _running() and id == "" \
				and not _hub().targets.game_busy():
			print("AKCJA bez kroku: ", _act(ANY), " faza=", Run.phase.phase)
		await get_tree().process_frame
	print("UTKNELO ", Run.tutorial.to_json())


static func _id(t: Dictionary) -> String:
	return str(t["aside"]) if t["aside"] != "" else (str(t["step"]) if t["text_key"] != "" else "")


static func _running() -> bool:
	return String(Run.phase.phase) in ["wave", "horde"]


func _do(id: String) -> void:
	var t := Run.tutorial.to_json()
	var hub := _hub()
	if not bool(t["next_enabled"]) and (id == "fight" or id == "a_spell" or id == "a_alarm"):
		await _until(id)
		return
	var part := str(hub._part)
	await _press(id, t)
	var now := Run.tutorial.to_json()
	if _id(now) == id and str(hub._part) == part:
		_dead[id] = int(_dead.get(id, 0)) + 1
		if _dead[id] == 3:
			print("AKCJA zamiast kliku: ", id, " ", _act(DO.get(id, ANY)))
	if id == "rules" and _id(now) != id:
		await _end_life()


## Krok bez klikania: walka biegnie, po chwili przewijana.
func _until(id: String) -> void:
	for i in GAP_MAX:
		if _id(Run.tutorial.to_json()) != id:
			_draw_on(true)
			return
		if i == _ff:
			_mark("GAP " + id)
		if i > _ff:
			_draw_on(false)
			GameAPI.advance(2)
		await get_tree().process_frame


## Koniec zlecenia: gracz zaczyna falę, a zegar ma już tylko chwilę.
func _end_life() -> void:
	_mark("GAP koniec")
	for i in 300:
		await get_tree().process_frame
		if not _hub().targets.game_busy() and not _hub().targets._play().is_empty():
			break
	await _click((_hub().targets._play()[0] as Rect2).get_center())
	for i in 200:
		await get_tree().process_frame
		if _running() and not _hub().targets.game_busy():
			break
	print("PLAY po rules: faza=", Run.phase.phase)
	Run.sand_ticks = DB.balance.s_to_ticks(END_SAND_S)
	_mark("CLOCK")


## Przewijanie i tak wypada z filmu – obraz stoi, a maszyna nie liczy klatek na darmo.
func _draw_on(want: bool) -> void:
	var on := want and not _blind
	if RenderingServer.render_loop_enabled != on:
		RenderingServer.render_loop_enabled = on


func _mark(what: String) -> void:
	print("F %d %s" % [Engine.get_process_frames(), what])


func _add_cursor() -> void:
	var top := CanvasLayer.new()
	top.layer = 128
	add_child(top)
	_cur = Node2D.new()
	_cur.position = Vector2(960, 700)
	_cur.draw.connect(func() -> void:
		_cur.draw_colored_polygon(ARROW, Pal.BONE)
		_cur.draw_polyline(ARROW + PackedVector2Array([ARROW[0]]), Pal.VOID, 3.0))
	top.add_child(_cur)


## Kursor dojeżdża do celu (gra dostaje ruch myszy), dopiero potem klik.
func _click(at: Vector2) -> void:
	var from := _cur.position
	var n := maxi(1, roundi(MOVE_S / get_process_delta_time()))
	for i in n:
		_cur.position = from.lerp(at, smoothstep(0.0, 1.0, float(i + 1) / n))
		var mv := InputEventMouseMotion.new()
		mv.position = _cur.position
		mv.global_position = _cur.position
		Input.parse_input_event(mv)
		await get_tree().process_frame
	_cur.scale = Vector2.ONE * 0.8
	await super(at)
	_cur.scale = Vector2.ONE
