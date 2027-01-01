# Ta sama chwila walki (Maszyny, drogi, stwory, boss) na kilku planszach sali (1.01.2027): czas staje, zmienia się tylko tło.
#   HOME=<własny> GALLIUM_OVERRIDE_CPU_CAPS=avx xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3
#     --audio-driver Dummy --path . res://tests/scenes/room_art_probe.tscn --write-movie <avi> --fixed-fps 10
#     -- --shots=<kat> [--boards=room_floor_cellar_v2,room_floor_cellar_v3] [--boss=iron_stoker] [--depth=1]
#        [--layout=ring] [--at=<s od wejścia bossa>] [--floor=2] (sala i jej wejścia jak na tym piętrze; 2 = archiwum)
# Plansza po zmianie pliku bez importu: --file=<png|webp> (ostatnia z listy `boards` dostaje ten obraz).
extends "res://tests/scenes/nests_probe.gd"

const TRAP_AT := {3: &"fear_condenser", 1: &"salt_pump", 4: &"relic_mill", 8: &"exorcism_bell", 11: &"salt_pump",
	6: &"sigil_projector"}


func _run() -> void:
	_o.merge({"boards": "room_floor_cellar_v2", "boss": "iron_stoker", "layout": "ring", "at": "7", "file": "", "floor": "1"})
	DB.floors = DB.floors.merged({"plans": [[{"kind": "horde", "count": 9, "attack": 1, "boss_attack": 1.0}]],
		"generator": false, "name_keys": ["UI_FLOOR_NAME_" + str(_o["floor"])]}, true)
	GameAPI.start_life({"seed": 11, "overrides": {"phase.paths.layout": _o["layout"], "phase.route.random": false,
		"phase.route.shop_every_floors": 0, "phase.route.event.enabled": false, "phase.boss_card.enabled": false,
		"phase.boss.mini_hp": 9000, "phase.boss.random_hp": 9000}})
	Run.phase.bosses.floor_id = str(_o["boss"])
	_panel = get_tree().root.find_children("*", "SidePanelJ4", true, false)[0]
	_nests = get_tree().root.find_child("Cellar", true, false).get_node(^"Nests")
	for at: int in TRAP_AT:
		Run.machines.build(TRAP_AT[at], true, at)
	GameAPI.decide({"id": "schematics_mark_seen", "params": {"ids": Run.schematics.new_ids.duplicate()}})
	GameAPI.decide({"id": "start_wave"})
	while SceneTransition3D.covering(get_tree()) or Hourglass.is_paused_by(Hourglass.PAUSE_CLOCK_START) \
			or not StartButton.of(self).ready_to_press():
		await get_tree().process_frame
	_hand.visible = false
	RenderingServer.render_loop_enabled = true
	await _wait(1.0)
	await _boards("przed")
	RenderingServer.render_loop_enabled = false
	GameAPI.decide({"id": "start_horde"})
	var t := 0.0
	while t < 20.0 and Run.phase.boss_hp_max == 0:
		await get_tree().process_frame
		t += get_process_delta_time()
	await _wait(float(_o["at"]))
	RenderingServer.render_loop_enabled = true
	await _boards("walka")
	get_tree().quit()


func _boards(stage: String) -> void:
	var floor_view := get_tree().root.find_child("Floor", true, false) as FloorView
	var wall := get_tree().root.find_child("Wall", true, false) as WallView
	Engine.time_scale = 0.0
	var ids: PackedStringArray = str(_o["boards"]).split(",")
	for id in ids:
		floor_view.set_art(StringName(id))
		wall.set_art(StringName(id.replace("_floor_", "_wall_")))
		if _o["file"] != "" and id == ids[-1]:
			_override(floor_view, wall)
		await get_tree().process_frame
		await get_tree().process_frame
		await _shot("%s_%s" % [stage, id.trim_prefix("room_floor_")])
	Engine.time_scale = 1.0


func _override(floor_view: FloorView, wall: WallView) -> void:
	var img := Image.load_from_file(str(_o["file"]))
	(floor_view.get(&"_tiles") as TextureRect).texture = ImageTexture.create_from_image(img)
	var strip := img.get_region(Rect2i(0, 0, img.get_width(), 310))
	(wall.get(&"_wall") as TextureRect).texture = ImageTexture.create_from_image(strip)
