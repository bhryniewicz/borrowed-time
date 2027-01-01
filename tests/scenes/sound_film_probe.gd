# Film z dźwiękiem (01.01.2027, ścieżka dźwiękowa i nowe efekty): sala w przygotowaniu → PLAY, fala → zapłata →
# dalej trasą do eventu (Dar) → odbiór → wyjście. Movie Maker zapisuje miks dźwięku do AVI (bez --audio-driver Dummy).
#   xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --path .
#     res://tests/scenes/sound_film_probe.tscn --write-movie <avi> --fixed-fps <fps>
#     -- [--fps=<fps>] [--prep=<s>] [--wave=<s>]
extends "res://tests/scenes/boss_r1_probe.gd"

const GIFT := preload("res://scripts/systems/encounters/gift.gd")


func _run() -> void:
	_o.merge({"prep": "5", "wave": "14", "fps": "30"})
	if _o.has("mute"):  # diagnoza: ten sam film bez odtwarzania (logika dźwięku działa dalej)
		AudioHub.instance._release_players()
		AudioHub.instance._audible = false
	var plan: Array[Dictionary] = [{"kind": "wave", "count": 7}, {"kind": "wave", "count": 4, "stops": ["gift"]},
		{"kind": "horde", "count": 3}]
	DB.floors = DB.floors.merged({"plans": [plan], "generator": false}, true)
	GameAPI.start_life({"seed": 11, "overrides": {"phase.paths.layout": "ring", "phase.route.random": false,
		"phase.route.shop_every_floors": 0, "phase.route.event.enabled": false, "phase.boss_card.enabled": false,
		"phase.route.encounters.max_same_per_floor": 9, "phase.transitions.start_title": _o.has("title")}})
	_panel = get_tree().root.find_children("*", "SidePanelJ4", true, false)[0]
	_nests = get_tree().root.find_child("Cellar", true, false).get_node(^"Nests")
	for at: int in TRAP_AT:
		Run.machines.build(TRAP_AT[at], true, at)
	GameAPI.decide({"id": "schematics_mark_seen", "params": {"ids": Run.schematics.new_ids.duplicate()}})
	for s: StringName in [&"phase_changed", &"wave_started", &"wave_cleared", &"encounter_opened", &"gift_taken"]:
		EventBus.connect(s, func(p: Dictionary) -> void: _say(String(s)))
	await _wait(0.4)
	RenderingServer.render_loop_enabled = true
	_mouse(_at)
	while SceneTransition3D.covering(get_tree()) or Hourglass.is_paused_by(Hourglass.PAUSE_CLOCK_START) \
			or not StartButton.of(self).ready_to_press():
		await get_tree().process_frame
	_say("sala")
	await _wait(float(_o["prep"]))
	await _go(StartButton.of(self).get_global_rect().get_center())
	await _click()
	await _wait(0.3)
	if Run.phase.phase != PhaseSystem.WAVE:
		GameAPI.decide({"id": "start_wave"})
	_say("fala")
	await _until(func() -> bool: return Run.phase.phase == PhaseSystem.CLEARED, float(_o["wave"]))
	if Run.phase.phase != PhaseSystem.CLEARED:
		GameAPI.decide({"id": PhaseSystem.ACTION_DEBUG_SKIP})
		await _until(func() -> bool: return Run.phase.phase == PhaseSystem.CLEARED, 3.0)
	_say("po fali")
	await _wait(3.0)
	GameAPI.decide({"id": PhaseSystem.ACTION_ADVANCE})
	await _until(func() -> bool: return Run.phase.phase == PhaseSystem.ENCOUNTER, 8.0)
	_say("event")
	await _wait(6.0)
	_say("odbior %s" % GameAPI.decide({"id": GIFT.ACTION}).get("ok"))
	await _wait(3.0)
	GameAPI.decide({"id": PhaseSystem.Encounter.ACTION_LEAVE})
	_say("wyjscie")
	await _wait(3.0)
	EventBus.emit(&"quit_requested", {})
	await get_tree().process_frame
	get_tree().quit()


func _say(what: String) -> void:
	var hub := AudioHub.instance
	print("FILM %6.2f %-16s faza=%s muzyka=%s dzwieki=%s" % [Engine.get_frames_drawn() / float(_o["fps"]), what,
		Run.phase.phase if Run.is_alive else &"", hub.music_id if hub != null else "-",
		hub.last_ids.slice(-6) if hub != null else []])
