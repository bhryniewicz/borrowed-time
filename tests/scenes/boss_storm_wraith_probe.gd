# Film bossa 9 (storm_wraith) w prawdziwej grze (02.01.2027): marsz, ładowanie, wyładowanie po trzech Maszynach,
# ciosy pułapek, śmierć. Ustawione na pokaz: pułapki stojące blisko siebie, życie i miejsce bossa, chwila
# pierwszego ładowania.
#   xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --audio-driver Dummy --path .
#     --fixed-fps 20 res://tests/scenes/boss_storm_wraith_probe.tscn --write-movie <avi> -- [--at=447,479] [--rm]
# Do wejścia bossa obraz stoi (szybciej); w dzienniku `FILM <s>` = początek właściwego ujęcia.
extends "res://tests/scenes/boss_view_probe.gd"

const NEAR_TRAPS := {0: &"salt_pump", 1: &"fear_condenser", 2: &"exorcism_bell", 4: &"salt_pump"}
const WALK_S := 2.0


func _run() -> void:
	_o.merge({"at": "447,479"})
	DB.floors = DB.floors.merged({"plans": [PLAN.duplicate(true)], "generator": false}, true)
	DB.bosses = DB.bosses.filter(func(b: Dictionary) -> bool: return b["pool"] != "random" or b["id"] == "storm_wraith")
	GameAPI.start_life({"seed": 11, "overrides": {"phase.paths.layout": "ring", "phase.route.shop_every_floors": 0,
		"phase.route.event.enabled": false, "phase.boss_card.enabled": false, "phase.boss.mini_hp": 90000,
		"phase.boss.random_hp": 90000, "phase.floor_time_s.min": 600, "phase.floor_time_s.max": 600}})
	for at: int in NEAR_TRAPS:
		Run.machines.build(NEAR_TRAPS[at], true, at)
	GameAPI.decide({"id": "schematics_mark_seen", "params": {"ids": Run.schematics.new_ids.duplicate()}})
	GameAPI.decide({"id": "start_wave"})
	RenderingServer.render_loop_enabled = false
	while SceneTransition3D.covering(get_tree()) or Hourglass.is_paused_by(Hourglass.PAUSE_CLOCK_START) \
			or not StartButton.of(self).ready_to_press():
		await get_tree().process_frame
	Settings.reduce_motion = _o.has("rm")
	GameAPI.decide({"id": "start_horde"})
	await _until(func() -> bool: return Run.phase.boss_hp_max > 0 and _boss() != null, 15.0)
	await _wait(1.0)
	var v := _boss()
	var spot := str(_o["at"])
	v.dist = _dist_of(v.path_id, Vector2(float(spot.get_slice(",", 0)), float(spot.get_slice(",", 1))))
	Run.phase.ability.script_obj.left_s = WALK_S
	RenderingServer.render_loop_enabled = true
	print("FILM %.2f" % (Engine.get_process_frames() / float(_o.get("fps", "20"))))
	await _wait(WALK_S + 3.0 + 5.5)
	_boss().hp = 1.0
	await _until(func() -> bool: return Run.phase.boss_hp_max == 0, 8.0)
	await _wait(1.0)
	get_tree().quit()
