# Próba portali zamiast drzwi dróg (02.01.2027): ta sama chwila na drzwiach, zielonych i czerwonych portalach
# (`ui.road_doors.style`, `portals.color`), albo film od zapowiedzi fali do wyjścia stworów.
#   HOME=<własny> GALLIUM_OVERRIDE_CPU_CAPS=avx xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3
#     --audio-driver Dummy --path . res://tests/scenes/portal_probe.tscn --write-movie <avi> --fixed-fps 10
#     -- --shots=<kat> [--floor=2] [--at=<s od startu fali>] [--film=<s> --color=green --emerge=off] [--states]
# --emerge=off: dawne nagłe pojawienie stworów (bez wynurzania z mgły); --mix: różne rodzaje po kolei ze wszystkich
# wejść; --bare: bez Maszyn; --boss=<id>: zamiast fali horda z tym bossem; --rm: „Ogranicz ruch”.
extends "res://tests/scenes/room_art_probe.gd"

const PORTAL := preload("res://scripts/ui/roads/road_portal.gd")
const LOOKS := [["gates", ""], ["portals", "green"], ["portals", "red"]]
const STATES: Array[String] = ["asleep", "next", "open", "closed"]
const BEFORE_S := 3.5
const MIX: Array[String] = ["light", "heavy", "medium", "hardened", "light", "contrite"]


func _run() -> void:
	_o.merge({"layout": "ring", "floor": "1", "at": "3", "color": "green"})
	if _o.has("states"):
		await _states()
		return
	DB.floors = DB.floors.merged({"plans": [[{"kind": "wave", "count": 9}, {"kind": "horde", "count": 3}]],
		"generator": false, "name_keys": ["UI_FLOOR_NAME_" + str(_o["floor"])]}, true)
	if _o.has("film"):
		_style("portals", _o["color"])
		DB.balance.override("ui.road_doors.portals.emerge.on", _o.get("emerge", "") != "off")
	if _o.has("boss"):
		DB.floors = DB.floors.merged({"plans": [[{"kind": "horde", "count": 2, "attack": 1, "boss_attack": 1.0}]]}, true)
	GameAPI.start_life({"seed": 11, "overrides": {"phase.paths.layout": _o["layout"], "phase.paths.first_wave_paths": 3,
		"phase.route.random": false,
		"phase.route.shop_every_floors": 0, "phase.route.event.enabled": false, "phase.boss_card.enabled": false}})
	for at: int in TRAP_AT if not _o.has("bare") else {}:
		Run.machines.build(TRAP_AT[at], true, at)
	GameAPI.decide({"id": "schematics_mark_seen", "params": {"ids": Run.schematics.new_ids.duplicate()}})
	while SceneTransition3D.covering(get_tree()) or Hourglass.is_paused_by(Hourglass.PAUSE_CLOCK_START) \
			or not StartButton.of(self).ready_to_press():
		await get_tree().process_frame
	_hand.visible = false
	if _o.has("boss"):
		Run.phase.bosses.floor_id = str(_o["boss"])
	RenderingServer.render_loop_enabled = true
	await _wait(1.0)
	if _o.has("film"):
		print("od klatki ", Engine.get_process_frames())
		if _o.has("mix"):
			_mix()
		if _o.has("boss"):
			GameAPI.decide({"id": "start_wave"})  # z budowy do przygotowań przed hordą
		await _wait(BEFORE_S)
		GameAPI.decide({"id": "start_horde" if _o.has("boss") else "start_wave"})
		await _wait(float(_o["film"]) - BEFORE_S)
		print("do klatki ", Engine.get_process_frames())
	else:
		await _boards("przed")
		GameAPI.decide({"id": "start_wave"})
		await _wait(float(_o["at"]))
		await _boards("walka")
	get_tree().quit()


## Skład fali: rodzaje i wejścia na zmianę; `--mix=pairs` – po dwa stwory jedno za drugim tym samym wejściem.
func _mix() -> void:
	var entry := Run.phase.entry()
	var ids: Array = entry["paths"]
	var list: Array = entry["spawns"]
	for i in list.size():
		var way := floori(i / 2.0) if _o["mix"] == "pairs" else i
		list[i] = {"weight": MIX[i % MIX.size()], "path_id": ids[way % ids.size()]}


func _style(style: String, color: String) -> void:
	DB.balance.override("ui.road_doors.style", style)
	if color != "":
		DB.balance.override("ui.road_doors.portals.color", color)


func _boards(stage: String) -> void:
	var roads: Node = get_tree().root.find_child("WaveSigns", true, false)
	for n: Node in get_tree().root.find_children("Roads", "Node", true, false):
		if n.has_method(&"boards"):
			roads = n
	Engine.time_scale = 0.0
	for l: Array in LOOKS:
		_style(l[0], l[1])
		roads.set(&"_sig", "")
		Settings.reduce_motion = true  # nowe drzwi od razu w stanie końcowym
		await get_tree().process_frame
		await get_tree().process_frame
		Settings.reduce_motion = false
		await _shot("%s_%s" % [stage, l[1] if l[1] != "" else l[0]])
	Engine.time_scale = 1.0


## Cztery stany każdego położenia ×2, obie barwy.
func _states() -> void:
	var top := CanvasLayer.new()
	top.layer = 200
	add_child(top)
	RenderingServer.render_loop_enabled = true
	for color: String in ["green", "red"]:
		_style("portals", color)
		var bg := ColorRect.new()
		bg.color = Pal.WALL_SEAM
		bg.set_anchors_preset(Control.PRESET_FULL_RECT)
		top.add_child(bg)
		for side in 4:
			for k in STATES.size():
				var p := PORTAL.new()
				bg.add_child(p)
				var id: String = ["n", "w", "e", "s1"][side]
				p.setup(id, Vector2.ZERO)
				p.scale = Vector2.ONE * 2.0
				p.position = Vector2(170 + k * 300, [250, 525, 805, 980][side])
				p.set(&"_power", float(DB.balance.get_value("ui.road_doors.portals.power." + STATES[k])))
				p.set(&"_clock", 4.0 + side)
				p.call(&"_push")
		await get_tree().process_frame
		await get_tree().process_frame
		await _shot("stany_" + color)
	get_tree().quit()
