# Sonda pokoju „?” na pasku trasy w prawdziwej grze: znak ma być ten sam przed wejściem, w środku i po zaliczeniu.
#   xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --audio-driver Dummy --path .
#     --fixed-fps 10 res://tests/scenes/route_mystery_probe.tscn -- --shots=<katalog>
#     [--room=mini_boss|elite|shop|event] [--lang=pl|en] [--mystery=gold|violet]
# Zrzuty: trasa_* – „?” jako zwykły przystanek (przyszly, nastepny, biezacy, zaliczony), drzwi_* – „?” wybrane na
# „Co dalej?” (przyszly, nastepny, wybor, biezacy, zaliczony).
# --gate – tylko sklep_nastepny: „?” zaraz po Sklepie, ze świecącą ramką przejścia.
# Film (--film z --write-movie): fala → „?” → pokój → dalej.
extends "res://tests/scenes/phase_hud_probe.gd"

const PATH := "phase.route.choice.mystery."
const AT := 2  # „?” stoi przed tym wpisem planu
const FLOW := preload("res://tests/fixtures/phase_flow.gd")


func _setup() -> void:
	_arg.merge({"shots": "user://", "room": "mini_boss", "mystery": "violet"}, false)
	PhaseHud.ROUTE.GATE.mystery_look = str(_arg["mystery"])
	_flags.append("--real")
	var film := _flags.has("--film")
	_flags.erase("--film")
	await super._setup()
	if film:
		await _film_room()
	elif _flags.has("--gate"):
		DirAccess.make_dir_recursive_absolute(str(_arg["shots"]))
		_start("shop,mystery")
		_skip_to(PhaseSystem.SHOP, AT, 1)
		await _shot("sklep_nastepny")
	else:
		DirAccess.make_dir_recursive_absolute(str(_arg["shots"]))
		await _states("trasa", "mystery")
		await _states("drzwi", "choice")
	get_tree().quit()


func _start(stop: String) -> void:
	var plan: Array = []
	for i in 6:
		plan.append({"kind": "horde" if i == 5 else "wave", "count": 4, "stops": Array(stop.split(",")) if i == AT else []})
	DB.reset_overrides()
	DB.floors = DB.floors.merged({"plans": [plan], "generator": false}, true)
	GameAPI.start_life({"seed": 5, "overrides": {"phase.enabled": true, "phase.transitions.start_title": false,
		"phase.boss.mini_hp": 12, "phase.boss.random_hp": 12, PATH + "chance": 1.0,
		PATH + "weights": {str(_arg["room"]): 1}}})
	Run.earn(&"blood", 4000, &"probe")
	_build_traps()


func _states(file: String, stop: String) -> void:
	_start(stop)
	await _shot(file + "_przyszly")
	_skip_to(PhaseSystem.BREAK, AT, 1)
	await _shot(file + "_nastepny")
	_pass_room()
	FLOW.go_on()
	if stop == "choice":
		await _shot(file + "_wybor")
		_pick_mystery()
	await _shot(file + "_biezacy")
	var here := PhaseHud.ROUTE.spot(Run.phase.route_nodes())
	while str(Run.phase.route_nodes()[here]["state"]) != "done" or Run.phase.phase == PhaseSystem.REWARD:
		FLOW.take_reward()
		_leave()
	await _shot(file + "_zaliczony")


## Kończy bieżącą falę.
func _pass_room() -> void:
	var at := Run.phase.wave_idx
	while Run.phase.wave_idx == at and Run.phase.phase != PhaseSystem.CHOICE:
		_leave()


func _leave() -> void:
	match Run.phase.phase:
		PhaseSystem.SHOP:
			GameAPI.decide({"id": PhaseSystem.ACTION_LEAVE_SHOP})
		PhaseSystem.EVENT:
			GameAPI.decide({"id": "side_deal_decline"})
		PhaseSystem.OFFER:
			GameAPI.decide({"id": PhaseSystem.ACTION_STAY})
		_:
			GameAPI.decide({"id": PhaseSystem.ACTION_DEBUG_SKIP})
	GameAPI.advance(1)


func _pick_mystery() -> void:
	for o: Dictionary in Run.phase.choice.options:
		if o["kind"] == "mystery":
			GameAPI.decide({"id": "choice_pick", "params": {"index": o["index"]}})
			return


func _film_room() -> void:
	_start("mystery")
	_skip_to(PhaseSystem.BREAK, AT, 1)
	await _wait(3.0)
	await _fight(2.5)  # sala przed „?”
	print("KADR wejscie ", Engine.get_frames_drawn(), " ", _hud.route.states())
	FLOW.go_on()
	await _wait(5.0)
	await _fight(6.0)  # w „?” walka z tym, co wypadło
	await _wait(2.0)
	for i in 2:  # nagroda i „Co dalej?” po mini-bossie
		if Run.phase.phase == PhaseSystem.REWARD:
			await _wait(1.5)
			FLOW.take_reward()
		elif Run.phase.phase == PhaseSystem.OFFER:
			await _wait(1.5)
			GameAPI.decide({"id": PhaseSystem.ACTION_STAY})
		await _wait(0.5)
	print("KADR dalej ", Engine.get_frames_drawn(), " ", _hud.route.states())
	await _wait(4.0)


func _fight(s: float) -> void:
	GameAPI.decide({"id": PhaseSystem.ACTION_START_WAVE})
	GameAPI.decide({"id": PhaseSystem.ACTION_START_HORDE})
	await _wait(s)
	GameAPI.decide({"id": PhaseSystem.ACTION_DEBUG_SKIP})


func _shot(file: String) -> void:
	await _wait(3.5)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(str(_arg["shots"]).path_join(file + ".png"))
	print("ZRZUT ", file, " ", Run.phase.phase, " ", _hud.route.states())
