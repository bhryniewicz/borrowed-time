# Sonda „Co dalej?” (wspólny ekran druków ChoiceFullscreen + ChoiceOffers.room) w prawdziwej grze: zrzuty na raz.
#   xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --audio-driver Dummy --fixed-fps 10
#     --path . res://tests/scenes/room_choice_probe.tscn -- --shots=<katalog>
#     [--only=trzy,dwoje,siarka,najechanie,wybor,premia,samouczek] [--lang=pl|en] [--rm]
# trzy – sala, Sklep, oferta; dwoje – dwie sale; siarka – oferta drugiej firmy; najechanie – wskazany Sklep;
# wybor – pieczątka na Sklepie; premia – premia uznaniowa do porównania; samouczek – wtrącenie a_choice.
extends "res://tests/scenes/phase_hud_probe.gd"

const ALL := "trzy,dwoje,siarka,najechanie,wybor,premia,samouczek"
const PATH := "phase.route.choice."


func _setup() -> void:
	_arg.merge({"shots": "user://", "only": ALL}, false)
	_flags.append("--real")
	await super._setup()
	DirAccess.make_dir_recursive_absolute(str(_arg["shots"]))
	for step: String in str(_arg["only"]).split(","):
		await _step(step)
	get_tree().quit()


func _start(step: String) -> void:
	DB.reset_overrides()
	var pool: Dictionary = DB.balance.get_value(PATH + "pool")
	var ids: Array = ["swarm", "elite"] if step == "dwoje" else ["swarm", "shop", "event"]
	var mine := {}
	for id: String in ids:
		mine[id] = pool[id]
	GameAPI.start_life({"seed": 5, "overrides": {"phase.enabled": true, "phase.transitions.start_title": false,
		PATH + "pool": mine, PATH + "doors_min": ids.size(), PATH + "doors_max": ids.size(),
		"phase.route.firms.good_chance": float(step != "siarka"), "phase.route.firms.min_chance": 0.0,
		"phase.route.gen.shop.count": [[1, 0, 0]]}})  # bez innego Sklepu, żeby drzwi do niego zawsze były w puli
	Run.earn(&"blood", 4000, &"probe")
	_build_traps()


## Rozmowa z Kadrami w toku, wszystkie kroki przed końcem zlecenia za nami.
func _call_on() -> void:
	var t := Run.tutorial
	t.reset()
	t.active = true
	t.taught = true
	t.pos = t.steps().size() - 1
	t._connect_events()
	t._set_call(t.CALL_LIVE)


func _step(step: String) -> void:
	_start(step)
	if step == "samouczek":
		_call_on()
	var flow := get_tree().root.find_child("PhaseOfferFlow", true, false) as PhaseOfferFlow
	var screen := flow.reward if step == "premia" else flow.rooms
	_skip_to(PhaseSystem.REWARD if step == "premia" else PhaseSystem.CHOICE, 1, 1 if step == "premia" else 2)
	while screen.state != ChoiceFullscreen.St.OPEN:
		await get_tree().process_frame
	var shop := -1
	for o: Dictionary in Run.phase.choice.options:
		if o["kind"] == "shop":
			shop = int(o["index"])
	match step:
		"najechanie":
			screen._point(shop)
		"wybor":
			screen.pick(shop)
		"samouczek":
			await _wait(4.0)
	await _shot(step, 0.7)
	if step == "samouczek":
		Run.tutorial.reset()


func _shot(file: String, after: float) -> void:
	await _wait(after)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(str(_arg["shots"]).path_join(file + ".png"))
