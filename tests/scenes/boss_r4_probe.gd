# Boss 4 (Komornik z dzwonami) w prawdziwej grze (28.12.2026): prawdziwa mysz klika PLAY, reszta to zwykła horda.
# Na pokaz ustawione są tylko: plan piętra (sama horda), boss, jego życie i gotowe pułapki.
#   xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --audio-driver Dummy --path .
#     res://tests/scenes/boss_r4_probe.tscn --write-movie <avi> --fixed-fps 24
#     -- [--hp=<n>] [--count=<n>] [--rm] [--boss_s=<s>]
extends "res://tests/scenes/roads_full_probe.gd"

const BOSS := "bell_bailiff"
const BUILT := {&"fear_condenser": 4, &"salt_pump": 1, &"exorcism_bell": 7}


func _run() -> void:
	_o.merge({"boss_s": "60", "count": "5", "hp": "900", "seed": "11"})
	var plan: Array[Dictionary] = [{"kind": "horde", "count": int(_o["count"])}]
	DB.floors = DB.floors.merged({"plans": [plan], "generator": false}, true)
	DB.bosses = DB.bosses.filter(func(b: Dictionary) -> bool: return b["pool"] != "random" or b["id"] == BOSS)
	EventBus.boss_ability_fired.connect(func(p: Dictionary) -> void: _mark("umiejetnosc %s" % p))
	EventBus.boss_ability_announced.connect(func(p: Dictionary) -> void: _mark("zapowiedz %s" % p["args"]))
	EventBus.boss_killed.connect(func(_p: Dictionary) -> void: _mark("smierc"))
	GameAPI.start_life({"seed": int(_o["seed"]), "overrides": {"phase.boss.mini_hp": int(_o["hp"]),
		"phase.route.shop_every_floors": 0, "phase.route.event.enabled": false, "phase.boss_card.enabled": false}})
	_panel = get_tree().root.find_children("*", "SidePanelJ4", true, false)[0]
	_nests = get_tree().root.find_child("Cellar", true, false).get_node(^"Nests")
	for id: StringName in BUILT:
		Run.schematics.grant(id, &"debug")
		Run.machines.build(id, true, BUILT[id])
	GameAPI.decide({"id": "schematics_mark_seen", "params": {"ids": Run.schematics.new_ids.duplicate()}})
	await _wait(0.4)
	print("BOSS ", Run.phase.bosses.floor_id, " pietro ", Run.phase.depth)
	RenderingServer.render_loop_enabled = true
	_mouse(_at)
	while SceneTransition3D.covering(get_tree()) or Hourglass.is_paused_by(Hourglass.PAUSE_CLOCK_START) \
			or not _panel.play_button().ready_to_press():
		await get_tree().process_frame
	_mark("przed_play")
	await _wait(4.0)
	await _play()
	await _wait(0.3)
	if Run.phase.phase == PhaseSystem.HORDE_READY:  # pierwszy PLAY domyka przygotowanie, drugi wpuszcza hordę
		await _until(func() -> bool: return _panel.play_button().ready_to_press(), 5.0)
		await _play()
	_mark("play")
	await _until(func() -> bool: return Run.phase.phase == PhaseSystem.HORDE, 5.0)
	await _until(func() -> bool: return Run.phase.phase != PhaseSystem.HORDE, float(_o["boss_s"]))
	_mark("koniec")
	await _wait(2.0)
	get_tree().quit()
