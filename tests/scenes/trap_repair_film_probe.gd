# Film życia pułapek w prawdziwej grze i prawdziwą myszą (30.12.2026): fala bije pułapki → pasek → zniszczona (trójkąt)
# → po fali dwuklik, karta, koszt w Zaworach, NAPRAW → sala: błysk i zwykła pułapka.
# Ustawione na pokaz: plan piętra, pułapki, siła i życie stworów, Zawory; walka i naprawa są z gry.
#   xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --audio-driver Dummy --path .
#     res://tests/scenes/trap_repair_film_probe.tscn --write-movie <avi> --fixed-fps 30 --
#     [--attack=<n>] [--count=<n>] [--blind=<s>: tyle marszu przed walką bez rysowania – do wycięcia]
#   --stills=1 --shots=<kat>: bez walki, pułapki od razu nadpsute i zniszczone (kadry sali i kart).
# Wypisuje „ZNAK <klatka> <co>”.
extends "res://tests/scenes/boss_film_probe.gd"

const SCRAP := 14
const STAND := {3: &"fear_condenser", 1: &"salt_pump", 4: &"sacred_light", 8: &"exorcism_bell", 11: &"relic_mill"}
const LEFT := {3: 0.7, 1: 0.0, 4: 1.0, 8: 0.0, 11: 0.3}  # kadry: część życia, która została


func _run() -> void:
	_o.merge({"attack": "80", "count": "10", "blind": "0"})
	var plan: Array[Dictionary] = [{"kind": "wave", "count": int(_o["count"]), "attack": float(_o["attack"])},
		{"kind": "wave", "count": 4}, {"kind": "horde", "count": 2}]
	DB.floors = DB.floors.merged({"plans": [plan], "generator": false}, true)
	GameAPI.start_life({"seed": 11, "overrides": {"phase.paths.layout": "ring", "phase.route.random": false,
		"phase.route.shop_every_floors": 0, "phase.route.event.enabled": false, "phase.reach.enabled": false}})
	_panel = get_tree().root.find_children("*", "SidePanelJ4", true, false)[0]
	_nests = get_tree().root.find_child("Cellar", true, false).get_node(^"Nests")
	for at: int in STAND:
		Run.machines.build(STAND[at], true, at)
	Run.earn(&"scrap", SCRAP - Run.scrap, &"probe")
	GameAPI.decide({"id": "schematics_mark_seen", "params": {"ids": Run.schematics.new_ids.duplicate()}})
	for s: StringName in [&"phase_changed", &"machine_broken", &"machine_repaired"]:
		EventBus.connect(s, func(p: Dictionary) -> void: _mark(s, p))
	if _o.has("stills"):
		await _stills()
		return
	await _wait(0.4)
	_mouse(_at)
	await _ready_to_play()
	RenderingServer.render_loop_enabled = true
	_mark("start", {})
	await _wait(0.6)
	await _press_play()
	await _go(Vector2(1000, 960))
	RenderingServer.render_loop_enabled = false
	await _wait(float(_o["blind"]))
	RenderingServer.render_loop_enabled = true
	_mark("obraz", {})
	await _until(func() -> bool: return Run.phase.phase == PhaseSystem.BREAK, 40.0)
	_mark("przerwa", {})
	await _wait(1.6)
	await _repair_worst()
	await _wait(1.8)
	_mark("koniec", {})
	get_tree().quit()


func _stills() -> void:
	await _ready_to_play()
	for m: MachineSystem.MachineInst in Run.machines.instances:
		if LEFT.get(m.cells[0], 1.0) < 1.0:
			Run.phase.health._hurt(m, m.hp_max * (1.0 - float(LEFT[m.cells[0]])))
	await _wait(1.0)
	RenderingServer.render_loop_enabled = true
	_mouse(Vector2(1100, 1010))
	await _wait(0.2)
	await _shot("sala")
	for at: int in [1, 11]:
		var m: MachineSystem.MachineInst = Run.machines.instances.filter(
			func(i: MachineSystem.MachineInst) -> bool: return i.cells[0] == at)[0]
		var tabs := _panel.tabs()
		tabs.open(&"machines", {"machine": String(m.def_id), "inst": m.id})
		RenderingServer.render_loop_enabled = false
		await _wait(1.6)
		RenderingServer.render_loop_enabled = true
		await _shot("karta_%s" % m.def_id)
		await _key(KEY_ESCAPE)
		RenderingServer.render_loop_enabled = false
		await _wait(1.0)
	get_tree().quit()


## Najgorsza pułapka: dwuklik na sali, karta, NAPRAW, wstecz.
func _repair_worst() -> void:
	var worst: MachineSystem.MachineInst = Run.machines.instances[0]
	for m: MachineSystem.MachineInst in Run.machines.instances:
		if m.hp / m.hp_max < worst.hp / worst.hp_max:
			worst = m
	var view: MachineView
	for v: MachineView in get_tree().root.find_children("*", "MachineView", true, false):
		if v.machine_id == worst.id:
			view = v
	await _go(view.global_position + Vector2(48, 60))
	await _wait(0.4)
	await _click(true)
	_mark("karta", {})
	await _wait(1.8)
	var ms := get_tree().root.find_child("MachinesScreen", true, false) as MachinesScreen
	var field := ms.panel().sheet().find_child("Repair", true, false).find_child("Field", true, false) as Control
	await _go(field.get_global_rect().get_center())
	await _wait(0.7)
	await _click()
	_mark("klik_napraw", {})
	await _wait(1.0)
	await _key(KEY_ESCAPE)
	_mark("sala", {})
