# Sonda ekranu „Co dalej?” (RoomChoiceScreen) w prawdziwej grze (main.tscn): zrzuty na raz.
#   xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --audio-driver Dummy --path .
#     res://tests/scenes/room_choice_probe.tscn -- --shots=<katalog>
#     [--only=trzy,dwoje,sala,sklep,oferta,siarka,wybor] [--lang=pl|en] [--rm]
# trzy – 3 drzwi (sala, Sklep, oferta) bez kursora; dwoje – 2 drzwi z walką; sala – wskazane; sklep / oferta
# / siarka – 3 drzwi,
# jedne wskazane; wybor – Sklep wybrany: drzwi po kliknięciu (wybrane) i Piwnica przed i po (pasek trasy).
extends "res://tests/scenes/phase_hud_probe.gd"

const ALL := "trzy,dwoje,sala,sklep,oferta,siarka,wybor"
const PATH := "phase.route.choice."
const HOVER := {"sala": "battle", "sklep": "shop", "oferta": "event", "siarka": "event", "wybor": "shop"}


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
	var ids: Array = ["swarm", "elite"] if step in ["dwoje", "sala"] else ["swarm", "shop", "event"]
	var mine := {}
	for id: String in ids:
		mine[id] = pool[id]
	GameAPI.start_life({"seed": 5, "overrides": {"phase.enabled": true, "phase.transitions.start_title": false,
		PATH + "pool": mine, PATH + "doors_min": ids.size(), PATH + "doors_max": ids.size(),
		"phase.route.firms.good_chance": float(step != "siarka"), "phase.route.firms.min_chance": 0.0,
		"phase.route.gen.shop.count": [[1, 0, 0]]}})  # bez innego Sklepu, żeby drzwi do niego zawsze były w puli
	Run.earn(&"blood", 4000, &"probe")
	_build_traps()


func _step(step: String) -> void:
	_start(step)
	if step == "wybor":
		_skip_to(PhaseSystem.CHOICE, 1, 2)
		var wave := Run.phase.wave_idx
		_start(step)
		_skip_to(PhaseSystem.WAVE, wave, 2)
		await _shot("pasek_przed", 4.0)
	_skip_to(PhaseSystem.CHOICE, 1, 2)
	var screen := (get_tree().root.find_child("PhaseOfferFlow", true, false) as PhaseOfferFlow).rooms
	while not screen.visible or screen.doors.is_empty():
		await get_tree().process_frame
	await _wait(0.8)
	Input.warp_mouse(Vector2(960, 1064))  # pod drzwiami
	for d in screen.doors:
		if HOVER.has(step) and str(d.data["kind"]) == str(HOVER[step]):
			d.button.grab_focus()
			if step == "wybor":
				await _wait(0.5)
				d.button.pressed.emit()
				await _shot("wybrane", 0.2)
				await _shot("pasek_po", 3.0)
				return
	await _shot(step, 0.8)


func _shot(file: String, after: float) -> void:
	await _wait(after)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(str(_arg["shots"]).path_join(file + ".png"))
