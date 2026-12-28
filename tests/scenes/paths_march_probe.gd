# Sonda marszu (27.12.2026): fala z dwóch wejść okrąża salę, bije pułapki i ginie, potem horda z bossem na drodze.
# Film (ok. 30 s): godot --path . res://tests/scenes/paths_march_probe.tscn --write-movie X.avi --fixed-fps 30
# Opcje: [--floor=<n>] sala piętra (1–6), [--boss] od razu horda, [--kind=mini|main], [--fala=<s>] [--walka=<s>] czasy,
#   [--zycie=<n>] ×życie stworów, [--shots=<katalog>] co [--co=<s>] kadr PNG, [--pulapki=<id>:<gniazdo>,…],
#   [--stany] wypisuje stany stworów, [--rm].
extends "res://tests/scenes/phase_hud_probe.gd"

const LAYOUT := preload("res://scripts/systems/room_layout.gd")
const MARCH_PLAN: Array[Dictionary] = [{"kind": "wave", "count": 9, "attack": 3},
	{"kind": "horde", "count": 4, "attack": 3, "boss_attack": 5}]
## Pułapka → gniazdo.
const NESTS := {&"horn_crusher": 0, &"fear_condenser": 4, &"sacred_light": 1, &"exorcism_bell": 2}


func _ready() -> void:
	_arg.merge({"fala": "17", "walka": "13", "kind": "mini", "co": "1", "shots": "", "pulapki": "", "zycie": "5"}, true)
	super._ready()


func _setup() -> void:
	DB.floors = DB.floors.merged({"plans": [MARCH_PLAN], "generator": false}, true)
	var room := LAYOUT.room_id(int(_arg["depth"]))
	DB.rooms = DB.rooms.merged({"by_floor_name": {"UI_FLOOR_NAME_1": room}}, true)
	var main: bool = _arg["kind"] == "main"
	GameAPI.start_life({"seed": 7, "overrides": {"phase.enabled": true, "phase.transitions.start_title": false,
		"phase.paths.enabled": true, "phase.paths.first_wave_paths": 2, "phase.floors.base": 1 if main else 2,
		"phase.paths.active.wave": {"2": 1}, "phase.paths.home_share": 0.5, "phase.boss.mini_hp": 260,
		"phase.boss.random_hp": 260,
		"phase.boss.main_hp": 260,
		"phase.boss_card.enabled": false, "phase.machine_hp.base": 400, "phase.spawn_every_s": 1,
		"phase.clock.runs_in_prep": true}})
	Run.slots_total = 99
	for m in Run.machines.instances.duplicate():
		Run.machines.dismantle(m.id, &"debug")
	var nests := NESTS.duplicate()
	if _arg["pulapki"] != "":
		nests.clear()
		for part: String in str(_arg["pulapki"]).split(","):
			nests[StringName(part.get_slice(":", 0))] = int(part.get_slice(":", 1))
	for id: StringName in nests:
		if Run.machines.build(id, true, nests[id]) == null:
			push_warning("paths_march_probe: nie stanęła %s" % id)
	_hud = get_tree().root.find_child("PhaseHud", true, false) as PhaseHud
	get_tree().root.find_child("Transitions", true, false).show_floor(int(_arg["depth"]))
	if _arg["shots"] != "":
		_snap()
	if "--boss" in _flags:
		_skip_to(PhaseSystem.HORDE_READY, 2, 1)
	while SceneTransition3D.covering(get_tree()) or Hourglass.is_paused_by(Hourglass.PAUSE_CLOCK_START):
		await get_tree().process_frame
	_hud.sign_view.clear()
	await _wait(0.8)
	EventBus.victim_arrived.connect(_toughen)  # dłużej żyją, żeby było widać całe okrążenie
	print("ZNAK start %d" % Engine.get_process_frames())
	if not "--boss" in _flags:
		GameAPI.decide({"id": PhaseSystem.ACTION_START_WAVE})
		await _wait(float(_arg["fala"]))
		_skip_to(PhaseSystem.HORDE_READY, 2, 1)
		await _wait(1.0)
	print("ZNAK boss %d" % Engine.get_process_frames())
	GameAPI.decide({"id": PhaseSystem.ACTION_START_HORDE})
	await _wait(float(_arg["walka"]))
	get_tree().quit()


func _toughen(p: Dictionary) -> void:
	var v := Run.chute.victim_at_ring(int(p["id"]))
	if v != null and v.boss == &"":
		v.hp_max *= int(_arg["zycie"])
		v.hp = v.hp_max


func _snap() -> void:
	var i := 0
	while true:
		await _wait(float(_arg["co"]))
		if DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/k%02d.png" % [_arg["shots"], i])
		if "--stany" in _flags:
			for v: Variant in Run.snapshot()["chute"]["rings"]:
				if v != null:
					print(i, " ", v["id"], " ", v["weight"], " ", v.get("state"), " okr. ", v.get("lap"), " ", v.get("path_id"), " ",
						v.get("x"), " ", v.get("y"), " ", v.get("hp"), "/", v.get("hp_max"))
		i += 1
