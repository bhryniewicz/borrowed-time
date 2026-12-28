# Film życia pułapek w prawdziwej grze (29.12.2026): boss ze świtą bije pułapki → pasek, lekko, mocno, zniszczona →
# przerwa → prawdziwy dwuklik w zniszczoną → karta, koszt w Zaworach, NAPRAW → efekt naprawy → sala bez paska.
# Ustawione na pokaz: plan piętra, pułapki, życie bossa, siła ciosów i Zawory; walka i naprawa są z gry.
#   xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --audio-driver Dummy --path .
#     res://tests/scenes/trap_repair_film_probe.tscn --write-movie <avi> --fixed-fps 30
#     -- [--boss=<id>] [--hp=<n>] [--attack=<n>] [--fight=<s>]
# Wypisuje „ZNAK <klatka> <co>”; wybory po bossie robi akcjami – tę część wytnij z filmu (od `wybory` do `przerwa`).
extends "res://tests/scenes/boss_film_probe.gd"

const SCRAP := 14


func _run() -> void:
	_o.merge({"boss": BOSS, "hp": "1500", "attack": "30", "fight": "36"})
	var plan: Array[Dictionary] = [{"kind": "horde", "count": 5, "attack": 4, "boss_attack": float(_o["attack"])},
		{"kind": "wave", "count": 4}]
	DB.floors = DB.floors.merged({"plans": [plan], "generator": false}, true)
	GameAPI.start_life({"seed": 11, "overrides": {"phase.paths.layout": "ring", "phase.route.random": false,
		"phase.route.shop_every_floors": 0, "phase.route.event.enabled": false, "phase.boss_card.enabled": false,
		"phase.paths.boss_speed_px_s.mini": 75, "phase.boss.mini_hp": int(_o["hp"]),
		"phase.boss.random_hp": int(_o["hp"]), "phase.descend_offers_max": 0}})
	Run.phase.bosses.floor_id = str(_o["boss"])
	_panel = get_tree().root.find_children("*", "SidePanelJ4", true, false)[0]
	_nests = get_tree().root.find_child("Cellar", true, false).get_node(^"Nests")
	for at: int in TRAP_AT:
		Run.machines.build(TRAP_AT[at], true, at)
	Run.earn(&"scrap", SCRAP - Run.scrap, &"probe")
	GameAPI.decide({"id": "schematics_mark_seen", "params": {"ids": Run.schematics.new_ids.duplicate()}})
	for s: StringName in [&"phase_changed", &"boss_spawned", &"boss_killed", &"machine_hit", &"machine_broken",
			&"machine_repaired"]:
		EventBus.connect(s, func(p: Dictionary) -> void: _mark(s, p))
	GameAPI.decide({"id": "start_wave"})
	await _wait(0.4)
	RenderingServer.render_loop_enabled = true
	_mouse(_at)
	await _ready_to_play()
	_mark("start", {})
	await _wait(1.0)
	await _press_play()
	await _go(Vector2(1100, 1010))
	await _until(func() -> bool: return Run.phase.boss_hp_max > 0, 12.0)
	await _until(func() -> bool: return Run.phase.boss_hp_max == 0, float(_o["fight"]))
	_mark("po_bossie", {})
	await _wait(1.2)
	_mark("wybory", {})
	await _choices()
	await _wait(2.5)
	_mark("przerwa", {})
	await _wait(1.4)
	await _repair_worst()
	await _wait(2.2)
	_mark("koniec", {})
	get_tree().quit()


func _choices() -> void:
	for i in 120:
		if Run.phase.phase in [PhaseSystem.BREAK, PhaseSystem.PREP_START]:
			return
		var on := GameAPI.available_actions().filter(func(a: Dictionary) -> bool: return bool(a["enabled"]))
		print("  faza ", Run.phase.phase, ": ", on.map(func(a: Dictionary) -> String: return str(a["id"])))
		for a: Dictionary in on:
			var id := str(a["id"])
			if ("pick" in id or "reward" in id or "skip" in id or "choose" in id) and not "debug" in id:
				GameAPI.decide({"id": a["id"], "params": a.get("params", {})})
				break
		await _wait(0.5)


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
	await _wait(0.6)
	await _click(true)
	_mark("karta", {})
	await _wait(2.6)
	var ms := get_tree().root.find_child("MachinesScreen", true, false) as MachinesScreen
	var field := ms.panel().sheet().find_child("Repair", true, false).find_child("Field", true, false) as Control
	await _go(field.get_global_rect().get_center())
	await _wait(1.3)
	await _click()
	_mark("klik_napraw", {})
	await _wait(2.6)
	await _key(KEY_ESCAPE)
	_mark("sala", {})
