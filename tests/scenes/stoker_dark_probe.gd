# Mroczne warianty Żelaznego Palacza (1.01.2027): film walki w kotłowni, w którym boss ma wygląd z `--figure`, a w
# trzech chwilach czas staje i ta sama klatka idzie na zrzut z każdym wyglądem z `--looks`.
#   HOME=<własny> GALLIUM_OVERRIDE_CPU_CAPS=avx xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3
#     --audio-driver Dummy --path . res://tests/scenes/stoker_dark_probe.tscn --write-movie <avi> --fixed-fps 10
#     -- --shots=<kat> [--figure=boss_fig_iron_stoker_dark1] [--at=6,10] [--open=1.5] [--film=8]
#   --at: sekundy od wejścia bossa, --open: sekundy od otwarcia rusztu, --film: sekundy filmu po ostatnim zrzucie.
# Wypisuje `STOP <nazwa> <klatka od> <klatka do>` – te klatki wycina się z filmu.
extends "res://tests/scenes/nests_probe.gd"

const BOSS := "iron_stoker"
const TRAP_AT := {3: &"fear_condenser", 1: &"salt_pump", 4: &"relic_mill", 8: &"exorcism_bell", 11: &"salt_pump",
	6: &"sigil_projector"}
const LOOKS: Array[StringName] = [&"boss_fig_iron_stoker", &"boss_fig_iron_stoker_dark1", &"boss_fig_iron_stoker_bordo"]


func _run() -> void:
	_o.merge({"figure": String(LOOKS[1]), "at": "6,10", "open": "1.5", "film": "5"})
	DB.floors = DB.floors.merged({"plans": [[{"kind": "horde", "count": 9, "attack": 1, "boss_attack": 1.0}]],
		"generator": false, "name_keys": ["UI_FLOOR_NAME_3"]}, true)
	for i in DB.bosses.size():
		if DB.bosses[i]["id"] == BOSS:
			DB.bosses[i] = (DB.bosses[i] as Dictionary).merged({"figure": str(_o["figure"])}, true)
	GameAPI.start_life({"seed": 11, "overrides": {"phase.paths.layout": "ring", "phase.route.random": false,
		"phase.route.shop_every_floors": 0, "phase.route.event.enabled": false, "phase.boss_card.enabled": false,
		"phase.boss.mini_hp": 9000, "phase.boss.random_hp": 9000}})
	Run.phase.bosses.floor_id = BOSS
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
	GameAPI.decide({"id": "start_horde"})
	var t := 0.0
	while t < 20.0 and Run.phase.boss_hp_max == 0:
		await get_tree().process_frame
		t += get_process_delta_time()
	var ats := str(_o["at"]).split_floats(",")
	await _wait(maxf(0.0, ats[0] - 2.5))
	RenderingServer.render_loop_enabled = true
	await _wait(minf(ats[0], 2.5))
	await _compare("marsz")
	for i in range(1, ats.size()):
		await _wait(ats[i] - ats[i - 1])
		await _compare("walka_%d" % i)
	RenderingServer.render_loop_enabled = false
	t = 0.0
	while t < 40.0 and _grate() != "warning":
		await get_tree().process_frame
		t += get_process_delta_time()
	RenderingServer.render_loop_enabled = true
	t = 0.0
	while t < 8.0 and _grate() != "open":
		await get_tree().process_frame
		t += get_process_delta_time()
	await _wait(float(_o["open"]))
	await _compare("para")
	await _wait(float(_o["film"]))
	get_tree().quit()


func _compare(stage: String) -> void:
	var fig := get_tree().get_first_node_in_group(BossFigure.GROUP) as BossFigure
	var from := Engine.get_frames_drawn()
	Engine.time_scale = 0.0
	var tape: StringName = fig._tape.state
	var frame: int = fig._tape.frame
	var own: Texture2D = fig._sprite.texture
	for look in LOOKS:
		var id := StringName("%s_%s" % [look, tape])
		for i in 2:
			await get_tree().process_frame
			fig._sprite.texture = UiAssets.sprite_frames(id).get_frame_texture(UiAssets.anim_name(id), frame)
		await _shot("%s_%s" % [stage, String(look).trim_prefix("boss_fig_")])
	fig._sprite.texture = own
	Engine.time_scale = 1.0
	print("STOP %s %d %d %s:%d" % [stage, from, Engine.get_frames_drawn(), tape, frame])


func _grate() -> String:
	return str(((Run.phase.ability.to_json() as Dictionary).get("state", {}) as Dictionary).get("phase", ""))
