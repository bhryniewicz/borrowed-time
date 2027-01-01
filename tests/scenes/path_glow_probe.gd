# Sonda świetlnej trasy stworów (29.12.2026, scripts/ui/roads/path_glow.gd).
#   xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --audio-driver Dummy --path .
#     res://tests/scenes/path_glow_probe.tscn --write-movie <avi> --fixed-fps 30 -- [--tint=green|blue|violet|gold]
#     [--shots=<katalog>] [--room=<sala>] [--layout=<uklad>] [--rm]
#     [--shape=sharp|round] kształt drogi, [--ways=<n>] czynne wejścia, [--series[=<uklad>]] kadry układów tej sali,
#     [--fight_s=<s>] chwila kadru walki, [--short] film kończy się na niej,
#     [--life=<n>] ×życie stworów (obejdą całą salę)
# Z `--shots`: kadry <barwa>_plan.png i <barwa>_walka.png. Bez: film – postój, klik PLAY, trasa gaśnie, koniec fali,
# trasa wraca (klatki `ZNAK` do cięcia).
extends "res://tests/scenes/roads_full_probe.gd"

const PLAN: Array[Dictionary] = [{"kind": "wave", "count": 5}, {"kind": "wave", "count": 5},
	{"kind": "horde", "count": 3}]
const READY_S := 60.0


func _run() -> void:
	_o.merge({"tint": "green", "room": "cellar", "layout": "ring", "fight_s": "3.5", "life": "1", "ways": "2",
		"shape": DB.balance.get_value("ui.path_glow.curve.shape")})
	EventBus.victim_arrived.connect(_toughen)
	DB.floors = DB.floors.merged({"plans": [PLAN.duplicate(true)], "generator": false}, true)
	for key: String in DB.rooms["by_floor_name"]:
		DB.rooms["by_floor_name"][key] = _o["room"]
	GameAPI.start_life({"seed": 11, "overrides": {"phase.paths.first_wave_paths": int(_o["ways"]),
		"phase.paths.layout": _o["layout"], "ui.path_glow.floors": [_o["tint"]],
		"ui.path_glow.curve.shape": _o["shape"], "phase.route.shop_every_floors": 0, "phase.route.event.enabled": false,
		"phase.boss_card.enabled": false}})
	for t in ["Floor", "Wall"]:
		get_tree().root.find_child(t, true, false).call("set_art", StringName("room_%s_%s" % [t.to_lower(), _o["room"]]))
	_panel = get_tree().root.find_children("*", "SidePanelJ4", true, false)[0]
	for id: StringName in [&"fear_condenser", &"salt_pump", &"exorcism_bell"]:
		Run.machines.build(id, true)
	await _until(func() -> bool: return not SceneTransition3D.covering(get_tree()) \
		and not Hourglass.is_paused_by(Hourglass.PAUSE_CLOCK_START) and StartButton.of(self).ready_to_press(), READY_S)
	RenderingServer.render_loop_enabled = true
	_mouse(_at)
	await _wait(1.5)
	_mark("postoj")
	if _o.has("series"):
		for l: Dictionary in DB.rooms["layouts"]:
			if str(_o["series"]) not in ["", "--series", str(l["id"])]:
				continue
			Run.phase.layout = str(l["id"])
			await _wait(1.0)
			await _shot("uklad_%s" % l["id"])
		get_tree().quit()
		return
	await _shot("%s_plan" % _o["tint"])
	await _wait(0.1 if _o["shots"] != "" else (1.0 if _o.has("short") else 4.0))
	await _play()
	_mark("fala")
	await _wait(float(_o["fight_s"]))
	await _shot("%s_walka" % _o["tint"])
	if _o["shots"] == "" and not _o.has("short"):
		await _until(func() -> bool: return Run.phase.phase != PhaseSystem.WAVE, WAVE_MAX_S)
		_mark("koniec_fali")
		await _wait(6.0)
		_mark("koniec")
	get_tree().quit()


func _toughen(p: Dictionary) -> void:
	var v := Run.chute.victim_at_ring(int(p["id"]))
	if v != null:
		v.hp_max *= int(_o["life"])
		v.hp = v.hp_max
