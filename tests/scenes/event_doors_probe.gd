# Sonda drzwi eventu i losowej trasy w prawdziwej grze (main.tscn): zrzuty na raz.
#   xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --audio-driver Dummy --path .
#     res://tests/scenes/event_doors_probe.tscn -- --shots=<katalog>
#     [--only=heaven,heaven_open,hell,hell_open,after,seeds]
#     [--seeds=5,17,29] [--lang=pl|en] [--rm]
# heaven / hell – drzwi firmy na 2. piętrze; *_open – wskazane, uchylone; after – Piwnica po wejściu w drzwi (znak
# firmy na pasku trasy); seeds – piętro 2 w grze dla każdego seeda (seed_<n>.png) i plansza
# trzy_seedy.png: paski pięter 1–3 z prawdziwego przejścia.
extends "res://tests/scenes/phase_hud_probe.gd"

const ROUTE_BAR := preload("res://scenes/ui/route/route_bar.tscn")
const DealScreen := preload("res://scripts/ui/side_deal/side_deal_screen.gd")
const ALL := "heaven,heaven_open,hell,hell_open,after,seeds"
const FLOORS := 3
const BOARD := Vector2(300, 28)  # pierwszy seed; następne niżej
const BAR_GAP := 104.0
const BAR_K := 1.12
const GROUP_H := 352.0

var _bars: Dictionary = {}  # seed -> [phase JSON pięter]


func _setup() -> void:
	_arg.merge({"shots": "user://", "only": ALL, "seeds": "5,17,29"}, false)
	_flags.append("--real")
	await super._setup()
	DirAccess.make_dir_recursive_absolute(str(_arg["shots"]))
	for step: String in str(_arg["only"]).split(","):
		if step == "seeds":
			await _seeds()
		else:
			await _doors(step)
	get_tree().quit()


func _start(rng_seed: int, over := {}) -> void:
	GameAPI.start_life({"seed": rng_seed, "overrides": {"phase.enabled": true, "phase.transitions.start_title": false,
		"phase.route.random": true}.merged(over, true)})
	for cur: StringName in [&"blood", &"souls", &"scrap"]:
		Run.earn(cur, 4000, &"probe")
	_build_traps()


func _doors(step: String) -> void:
	_start(5, {"phase.route.firms.good_chance": float(step.begins_with("heaven")), "phase.route.firms.min_chance": 0.0})
	_skip_to(PhaseSystem.EVENT, 1, 2)
	var screen := (get_tree().root.find_child("PhaseOfferFlow", true, false) as PhaseOfferFlow).deals as DealScreen
	while not screen.visible or not screen.at_doors():
		await get_tree().process_frame
	await _wait(0.8)
	if step.ends_with("_open"):
		screen.doors.buttons[0].grab_focus()
	elif step == "after":
		screen.doors.buttons[0].pressed.emit()
		await _wait(1.0)
		await _shot("po_wejsciu", 0.2)
		screen.refuse()
		await _wait(3.5)
	await _shot({"heaven": "drzwi_nimb", "heaven_open": "drzwi_nimb_uchylone", "hell": "drzwi_siarka",
		"hell_open": "drzwi_siarka_uchylone", "after": "pasek_po_drzwiach"}[step], 1.0)


func _seeds() -> void:
	for s: String in str(_arg["seeds"]).split(","):
		_start(int(s))
		_bars[s] = []
		for depth in range(1, FLOORS + 1):
			_skip_to(PhaseSystem.WAVE, 2, depth)
			(_bars[s] as Array).append([Run.phase.to_json().duplicate(true), Run.circle])
			if depth == 2:
				await _shot("seed_" + s, 2.5)
	_board()
	await _shot("trzy_seedy", 0.5)


## Plansza: dla każdego seeda trzy paski – piętro 1, 2 i 3. Układ z gry, ale wszystkie węzły oświetlone.
func _board() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 100
	add_child(layer)
	layer.add_child(LevelPaper.rect(Rect2(0, 0, 1920, 1080), Pal.VOID))
	var y := BOARD.y
	for s: String in _bars:
		var head := Label.new()
		head.theme_type_variation = &"LabelTitle"
		head.text = "SEED %s" % s
		head.position = Vector2(60, y + 135.0)
		layer.add_child(head)
		for i in (_bars[s] as Array).size():
			var bar := ROUTE_BAR.instantiate()
			layer.add_child(bar)
			Run.circle = int(_bars[s][i][1])  # nazwa piętra na tabliczce
			var phase: Dictionary = _bars[s][i][0]
			for n: Dictionary in phase["route"]:
				n["state"] = "current" if n == phase["route"][0] else "next"
				n["door"] = ""
			bar.sync(phase, 0.0, 0.0)
			bar.scale = Vector2.ONE * BAR_K
			bar.position = Vector2(BOARD.x, y + i * BAR_GAP)
			bar.visible = true
		y += GROUP_H


func _shot(file: String, after: float) -> void:
	await _wait(after)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(str(_arg["shots"]).path_join(file + ".png"))
