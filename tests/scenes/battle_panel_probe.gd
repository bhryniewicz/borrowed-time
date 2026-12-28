# Sonda wariantów prawego panelu w walce (`ui.battle_panel.variant`): przygotowanie → start hordy (długa walka) →
# spoczynek → kręcenie → zaklęcie → pusty ładunek → koniec fali.
# godot --path . res://tests/scenes/battle_panel_probe.tscn --write-movie X.png --fixed-fps 10 -- --variant=a
# Opcje jak w phase_hud_probe oraz [--souls=<n>] – Dusze na start walki,
# [--clock=<s>] – reszta czasu piętra (widać wskazówkę piętra). Na stdout `MARK <stan> <klatka>`.
extends "res://tests/scenes/phase_hud_probe.gd"


func _ready() -> void:
	_arg["souls"] = "30"
	_arg["clock"] = "525"
	_flags.append("--horda")
	super._ready()


func _horda() -> void:
	DB.balance.override("phase.boss.mini_hp", 5000)
	DB.balance.override("phase.boss.random_hp", 5000)
	_skip_to(PhaseSystem.HORDE_READY, 4, 1)
	_hud.sign_view.clear()
	while not _hud.visible or SceneTransition3D.covering(get_tree()) \
			or Hourglass.is_paused_by(Hourglass.PAUSE_CLOCK_START):
		await get_tree().process_frame
	Run.souls = int(_arg["souls"])
	Run.sand_ticks = DB.balance.s_to_ticks(float(_arg["clock"]))
	await _wait(0.5)
	_mark("start")
	GameAPI.decide({"id": PhaseSystem.ACTION_START_HORDE})
	await _wait(3.2)
	_mark("spoczynek")
	_lever().pull()
	await _wait(0.6)
	_mark("krecenie")
	await _wait(2.4)
	Run.battle._cast("bolt", 1)
	await _wait(0.25)
	_mark("wygrana")
	await _wait(1.6)
	Run.souls = 0
	await _wait(1.6)
	_mark("pusty")
	await _wait(0.6)
	_mark("koniec")
	while BattleReelSystem.active():
		GameAPI.decide({"id": PhaseSystem.ACTION_DEBUG_SKIP})
		GameAPI.advance(1)
	await _wait(1.6)
	get_tree().quit()


func _mark(n: String) -> void:
	print("MARK %s %d" % [n, Engine.get_process_frames()])
