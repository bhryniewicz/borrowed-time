# Film z bossem 6 „Zator” (28.12.2026): prawdziwa gra, prawdziwa mysz i PLAY. Na pokaz ustawione: jedyny losowy boss,
# plan piętra (sama horda), układ sali, pułapki i życie bossa (--hp); walka, twarze i szlam są z gry.
#   xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --audio-driver Dummy --path .
#     res://tests/scenes/boss_r6_probe.tscn --write-movie <avi> --fixed-fps 30 --
#     [--hp=<n>] [--count=<n>] [--boss_s=<s>]
#     [--traps=<gniazdo:pułapka,…>] [--rm] [--shots=<kat>] [--dry] (bez obrazu, sam dziennik zdarzeń)
extends "res://tests/scenes/roads_full_probe.gd"

const BOSS := "the_clog"
const OWN_TRAPS := "4:fear_condenser,2:salt_pump,6:fear_condenser,5:fear_condenser,8:salt_pump"  # gniazdo:pułapka


func _run() -> void:
	_o.merge({"hp": "2600", "boss_s": "60", "count": "2", "traps": OWN_TRAPS})
	DB.bosses = DB.bosses.filter(func(b: Dictionary) -> bool: return b["pool"] != "random" or b["id"] == BOSS)
	DB.floors = DB.floors.merged({"plans": [[{"kind": "horde", "count": int(_o["count"]), "boss": "main"}]],
		"generator": false}, true)
	GameAPI.start_life({"seed": 11, "overrides": {"phase.paths.layout": "ring", "phase.route.shop_every_floors": 0,
		"phase.route.event.enabled": false, "phase.boss_card.enabled": false, "phase.boss.main_hp": int(_o["hp"]),
		"phase.boss.mini_hp": int(_o["hp"]),
		"phase.boss.random_hp": int(_o["hp"])}})
	_panel = get_tree().root.find_children("*", "SidePanelJ4", true, false)[0]
	_nests = get_tree().root.find_child("Cellar", true, false).get_node(^"Nests")
	for t: String in str(_o["traps"]).split(","):
		Run.machines.build(StringName(t.get_slice(":", 1)), true, int(t.get_slice(":", 0)))
	GameAPI.decide({"id": "schematics_mark_seen", "params": {"ids": Run.schematics.new_ids.duplicate()}})
	for s: StringName in [&"boss_spawned", &"boss_killed", &"boss_ability_announced", &"boss_ability_fired"]:
		EventBus.connect(s, func(p: Dictionary) -> void: _note("%s %s" % [s, p.get("ability", "")], p))
	GameAPI.decide({"id": "start_wave"})  # plan bez zwykłej fali: od razu przygotowanie do bossa
	await _wait(0.4)
	RenderingServer.render_loop_enabled = not _o.has("dry")
	_mouse(_at)
	while SceneTransition3D.covering(get_tree()) or Hourglass.is_paused_by(Hourglass.PAUSE_CLOCK_START) \
			or not _panel.play_button().ready_to_press():
		await get_tree().process_frame
	_note("przed_play", {})
	await _wait(3.5)
	await _shot("0_przed_play")
	await _play()
	if Run.phase.phase == PhaseSystem.HORDE_READY:  # pierwszy PLAY skończył dopiero przygotowanie piętra
		await _wait(1.0)
		await _play()
	_note("play faza=%s" % Run.phase.phase, {})
	await _until(func() -> bool: return Run.phase.boss_hp_max > 0, 20.0)
	_note("walka faza=%s" % Run.phase.phase, {})
	await _shot("1_start")
	await _fight()
	_note("koniec", {})
	await _wait(3.0)
	EventBus.emit(&"quit_requested", {})


func _fight() -> void:
	var t := 0.0
	var next := 1.0
	while t < float(_o["boss_s"]) and Run.phase.boss_hp_max > 0 and Run.phase.boss_hp > 0:
		await get_tree().process_frame
		t += get_process_delta_time()
		if t >= next and str(_o["shots"]) != "":
			next += 2.0
			await _shot("walka_%02d" % int(t))


func _note(n: String, p: Dictionary) -> void:
	print("ZNAK %d %s %s boss=%s/%s" % [Engine.get_process_frames(), n, JSON.stringify(p).left(170), Run.phase.boss_hp,
		Run.phase.boss_hp_max])
