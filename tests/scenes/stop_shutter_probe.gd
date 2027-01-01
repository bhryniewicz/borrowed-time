# Film przejść między pełnymi scenami trasy (01.01.2027, scripts/ui/transitions/stop_shutter.gd) w prawdziwej grze.
#   xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --audio-driver Dummy --path .
#     --write-movie <plik.avi> --fixed-fps 30 res://tests/scenes/stop_shutter_probe.tscn
#     -- [--trasa=paser|drzwi] [--rm]
#   --trasa=zapis [--shots=<katalog>] (bez --write-movie) – wczytanie zapisu w środku Daru:
#     scena stoi od razu, bez rolety
# paser: sala → Paser → sala; drzwi: Dar → wybór drzwi → Sklep → sala. Wypisuje KADR z numerem klatki każdego przejścia.
extends "res://tests/scenes/encounter_probe.gd"

const DOORS := "phase.route.choice."
const SEE_S := 2.2


func _setup() -> void:
	_arg.merge({"trasa": "paser"}, false)
	for l: Node in get_tree().root.find_children("*", "Label", true, false):
		if l.get_script() != null and str((l.get_script() as Script).resource_path).ends_with("debug_overlay.gd"):
			(l as Label).hide()
	_hud = get_tree().root.find_child("PhaseHud", true, false) as PhaseHud
	_cursor = ProbeCursor.add_to(self, FILM_REST)
	_target = FILM_REST
	if _arg["trasa"] == "drzwi":
		_life(["gift", "choice"])
		await _next("sala_dar", _hud.route.gate)
		await _next("dar_drzwi", _gate())
		var rooms: ChoiceFullscreen = _hud.offer.rooms
		for i in rooms.forms().size():
			if Run.phase.choice.options[i]["kind"] == "shop":
				await _next("drzwi_sklep", rooms.forms()[i], 1.1)
		await _next("sklep_sala", _gate())
	elif _arg["trasa"] == "zapis":
		await _from_save()
	else:
		_life(["crystal"])
		await _next("sala_paser", _hud.route.gate)
		await _next("paser_sala", _gate())
	print("KADR koniec ", Engine.get_process_frames(), " ", Run.phase.phase)
	get_tree().quit()


func _from_save() -> void:
	_life(["gift"])
	FLOW.go_on()
	await _wait(2.5)
	var saved := Save.run_to_dict()
	GameMenu.suspend()
	await _wait(0.8)
	GameMenu.resume_from_save(saved)
	var layer := TransitionLayer.instance
	for i in 6:
		await RenderingServer.frame_post_draw
		if i in [2, 5]:
			get_viewport().get_texture().get_image().save_png("%s/zapis_%d.png" % [_arg["shots"], i])
		print("KADR zapis ", i, " roleta=", layer._shutter.active(), " scena=", _screen() != null)


## Oczyszczona pierwsza sala, za nią `stops` i zwykłe sale; za drzwiami zawsze jest Sklep.
func _life(stops: Array) -> void:
	var plan: Array = [{"kind": "wave", "count": 2, "template": "standard"},
		{"kind": "wave", "count": 4, "stops": stops, "template": "standard"},
		{"kind": "wave", "count": 4, "template": "standard"}, {"kind": "horde", "count": 4, "template": ""}]
	DB.floors = DB.floors.merged({"plans": [plan], "generator": false}, true)
	var pool: Dictionary = DB.balance.get_value(DOORS + "pool")
	GameAPI.start_life({"seed": 5, "overrides": {"phase.enabled": true, "phase.transitions.start_title": false,
		DOORS + "pool": {"swarm": pool["swarm"], "shop": pool["shop"]}, DOORS + "doors_min": 2, DOORS + "doors_max": 2,
		DOORS + "mystery.chance": 0.0}})
	_build_traps()
	while Run.phase.phase != PhaseSystem.CLEARED:
		GameAPI.decide({"id": PhaseSystem.ACTION_DEBUG_SKIP})
		GameAPI.advance(1)
	Run.blood = 640
	Run.souls = 24
	Run.scrap = 3
	Run.crystals = {&"quartz": 2, &"amethyst": 1}


func _gate() -> Control:
	return get_tree().root.find_children("RouteStop", "", true, false).back().bar.gate


## Poza samym przejściem i dojazdem kursora obraz stoi (nie jest rysowany): programowy OpenGL jest wolny.
func _next(tag: String, c: Control, longer := 0.0) -> void:
	await _still(SEE_S - 1.0)
	_target = c.get_global_rect().get_center()
	await _still(0.7)
	await _wait(0.3)
	print("KADR ", tag, " ", Engine.get_process_frames())
	_click()
	_target = FILM_REST
	await _wait(1.5 + longer)
	await _still(SEE_S - 1.5)


func _still(s: float) -> void:
	RenderingServer.render_loop_enabled = false
	await _wait(s)
	RenderingServer.render_loop_enabled = true
