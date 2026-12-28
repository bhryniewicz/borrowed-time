# Film z bossem 8 „Odwrócony” (28.12.2026): prawdziwa gra, prawdziwa mysz i PLAY. Na pokaz ustawione: jedyny losowy
# boss = turned_back, plan piętra = sama horda, gotowe pułapki, życie bossa (--hp). Umiejętność z prawdziwymi liczbami.
#   xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --audio-driver Dummy --path .
#     res://tests/scenes/boss_r8_probe.tscn --write-movie <avi> --resolution 1280x720 --fixed-fps 30 --
#     [--hp=2600] [--rm] [--look]
extends "res://tests/scenes/roads_full_probe.gd"

const BOSS := "turned_back"
const OWN_TRAPS := {&"fear_condenser": 4, &"salt_pump": 1, &"sigil_projector": 7}


func _run() -> void:
	_o.merge({"hp": "2600", "boss_s": "110", "count": "3"})
	DB.bosses = DB.bosses.filter(func(b: Dictionary) -> bool: return b["pool"] != "random" or b["id"] == BOSS)
	DB.floors = DB.floors.merged({"plans": [[{"kind": "horde", "count": int(_o["count"]), "boss": "main"}]],
		"generator": false}, true)
	GameAPI.start_life({"seed": 11, "overrides": {"phase.route.shop_every_floors": 0,
		"phase.route.event.enabled": false, "phase.boss_card.enabled": false, "phase.boss.main_hp": int(_o["hp"])}})
	_panel = get_tree().root.find_children("*", "SidePanelJ4", true, false)[0]
	_nests = get_tree().root.find_child("Cellar", true, false).get_node(^"Nests")
	for id: StringName in OWN_TRAPS:
		Run.schematics.grant(id, &"debug")
		Run.machines.build(id, true, OWN_TRAPS[id])
	GameAPI.decide({"id": "schematics_mark_seen", "params": {"ids": Run.schematics.new_ids.duplicate()}})
	Run.phase.ability.id = ""
	Run.phase.ability.prepare(Run.phase.ability_boss())  # numery po postawieniu pułapek na pokaz
	EventBus.boss_ability_fired.connect(func(p: Dictionary) -> void: _mark(str(p["ability"])))
	EventBus.boss_ability_announced.connect(func(_p: Dictionary) -> void: _mark("zapowiedz_kolca"))
	EventBus.boss_killed.connect(func(_p: Dictionary) -> void: _mark("smierc"))
	await _wait(0.4)
	RenderingServer.render_loop_enabled = true
	_mouse(_at)
	while SceneTransition3D.covering(get_tree()) or Hourglass.is_paused_by(Hourglass.PAUSE_CLOCK_START) \
			or not _panel.play_button().ready_to_press():
		await get_tree().process_frame
	_mark("przed_play")
	await _wait(3.5)
	if _o.has("look"):
		get_tree().quit()
		return
	await _play()
	await _wait(1.0)
	if Run.phase.phase == PhaseSystem.HORDE_READY:  # horda jako pierwszy wpis planu ma własny PLAY
		await _until(func() -> bool: return _panel.play_button().ready_to_press(), 6.0)
		await _play()
	await _until(func() -> bool: return Run.phase.boss_hp_max > 0, 12.0)
	_mark("boss")
	await _until(func() -> bool: return Run.phase.boss_hp_max > 0 and Run.phase.boss_hp <= 0 \
		or Run.phase.phase != PhaseSystem.HORDE, float(_o["boss_s"]))
	_mark("koniec")
	await _wait(3.0)
	get_tree().quit()


## Zdarzenia myszy w px okna (film w 1280×720), ręka i `_at` w px gry.
func _mouse(at: Vector2) -> void:
	var k := get_viewport().get_final_transform()
	var m := InputEventMouseMotion.new()
	m.position = k * at
	m.global_position = m.position
	m.relative = k.basis_xform(at - _at)
	_at = at
	_hand.position = at
	Input.parse_input_event(m)


func _click(twice := false) -> void:
	for i in 2 if twice else 1:
		for down: bool in [true, false]:
			var b := InputEventMouseButton.new()
			b.button_index = MOUSE_BUTTON_LEFT
			b.pressed = down
			b.double_click = i == 1 and down
			b.position = get_viewport().get_final_transform() * _at
			b.global_position = b.position
			Input.parse_input_event(b)
			await get_tree().process_frame
