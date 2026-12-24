# Sonda stanów zakładek (22.12.2026): najechania, aktywne, inna otwarta, zablokowane + przejazd kursora do filmu.
# Użycie: godot … res://tests/scenes/panel_tab_hover_probe.tscn [--write-movie X.avi --fixed-fps 60] -- [--shots=<kat>]
# `--news` – film: na wszystkich trzech czeka coś nowego (puls i ruch ikon), pod koniec kursor najeżdża na sklep.
# `--clock` – zamiast zakładek kadry zegara panelu (zwykły, mało czasu, dopisany czas, pauza) w obu krojach.
extends "res://tests/scenes/panel_tab_active_probe.gd"

const IDS: Array[StringName] = [&"machines", &"shop", &"alembic"]


func _run() -> void:
	await _wait(0.3)
	_panel = _find(get_tree().root)
	GameAPI.start_life({"seed": 2})
	await _wait(1.0)
	if "--clock" in OS.get_cmdline_user_args():
		await _clock()
		get_tree().quit()
		return
	if "--news" in OS.get_cmdline_user_args():
		await _news_film()
		get_tree().quit()
		return
	if _shots == "":
		await _film()
		get_tree().quit()
		return
	var tabs := _panel.tabs()
	tabs.set_process(false)  # w nowym życiu sklep świeci naprawdę – spoczynek bez sygnału
	for id in IDS:
		tabs.button(id).fresh = false
	_move(Vector2(700, 600))
	await _wait(0.3)
	_shot("rest")
	for id in IDS:
		_move(_center(id))
		await _wait(0.4)
		_shot("hover_%s" % id)
	_press(_center(&"shop"), true)
	await _wait(0.2)
	_shot("press_shop")
	_move(Vector2(700, 600))  # puszczenie poza tabliczką – bez kliku
	await _wait(0.1)
	_press(Vector2(700, 600), false)
	await _wait(0.1)
	for id in IDS:
		tabs.button(id).fresh = true
	for k: Array in [["fresh", 0.0], ["fresh_low", 0.5]]:  # szczyt i dołek pulsu
		await _pulse_at(float(k[1]))
		_shot(k[0])
	for id in IDS:
		_move(_center(id))
		await _wait(0.2)
		await _pulse_at(0.0)
		_shot("fresh_hover_%s" % id)
	_move(Vector2(700, 600))
	Settings.reduce_motion = true
	await _wait(0.2)
	_shot("fresh_still")
	Settings.reduce_motion = false
	for id in IDS:
		tabs.button(id).fresh = false
	tabs.set_process(true)
	for id in IDS:
		_click(_center(id))
		_move(Vector2(700, 600))
		await _wait(1.6)
		_shot("active_%s" % id)
	tabs.set_process(false)  # cały panel: otwarty Alembik, w sklepie czeka nowy towar
	tabs.button(&"shop").fresh = true
	await _wait(0.1)
	await _pulse_at(0.0)
	_shot("panel_new_open")
	tabs.button(&"shop").fresh = false
	tabs.set_process(true)
	tabs.close()
	await _wait(1.4)
	tabs.set_process(false)
	for id in IDS:
		tabs.button(id).disabled = true
	await _wait(0.3)
	_shot("off")
	get_tree().quit()


## Ustawia puls poświaty wszystkich zakładek na część `part` okresu (0 – szczyt, 0.5 – dołek) i czeka na klatkę.
func _pulse_at(part: float) -> void:
	await get_tree().process_frame
	for id in IDS:
		_panel.tabs().button(id)._signal._t = float(TabSignal.PULSE_S[id]) * part
	await RenderingServer.frame_post_draw


func _news_film() -> void:
	_move(Vector2(700, 600))
	_panel.tabs().set_process(false)
	for id in IDS:
		_panel.tabs().button(id).fresh = true
	await _frames(270)
	_move(_center(&"shop"))
	await _frames(90)


## [nazwa, sekundy, stan]
const CLOCK := [
	["a", 598, ""], ["b", 670, ""], ["c", 3598, ""], ["d", 7, "alarm"],
	["e", 130, "gain"], ["f", 130, "pause"],
]


func _clock() -> void:
	var niche := _panel.get_node(^"HourglassNiche") as HourglassNiche
	for tw: bool in [false, true]:
		HourglassNiche.typewriter = tw
		for c: Array in CLOCK:
			var gain := str(c[2]) == "gain"
			Run.sand_ticks = DB.balance.s_to_ticks(float(c[1]) + 0.5)
			if str(c[2]) == "pause":
				Hourglass.push_pause(&"probe")
			await _wait(0.2)
			niche.clear_held()
			if gain:
				niche.release_ticks(0)
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			_shot("clock_%s_%s" % ["typ" if tw else "pix", c[0]])
			if str(c[2]) == "pause":
				Hourglass.pop_pause(&"probe")


func _press(at: Vector2, down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.position = at
	e.global_position = at
	e.pressed = down
	Input.parse_input_event(e)


## Kursor (rysowany – film nie nagrywa systemowego): najechanie po kolei, potem przełączanie trzech zakładek
## i zamknięcie drugim klikiem.
func _film() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 100
	add_child(layer)
	var cur := Polygon2D.new()
	cur.polygon = PackedVector2Array([Vector2(0, 0), Vector2(0, 26), Vector2(7, 20), Vector2(18, 19)])
	cur.color = Pal.BONE
	layer.add_child(cur)
	var out := Vector2(1330, 760)
	var at := out
	var plan := [[0, false], [1, false], [2, false], [0, true], [1, true], [2, true], [2, true]]
	for step: Array in plan:
		var goal := _center(IDS[step[0]]) + Vector2(0, 12)
		for i in 24:
			var p := at.lerp(goal, smoothstep(0.0, 1.0, (i + 1) / 24.0))
			cur.position = p
			_move(p)
			await get_tree().process_frame
		at = goal
		await _frames(18)
		if step[1]:
			_press(at, true)
			await _frames(7)
			_press(at, false)
			await _frames(80)
	for i in 24:
		cur.position = at.lerp(out, smoothstep(0.0, 1.0, (i + 1) / 24.0))
		_move(cur.position)
		await get_tree().process_frame
	await _frames(20)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
