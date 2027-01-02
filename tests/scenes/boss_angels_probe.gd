# Umiejętności Aniołów w prawdziwej grze (02.01.2027): zapowiedź, start, walka.
# Ustawione na pokaz: plan piętra, boss, pułapki, życie, krótsze przerwy, decyzje gracza w postoju
# (siarka: odpuszcza, a pierwszą wiszącą chmurę pali zaklęciem po --burn s). Reszta z gry.
#   xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --audio-driver Dummy --path .
#     res://tests/scenes/boss_angels_probe.tscn --write-movie <avi> --fixed-fps 20
#     -- --boss=<angel_sulphur|angel_nimbus> [--limit=<s>] [--count=<stworów>] [--first=<s>] [--burn=<s>] [--rm]
extends "res://tests/scenes/boss_r1_probe.gd"

var _told := 0


func _run() -> void:
	_o.merge({"boss": "angel_sulphur", "hp": "9000", "limit": "26", "count": "14", "first": "3", "every": "9",
		"burn": "4"})
	var plan: Array[Dictionary] = [{"kind": "horde", "count": int(_o["count"])}]
	DB.floors = DB.floors.merged({"plans": [plan], "generator": false}, true)
	GameAPI.start_life({"seed": 11, "overrides": {"phase.paths.layout": "ring", "phase.route.random": false,
		"phase.route.shop_every_floors": 0, "phase.route.event.enabled": false, "phase.boss_card.enabled": false,
		"phase.boss.mini_hp": int(_o["hp"]), "phase.boss.random_hp": int(_o["hp"]),
		"phase.boss.main_hp": int(_o["hp"]), "boss_abilities.%s.every_s" % _o["boss"]: float(_o["every"])}})
	Run.phase.bosses.floor_id = str(_o["boss"])
	_panel = get_tree().root.find_children("*", "SidePanelJ4", true, false)[0]
	_nests = get_tree().root.find_child("Cellar", true, false).get_node(^"Nests")
	for at: int in TRAP_AT:
		Run.machines.build(TRAP_AT[at], true, at)
	Run.earn(&"souls", 60, &"probe")
	GameAPI.decide({"id": "schematics_mark_seen", "params": {"ids": Run.schematics.new_ids.duplicate()}})
	for s: StringName in [&"boss_spawned", &"boss_killed", &"boss_ability_announced", &"boss_ability_fired"]:
		EventBus.connect(s, func(p: Dictionary) -> void: _mark("%s %s" % [s, p.get("ability", "")], p))
	EventBus.boss_ability_announced.connect(_answer)
	GameAPI.decide({"id": "start_wave"})
	Run.phase.ability.prepare(str(_o["boss"]))
	await _wait(0.4)
	RenderingServer.render_loop_enabled = true
	_mouse(_at)
	while SceneTransition3D.covering(get_tree()) or Hourglass.is_paused_by(Hourglass.PAUSE_CLOCK_START) \
			or not StartButton.of(self).ready_to_press():
		await get_tree().process_frame
	_mark("przygotowanie", {})
	await _go(StartButton.of(self).get_global_rect().get_center() + Vector2(0, 62))  # pasek zapowiedzi: kartka
	await _wait(1.5)
	await _go(StartButton.of(self).get_global_rect().get_center())
	await _click()
	await _wait(0.3)
	if Run.phase.phase == PhaseSystem.HORDE_READY:
		GameAPI.decide({"id": "start_horde"})
	_hand.visible = false
	await _until(func() -> bool: return Run.phase.boss_hp_max > 0, 12.0)
	Run.phase.ability.script_obj.left_s = float(_o["first"])
	await _until(func() -> bool: return Run.phase.boss_hp_max == 0, float(_o["limit"]))
	_mark("koniec", {})
	EventBus.emit(&"quit_requested", {})


func _answer(_p: Dictionary) -> void:
	_told += 1
	var n := _told
	await _wait(1.6)
	if Hourglass.is_paused_by(Hourglass.PAUSE_BOSS_HOLD):
		_mark("odpuszcza", {})
		GameAPI.decide({"id": "boss_pass"})
	if n == 1 and _o["boss"] == "angel_sulphur":
		await _wait(3.0 + float(_o["burn"]))
		_mark("zaklecie", {})
		Run.battle._cast("bolt", 1)
