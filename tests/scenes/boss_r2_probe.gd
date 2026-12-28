# Boss 2 (iron_stoker) w prawdziwej grze: przygotowanie z zapowiedzią, klik PLAY, wejście, marsz, zapowiedź pary,
# otwarty ruszt, przegrzanie poniżej progu życia, śmierć. Na pokaz ustawione: plan piętra, boss, pułapki, jego życie;
# walka, umiejętność i ciosy są z gry.
#   xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --audio-driver Dummy --path .
#     res://tests/scenes/boss_r2_probe.tscn --write-movie <avi> --fixed-fps 30 --
#     [--hp=<n>] [--limit=<s>] [--shots=<kat>]
#   --card: ze scenką wejścia bossa, --rm: „Ogranicz ruch”, --locale=en
extends "res://tests/scenes/nests_probe.gd"

const BOSS := "iron_stoker"
const PLAN: Array[Dictionary] = [{"kind": "horde", "count": 3, "boss": "mini"}]
const TRAP_AT := {3: &"fear_condenser", 1: &"salt_pump", 4: &"salt_pump", 8: &"exorcism_bell", 11: &"salt_pump"}


func _run() -> void:
	_o.merge({"hp": "1900", "limit": "70"})
	var plan := PLAN.duplicate(true)
	if _o.has("card"):  # scenka stoi przed salą bossa, więc potrzebna jest sala przed nią (przebiega poza filmem)
		plan.push_front({"kind": "wave", "count": 1})
	DB.floors = DB.floors.merged({"plans": [plan], "generator": false}, true)
	DB.bosses = DB.bosses.filter(func(b: Dictionary) -> bool: return b["pool"] != "random" or b["id"] == BOSS)
	GameAPI.start_life({"seed": 11, "overrides": {"phase.paths.layout": "ring", "phase.paths.boss_speed_px_s.mini": 35,
		"phase.route.shop_every_floors": 0, "phase.route.event.enabled": false, "phase.boss_card.enabled": _o.has("card"),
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
	if _o.has("card"):
		await _until(func() -> bool: return Run.phase.phase == PhaseSystem.BOSS_CARD, 90.0)
		_mark("scenka", {})
	else:
		await _wait(0.4)
	RenderingServer.render_loop_enabled = true
	_mouse(_at)
	while SceneTransition3D.covering(get_tree()) or Hourglass.is_paused_by(Hourglass.PAUSE_CLOCK_START) \
			or not _panel.play_button().ready_to_press():
		await get_tree().process_frame
	_mark("przygotowanie", {})
	await _wait(3.0)
	await _shot("00_przed_play")
	await _go((_panel.play_button().get_node(^"Hit") as Control).get_global_rect().get_center())
	await _click()
	_mark("play", {})
	await _until(func() -> bool: return Run.phase.boss_hp_max > 0, 12.0)
	var t := 0.0
	var next := 1.0
	while t < float(_o["limit"]) and Run.phase.boss_hp_max > 0:
		await get_tree().process_frame
		t += get_process_delta_time()
		if t >= next:
			next += 2.0
			await _shot("walka_%02d" % int(t))
	_mark("koniec", {})
	await _wait(2.6)
	await _shot("99_koniec")
	EventBus.emit(&"quit_requested", {})


func _until(done: Callable, limit: float) -> void:
	var t := 0.0
	while t < limit and not done.call():
		await get_tree().process_frame
		t += get_process_delta_time()


func _mark(n: String, p: Dictionary) -> void:
	print("ZNAK %d %s %s faza=%s boss=%s/%s" % [Engine.get_process_frames(), n, JSON.stringify(p).left(160),
		Run.phase.phase, Run.phase.boss_hp, Run.phase.boss_hp_max])
