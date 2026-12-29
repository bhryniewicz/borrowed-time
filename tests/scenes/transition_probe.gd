# Sonda przejść sal i pięter (scripts/ui/transitions/) w prawdziwej grze: prawdziwa akcja logiki, zrzuty, wyjście.
#   GALLIUM_OVERRIDE_CPU_CAPS=avx xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3
#     --audio-driver Dummy --path . --fixed-fps 60 res://tests/scenes/transition_probe.tscn -- --floor --shots=<kat>
# Opcje: --room (domyślnie; koniec fali) | --title (zejście, plansza tytułowa) | --floor (zejście windą) | --start
#   (start zlecenia: wybór postaci → pieczątka → gra); --dir=left|right|up|down – drzwi sali; --rm – „Ogranicz
#   ruch”; --skip=<s> – klik po tylu s; --at=0,0.33,0.67,1 – chwile zrzutów (części czasu) albo --every=<n> – co n
#   klatek; --shots=<katalog>; --lang=pl|en; --depth=<n> – z którego piętra. Bez --shots gra zostaje otwarta.
extends "res://tests/scenes/phase_hud_probe.gd"

const HUB := preload("res://scripts/ui/transitions/_hub.gd")
const ENTRY := {"room": [PhaseSystem.WAVE, 1], "floor": [PhaseSystem.OFFER, 7]}  # faza, wpis planu
const PASSAGE_S := 0.4

var _hub: HUB
var _n := 0


func _setup() -> void:
	_arg.merge({"dir": "", "skip": "", "at": "0.02,0.33,0.67,0.98", "every": "0", "shots": ""}, false)
	var kind := "room"
	for k: String in ["floor", "title", "start"]:
		if "--" + k in _flags:
			kind = k
	if kind == "start":
		await _start()
		get_tree().quit()
		return
	_arg["phase"] = "prep_start"
	await super._setup()
	DB.balance.override("phase.route.event.enabled", false)  # przystanki po drodze zatrzymałyby sondę
	DB.balance.override("phase.route.shop_every_floors", 0)
	_hub = get_tree().root.find_child("Transitions", true, false) as HUB
	_hud.sign_view.clear()
	DB.balance.override("phase.transitions.floor_style", "lift" if kind == "floor" else "title")
	if _arg["dir"] != "":
		DB.balance.override("phase.transitions.room_dirs", [_arg["dir"]])
	RenderingServer.render_loop_enabled = _arg["shots"] == ""
	var entry: Array = ENTRY["room" if kind == "room" else "floor"]
	_skip_to(entry[0], entry[1], int(_arg["depth"]))
	_hud.sign_view.clear()
	await _wait(0.8)
	var t0 := Time.get_ticks_msec()
	if kind != "room":
		_hud.offer.drop()
		GameAPI.decide({"id": PhaseSystem.ACTION_DESCEND})
	else:
		GameAPI.decide({"id": PhaseSystem.ACTION_DEBUG_SKIP})
		for i in 300:
			if _hub.room.active():
				break
			await get_tree().process_frame
	print("start %s: %d ms" % [kind, Time.get_ticks_msec() - t0])
	if _arg["shots"] != "":
		await _record(kind)
		get_tree().quit()


## Prawdziwa droga: wybór postaci → pieczątka → gra (plansza tylko przy `start_title`). Zrzuty pieczątki co PASSAGE_S.
func _start() -> void:
	GameAPI.decide({"id": "next_life"})
	if GameAPI.between_screen != GameAPI.SCREEN_CHARACTER_SELECT:  # pytanie o szkolenie
		GameAPI.decide({"id": "tutorial_refuse"})
	_hub = get_tree().root.find_child("Transitions", true, false) as HUB
	await _wait(1.0)
	var screens := get_tree().root.find_children("*", "CharacterSelectScreen", true, false)
	(screens.back() as CharacterSelectScreen)._begin()
	RenderingServer.render_loop_enabled = _arg["shots"] == ""
	var t := 0.0
	var next := PASSAGE_S
	while SceneTransition3D.covering(get_tree()):
		t += get_process_delta_time()
		if _arg["shots"] != "" and t >= next:
			next += PASSAGE_S
			await _shot("start_pieczatka", t)
		await get_tree().process_frame
	print("pieczątka: %.2f s, życie: %s, plansza: %s" % [t, Run.is_alive, _hub.title.active()])
	if _arg["shots"] == "":
		RenderingServer.render_loop_enabled = true
		await _wait(6.0)
		return
	await _record("start")


func _record(kind: String) -> void:
	var view: Control = {"room": _hub.room, "floor": _hub.lift}.get(kind, _hub.title)
	var s := float(view.get(&"_s"))
	var at := Array(str(_arg["at"]).split(",", false)).map(func(x: String) -> float: return float(x) * s)
	var every := int(_arg["every"])
	var f := 0
	while view.call(&"active"):
		var t := float(view.get(&"_t"))
		if (every > 0 and f % every == 0) or (every == 0 and not at.is_empty() and t >= float(at[0])):
			at.pop_front()
			await _shot(kind, t)
		if _arg["skip"] != "" and t >= float(_arg["skip"]):
			_arg["skip"] = ""
			var e := InputEventMouseButton.new()
			e.button_index = MOUSE_BUTTON_LEFT
			e.position = Vector2(700, 600)
			e.pressed = true
			Input.parse_input_event(e)
		f += 1
		await get_tree().process_frame
	await get_tree().process_frame
	await _shot(kind + "_po", 9.99)
	print("klatek: %d, piętro %d, pauza: %s" % [f, Run.phase.depth, Hourglass.is_paused()])


func _shot(tag: String, t: float) -> void:
	RenderingServer.render_loop_enabled = true  # poza zrzutami nie rysuje: programowy OpenGL jest wolny
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s_%02d_%.2f.png" % [_arg["shots"], tag, _n, t])
	_n += 1
	RenderingServer.render_loop_enabled = false
