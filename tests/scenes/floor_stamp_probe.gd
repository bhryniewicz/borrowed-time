# Sonda „koniec piętra” w prawdziwej grze, bez skrótów w decyzjach: horda padła → druk perka → klik → stempel → „Co
# dalej?” → klik w „Schodzę” → stempel → plansza następnego piętra. Kliknięcia to prawdziwa mysz.
#   xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --audio-driver Dummy --path .
#     --fixed-fps 60 res://tests/scenes/floor_stamp_probe.tscn -- --shots=<kat>
# Opcje: --wave=<n> – po której hordzie planu (4 = środek piętra, dwie karty; 7 = piętro wyczyszczone, sama karta
#   zejścia); --every=<n> – zrzut co n klatek od kliknięcia; --lang=pl|en; --rm.
# Wypisuje: chwila (s od kliknięcia) – stan ekranu, narzędzie, odcisk, piętro, plansza.
extends "res://tests/scenes/phase_hud_probe.gd"

const HUB := preload("res://scripts/ui/transitions/_hub.gd")
const AFTER_S := 0.6
const MAX_S := 8.0

var _hub: HUB


func _setup() -> void:
	_arg.merge({"shots": "", "every": "3"}, false)
	_arg["wave"] = "7" if _arg["wave"] == "1" else _arg["wave"]
	_arg["phase"] = PhaseSystem.PREP_START
	var wave := int(_arg["wave"])
	_arg["wave"] = "1"
	await super._setup()
	DB.balance.override("phase.route.event.enabled", false)
	DB.balance.override("phase.route.shop_every_floors", 0)
	_hub = get_tree().root.find_child("Transitions", true, false) as HUB
	_hud.sign_view.clear()
	RenderingServer.render_loop_enabled = false
	_skip_to(PhaseSystem.REWARD, wave, 1)
	await _choose("perk", _hud.offer.reward, 1)
	await _choose("zejscie", _hud.offer.screen, -1)
	get_tree().quit()


## Czeka na druki, klika `i` (−1 = ostatni) i nagrywa do końca stempla, a przy zejściu do końca planszy.
func _choose(tag: String, s: ChoiceFullscreen, i: int) -> void:
	while s.state != ChoiceFullscreen.St.OPEN:
		await get_tree().process_frame
	await _wait(0.4)
	var f := s.forms()[i]
	_press(f.get_global_transform_with_canvas() * (f.size * Vector2(0.4, 0.5)), false)
	await _wait(0.2)
	await _shot(tag, f, s, 0.0)
	_press(f.get_global_transform_with_canvas() * (f.size * Vector2(0.4, 0.5)), true)
	var t := 0.0
	var gone := -1.0
	var n := 0
	while t < MAX_S:
		await get_tree().process_frame
		t += get_process_delta_time()
		if s.state == ChoiceFullscreen.St.HIDDEN and gone < 0.0:
			gone = t
			await _shot(tag, f, s, t)
		if gone >= 0.0 and (tag == "perk" or t > gone + AFTER_S):
			return
		if n % int(_arg["every"]) == 0:
			await _shot(tag, f, s, t)
		n += 1


func _shot(tag: String, f: Variant, s: ChoiceFullscreen, t: float) -> void:
	var live := is_instance_valid(f) and not (f as Node).is_queued_for_deletion()
	print("%s %.3f %s narzędzie=%s odcisk=%s piętro=%d plansza=%s" % [tag, t, ChoiceFullscreen.St.keys()[s.state],
		live and (f as ChoiceSheet)._tool.visible, live and (f as ChoiceSheet)._print.visible, Run.phase.depth,
		_hub.title.active()])
	if _arg["shots"] == "":
		return
	RenderingServer.render_loop_enabled = true  # poza zrzutami nie rysuje: programowy OpenGL jest wolny
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s_%.3f.png" % [_arg["shots"], tag, t])
	RenderingServer.render_loop_enabled = false


func _press(at: Vector2, click: bool) -> void:
	var m := InputEventMouseMotion.new()
	m.position = at
	m.global_position = at
	Input.parse_input_event(m)
	for down: bool in [true, false] if click else []:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = at
		e.global_position = at
		e.pressed = down
		Input.parse_input_event(e)
