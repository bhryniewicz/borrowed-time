# Boss 1 (boiler_warden) w prawdziwej grze: przygotowanie z zapowiedzią, klik PLAY, wejście, marsz, latarnia, zawór,
# zgaszenie, śmierć. Ustawione na pokaz: plan piętra, boss, pułapki, życie bossa; walka, umiejętność i ciosy są z gry.
#   xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --audio-driver Dummy --path .
#     res://tests/scenes/boss_r1_probe.tscn --write-movie <avi> --fixed-fps 30
#     -- [--hp=<n>] [--limit=<s>] [--shots=<kat>]
#   Zaklęcie z automatu na pokaz zgaszenia: --cast=<s walki>.
extends "res://tests/scenes/nests_probe.gd"

const BOSS := "boiler_warden"
const PLAN: Array[Dictionary] = [{"kind": "horde", "count": 3, "boss": "mini"}]
const TRAP_AT := {3: &"fear_condenser", 1: &"salt_pump", 4: &"salt_pump", 8: &"exorcism_bell", 11: &"salt_pump"}


func _run() -> void:
	_o.merge({"hp": "1500", "limit": "60", "cast": "9", "bolts": "4"})
	DB.floors = DB.floors.merged({"plans": [PLAN.duplicate(true)], "generator": false}, true)
	DB.bosses = DB.bosses.filter(func(b: Dictionary) -> bool: return b["pool"] != "random" or b["id"] == BOSS)
	GameAPI.start_life({"seed": 11, "overrides": {"phase.paths.layout": "ring", "phase.paths.boss_speed_px_s.mini": 45,
		"phase.route.shop_every_floors": 0, "phase.route.event.enabled": false, "phase.boss_card.enabled": false,
		"phase.boss.mini_hp": int(_o["hp"]),
		"phase.boss.random_hp": int(_o["hp"])}})
	_panel = get_tree().root.find_children("*", "SidePanelJ4", true, false)[0]
	_nests = get_tree().root.find_child("Cellar", true, false).get_node(^"Nests")
	for at: int in TRAP_AT:
		Run.machines.build(TRAP_AT[at], true, at)
	GameAPI.decide({"id": "schematics_mark_seen", "params": {"ids": Run.schematics.new_ids.duplicate()}})
	for s: StringName in [&"boss_spawned", &"boss_killed", &"boss_ability_announced", &"boss_ability_fired"]:
		EventBus.connect(s, func(p: Dictionary) -> void: _mark("%s %s" % [s, p.get("ability", "")], p))
	GameAPI.decide({"id": "start_wave"})  # plan bez zwykłej fali: od razu przygotowanie do bossa
	await _wait(0.4)
	RenderingServer.render_loop_enabled = true
	_mouse(_at)
	while SceneTransition3D.covering(get_tree()) or Hourglass.is_paused_by(Hourglass.PAUSE_CLOCK_START) \
			or not _panel.play_button().ready_to_press():
		await get_tree().process_frame
	_mark("przygotowanie", {})
	await _wait(3.4)
	await _shot("0_przed_play")
	await _go((_panel.play_button().get_node(^"Hit") as Control).get_global_rect().get_center())
	await _click()
	_mark("play", {})
	await _wait(0.3)
	if Run.phase.phase == PhaseSystem.HORDE_READY:  # bez okna (--headless) mysz nie trafia w przycisk
		print("PLAY: klik nie zadziałał, start akcją")
		GameAPI.decide({"id": "start_horde"})
	await _until(func() -> bool: return Run.phase.boss_hp_max > 0, 12.0)
	var t := 0.0
	var next := 1.0
	var cast := float(_o["cast"])
	while t < float(_o["limit"]) and Run.phase.boss_hp_max > 0:
		await get_tree().process_frame
		t += get_process_delta_time()
		if t >= cast:
			cast = INF
			_strike()
		if t >= next:
			next += 2.0
			await _shot("walka_%02d" % int(t))
	_mark("koniec", {})
	await _wait(2.4)
	await _shot("9_koniec")
	EventBus.emit(&"quit_requested", {})


## Prawdziwe zaklęcie z automatu, tyle razy, żeby starczyło na zgaszenie latarni.
func _strike() -> void:
	_mark("zaklecie", {})
	Run.battle._cast("bolt", int(_o["bolts"]))


func _until(done: Callable, limit: float) -> void:
	var t := 0.0
	while t < limit and not done.call():
		await get_tree().process_frame
		t += get_process_delta_time()


func _mark(n: String, p: Dictionary) -> void:
	print("ZNAK %d %s %s faza=%s zegar=%s boss=%s/%s" % [Engine.get_process_frames(), n, JSON.stringify(p).left(160),
		Run.phase.phase, Hourglass.is_paused(), Run.phase.boss_hp, Run.phase.boss_hp_max])
