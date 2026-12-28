# Film losowego bossa od początku do końca w prawdziwej grze i prawdziwą myszą (28.12.2026): pasek trasy przed
# bossem → PLAY → krótka fala → scenka z ilustracją i sztandarem → sala, PLAY → boss drzwiami, droga, pułapki, śmierć.
# Ustawione na pokaz: plan piętra, który boss, pułapki, życie i siła ciosu bossa; reszta jest z gry.
#   xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --audio-driver Dummy --path .
#     res://tests/scenes/boss_film_probe.tscn --write-movie <avi> --fixed-fps 30
#     -- [--boss=<id z data/bosses.json>] [--hp=<n>] [--attack=<n>] [--card=<s scenki>] [--limit=<s>] [--old]
#   --old: bez fali i scenki, od razu sala (kadry dawnych bossów main i mini).
extends "res://tests/scenes/boss_r1_probe.gd"

func _run() -> void:
	_o.merge({"boss": BOSS, "hp": "1200", "attack": "3", "limit": "45", "card": "3.6"})
	var old := _o.has("old")
	var plan: Array[Dictionary] = [{"kind": "horde", "count": 3, "attack": 1, "boss_attack": float(_o["attack"])}]
	if not old:
		plan.push_front({"kind": "wave", "count": 3})
	DB.floors = DB.floors.merged({"plans": [plan], "generator": false}, true)
	GameAPI.start_life({"seed": 11, "overrides": {"phase.paths.layout": "ring", "phase.route.random": false,
		"phase.route.shop_every_floors": 0, "phase.route.event.enabled": false, "phase.boss_card.enabled": not old,
		"phase.boss.mini_hp": int(_o["hp"]),
		"phase.boss.random_hp": int(_o["hp"])}})
	Run.phase.bosses.floor_id = str(_o["boss"])
	if _o["boss"] == "main":  # rodzaj main ma tylko ostatnie piętro
		Run.phase.depths_total = 1
	_panel = get_tree().root.find_children("*", "SidePanelJ4", true, false)[0]
	_nests = get_tree().root.find_child("Cellar", true, false).get_node(^"Nests")
	for at: int in TRAP_AT:
		Run.machines.build(TRAP_AT[at], true, at)
	GameAPI.decide({"id": "schematics_mark_seen", "params": {"ids": Run.schematics.new_ids.duplicate()}})
	for s: StringName in [&"phase_changed", &"boss_spawned", &"boss_killed", &"boss_ability_fired", &"machine_hit"]:
		if EventBus.has_signal(s):
			EventBus.connect(s, func(p: Dictionary) -> void: _mark(s, p))
	if old:
		GameAPI.decide({"id": "start_wave"})
	await _wait(0.4)
	RenderingServer.render_loop_enabled = true
	_mouse(_at)
	await _wait(2.6)  # kurtyna piętra
	await _ready_to_play()
	if not old:
		await _go(Vector2(700, 90))  # pasek trasy: po fali jest boss
	_mark("trasa", {})
	await _wait(1.6)
	await _press_play()
	if not old:
		await _until(func() -> bool: return Run.phase.phase == PhaseSystem.BOSS_CARD, 25.0)
		_mark("scenka", {})
		await _wait(float(_o["card"]))
		await _click()
		await _wait(0.3)
		if DisplayServer.get_name() == "headless":
			GameAPI.decide({"id": PhaseSystem.BossCard.ACTION_DONE})
		await _until(func() -> bool: return Run.phase.phase == PhaseSystem.HORDE_READY, 10.0)
		await _ready_to_play()
		await _wait(0.8)
		await _press_play()
	await _until(func() -> bool: return Run.phase.boss_hp_max > 0, 12.0)
	await _until(func() -> bool: return Run.phase.boss_hp_max == 0, float(_o["limit"]))
	_mark("koniec", {})
	await _wait(2.4)
	EventBus.emit(&"quit_requested", {})


func _ready_to_play() -> void:
	while SceneTransition3D.covering(get_tree()) or Hourglass.is_paused_by(Hourglass.PAUSE_CLOCK_START) \
			or not _panel.play_button().ready_to_press():
		await get_tree().process_frame


## Klik, a gdyby wpadł w kurtynę – jeszcze raz. Bez okna (--headless) mysz nie trafia w przycisk: start akcją.
func _press_play() -> void:
	var from := Run.phase.phase
	await _go((_panel.play_button().get_node(^"Hit") as Control).get_global_rect().get_center())
	for i in 4:
		await _click()
		await _wait(0.4)
		if Run.phase.phase != from:
			break
		_mark("klik bez skutku", {})
		if DisplayServer.get_name() == "headless":
			GameAPI.decide({"id": "start_horde" if from == PhaseSystem.HORDE_READY else "start_wave"})
			break
	_mark("play", {})
