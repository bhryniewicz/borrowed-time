# Film kontrolny dróg i gniazd (27.12.2026): prawdziwa gra i prawdziwa mysz. Zapowiedź → zakup i gniazdo → PLAY → fala
# z dwóch stron → przeniesienie w przerwie → horda z bossem. Tylko plan piętra i liczba wejść są ustawione na pokaz.
#   xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --audio-driver Dummy --path .
#     res://tests/scenes/roads_full_probe.tscn --write-movie <avi> --fixed-fps 24 -- [--boss_s=<s>] [--count=<n>]
extends "res://tests/scenes/nests_probe.gd"

const SHOW_PLAN: Array[Dictionary] = [{"kind": "wave", "count": 9}, {"kind": "horde", "count": 5}]
const START := {&"fear_condenser": 10}
const WAVE_MAX_S := 60.0


func _run() -> void:
	_o.merge({"boss_s": "20", "count": "8"})
	var plan := SHOW_PLAN.duplicate(true)
	plan[0]["count"] = int(_o["count"])
	DB.floors = DB.floors.merged({"plans": [plan], "generator": false}, true)
	GameAPI.start_life({"seed": 11, "overrides": {"phase.paths.first_wave_paths": 2,
		"phase.paths.home_share": 0.5,
		"phase.route.shop_every_floors": 0, "phase.route.event.enabled": false,
		"phase.boss_card.enabled": false}})
	_panel = get_tree().root.find_children("*", "SidePanelJ4", true, false)[0]
	_nests = get_tree().root.find_child("Cellar", true, false).get_node(^"Nests")
	Run.earn(&"blood", 400, &"probe")
	Run.schematics.grant(&"salt_pump", &"debug")
	for id: StringName in START:
		Run.machines.build(id, true, START[id])
	GameAPI.decide({"id": "schematics_mark_seen", "params": {"ids": Run.schematics.new_ids.duplicate()}})
	await _wait(0.4)
	_mark("start")
	RenderingServer.render_loop_enabled = true
	_mouse(_at)
	while SceneTransition3D.covering(get_tree()) or Hourglass.is_paused_by(Hourglass.PAUSE_CLOCK_START) \
			or not _panel.play_button().ready_to_press():
		await get_tree().process_frame
	await _wait(1.5)
	_mark("zapowiedz")
	await _open_permit(&"salt_pump", "")
	await _go(_nest(4))
	await _wait(0.5)
	await _go(_nest(1))
	await _wait(0.8)
	_mark("wskazanie")
	await _click()
	await _wait(1.5)
	await _play()
	_mark("fala")
	await _until(func() -> bool: return Run.phase.phase != PhaseSystem.WAVE, WAVE_MAX_S)
	_mark("przerwa")
	await _until(func() -> bool: return _panel.play_button().ready_to_press(), 10.0)
	await _wait(0.8)
	await _move(1, 8)
	_mark("przeniesiona")
	await _play()
	await _until(func() -> bool: return Run.phase.boss_hp_max > 0, 12.0)
	_mark("boss")
	await _until(func() -> bool: return Run.phase.phase != PhaseSystem.HORDE, float(_o["boss_s"]))
	_mark("koniec")
	await _wait(1.0)
	EventBus.emit(&"quit_requested", {})


func _move(from: int, to: int) -> void:
	await _go(_nest(from))
	await _click(true)
	await _wait(1.2)
	var row := get_tree().root.find_child("Move", true, false)
	if row == null:
		print("BRAK KARTY")
		return
	await _go((row.get_node(^"Field") as Control).get_global_rect().get_center())
	await _wait(0.3)
	await _click()
	await _wait(0.8)
	await _go(_nest(to))
	await _wait(0.8)
	_mark("przenoszenie")
	await _click()
	await _wait(1.2)


func _play() -> void:
	await _go((_panel.play_button().get_node(^"Hit") as Control).get_global_rect().get_center())
	await _click()


func _until(done: Callable, limit: float) -> void:
	var t := 0.0
	while t < limit and not done.call():
		await get_tree().process_frame
		t += get_process_delta_time()


func _mark(n: String) -> void:
	print("ZNAK %s %d faza=%s gniazda=%s krew=%s stwory=%d boss=%s/%s" % [n, Engine.get_process_frames(),
		Run.phase.phase, _slots(), Run.blood, Run.chute.rings.size() if &"rings" in Run.chute else -1, Run.phase.boss_hp,
		Run.phase.boss_hp_max])
