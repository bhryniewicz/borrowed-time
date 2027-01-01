# Film zasady przechodzenia dalej (autor 01.01.2027): oczyszczona sala → klik w pasek → event z wyborem → gra sama
# przechodzi na „Co dalej?” → drzwi Sklepu → klik w pasek → sala.
#   xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --audio-driver Dummy --path .
#     --write-movie <x.avi> --fixed-fps 30 res://tests/scenes/auto_advance_probe.tscn --
#     [--event=regroup] [--locale=pl|en]
extends "res://tests/scenes/encounter_probe.gd"

const CHOICE := "phase.route.choice."
const SHOP_ROOM := "shop"


func _setup() -> void:
	_arg.merge({"locale": "pl", "event": "regroup"}, false)
	TranslationServer.set_locale(str(_arg["locale"]))
	for l: Node in get_tree().root.find_children("*", "Label", true, false):
		if l.get_script() != null and str((l.get_script() as Script).resource_path).ends_with("debug_overlay.gd"):
			(l as Label).hide()
	_hud = get_tree().root.find_child("PhaseHud", true, false) as PhaseHud
	_cursor = ProbeCursor.add_to(self, FILM_REST)
	_target = FILM_REST
	_start()
	await _wait(2.5)
	_mark("sala: klik")
	await _press(_hud.route.gate)
	_target = FILM_REST
	await _wait(3.0)
	_mark("event")
	var buttons: Array = _screen().view.buttons
	await _press(buttons[mini(1, buttons.size() - 1)])
	_target = FILM_REST
	await _wait(1.0)
	_mark("wynik")
	while Run.phase.phase != PhaseSystem.CHOICE:
		await get_tree().process_frame
	_mark("samo przejscie")
	await _wait(2.5)
	_mark("drzwi")
	var flow := get_tree().root.find_child("PhaseOfferFlow", true, false) as PhaseOfferFlow
	for o in Run.phase.choice.options:
		if o["id"] == SHOP_ROOM:
			await _press(flow.rooms.forms()[int(o["index"])])
	_target = FILM_REST
	while Run.phase.phase != PhaseSystem.SHOP:
		await get_tree().process_frame
	await _wait(3.5)
	_mark("sklep: klik")
	await _press(_shop_gate())
	_target = FILM_REST
	await _wait(3.0)
	_mark("koniec")
	get_tree().quit()


func _start() -> void:
	DB.reset_overrides()
	var plan: Array = [{"kind": "wave", "count": 2, "template": "standard"},
		{"kind": "wave", "count": 4, "template": "standard", "stops": [_arg["event"], "choice"]}]
	for _i in 2:
		plan.append({"kind": "wave", "count": 4, "template": "standard", "stops": []})
	plan.append({"kind": "horde", "count": 4, "stops": []})
	DB.floors = DB.floors.merged({"plans": [plan], "generator": false}, true)
	var pool: Dictionary = DB.balance.get_value(CHOICE + "pool")
	GameAPI.start_life({"seed": 5, "overrides": {"phase.transitions.start_title": false,
		CHOICE + "pool": {"swarm": pool["swarm"], "elite": pool["elite"], SHOP_ROOM: pool[SHOP_ROOM]},
		CHOICE + "doors_min": 3, CHOICE + "doors_max": 3, CHOICE + "mystery.chance": 0.0}})
	_build_traps()
	while Run.phase.phase != PhaseSystem.CLEARED:
		GameAPI.decide({"id": PhaseSystem.ACTION_DEBUG_SKIP})
		GameAPI.advance(1)
	(Run.machines.instances[0] as MachineSystem.MachineInst).hp *= HURT_TO
	Run.blood = int(RICH["blood"])


func _shop_gate() -> Control:
	for b: Control in get_tree().get_nodes_in_group(&"route_bar"):
		if b.on_stop and b.is_visible_in_tree():
			return b.gate
	return null


func _mark(what: String) -> void:
	print("KADR ", Engine.get_frames_drawn(), " ", what, " ", Run.phase.phase)
