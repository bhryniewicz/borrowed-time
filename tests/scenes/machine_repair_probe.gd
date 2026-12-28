# Sonda życia pułapki (29.12.2026): sala z czterema stopniami uszkodzenia i karta Maszyny z pozycją STAN (NAPRAW).
# godot --path . res://tests/scenes/machine_repair_probe.tscn --write-movie X.avi --fixed-fps 20 -- --shots=<katalog>
#   [--lang=pl|en] [--rm]
extends Node

const MAIN := preload("res://scenes/main/main.tscn")
const TRAPS: Array[StringName] = [&"salt_pump", &"horn_crusher", &"exorcism_bell", &"sacred_light"]
const LIFE: Array[float] = [1.0, 0.74, 0.3, 0.0]  # pełna, lekko, mocno, zniszczona

var _o := {"shots": "", "lang": "pl"}


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		_o[a.trim_prefix("--").get_slice("=", 0)] = a.get_slice("=", 1)
	Save.enabled = false
	Settings.persist = false
	Settings.reduce_motion = _o.has("rm")
	TranslationServer.set_locale(str(_o["lang"]))
	var main := MAIN.instantiate()
	(main.get_node("Debug") as CanvasLayer).visible = false
	add_child(main)
	_run.call_deferred()


func _run() -> void:
	RenderingServer.render_loop_enabled = false
	await _start()
	var cellar := get_tree().root.find_child("Cellar", true, false)
	var ms := Run.machines.instances
	for i in LIFE.size():
		if LIFE[i] < 1.0:
			Run.phase.health._hurt(ms[i], ms[i].hp_max * (1.0 - LIFE[i]))
	await _wait(1.2)
	await _shot("sala")
	for i in LIFE.size():
		await _open(cellar, ms[i].id)
		await _shot("karta_%d" % i)
		await _close()
	var had := Run.scrap
	Run.spend(&"scrap", had, &"probe")
	await _open(cellar, ms[2].id)
	await _shot("karta_brak")
	await _close()
	Run.earn(&"scrap", had, &"probe")
	await _open(cellar, ms[3].id)
	var field := _node("Repair").find_child("Field", true, false) as Control
	await _hover(field)
	await _shot("karta_najechana")
	_press(field)
	for f in 4:
		await _wait(0.12)
		await _shot("naprawa_%d" % f)
	await _wait(1.2)
	await _shot("karta_po")
	await _close()
	await _shot("sala_po")
	get_tree().quit()


func _start() -> void:
	GameAPI.start_life({"seed": 5, "overrides": {"phase.enabled": true, "phase.transitions.start_title": false,
		"phase.boss_card.enabled": false, "phase.route.event.enabled": false}})
	Run.slots_total = 99
	for m in Run.machines.instances.duplicate():
		Run.machines.dismantle(m.id, &"debug")
	for t in TRAPS:
		Run.machines.build(t, true)
	for c: String in ["garnet", "quartz"]:  # podpisy osadzonych kryształów w ciaśniejszym dziale gniazd
		Run.add_crystal(StringName(c), 1, &"probe")
		GameAPI.decide({"id": "insert_crystal", "params": {"machine": Run.machines.instances[3].id, "crystal": c}})
	Run.earn(&"blood", 900, &"probe")
	Run.earn(&"scrap", 20, &"probe")
	GameAPI.decide({"id": "schematics_mark_seen", "params": {"ids": Run.schematics.new_ids.duplicate()}})
	var hud := get_tree().root.find_child("PhaseHud", true, false) as PhaseHud
	var panel := get_tree().root.find_children("*", "SidePanelJ4", true, false)[0] as SidePanelJ4
	while not hud.visible or SceneTransition3D.covering(get_tree()) \
			or Hourglass.is_paused_by(Hourglass.PAUSE_CLOCK_START) or not panel.play_button().ready_to_press():
		await get_tree().process_frame
	hud.sign_view.clear()


func _node(id: String) -> Control:
	return _panel().sheet().find_child(id, true, false) as Control


func _panel() -> MachinePanel:
	return (get_tree().root.find_child("MachinesScreen", true, false) as MachinesScreen).panel()


func _open(cellar: Node, id: int) -> void:
	cellar.call("_open_detail", id)
	await _wait(2.0)


func _close() -> void:
	_panel().back_requested.emit()
	await _wait(1.6)


func _hover(c: Control) -> void:
	var e := InputEventMouseMotion.new()
	e.position = c.get_global_rect().get_center()
	e.global_position = e.position
	Input.parse_input_event(e)
	await _wait(0.2)


func _press(c: Control) -> void:
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = c.get_global_rect().get_center()
		e.global_position = e.position
		e.pressed = down
		Input.parse_input_event(e)


func _shot(n: String) -> void:
	RenderingServer.render_loop_enabled = true  # rysuje tylko klatki zrzutów – reszta czasu leci bez grafiki
	for i in 2:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_o["shots"], n])
	RenderingServer.render_loop_enabled = false


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout
