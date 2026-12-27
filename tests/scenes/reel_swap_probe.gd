# Sonda przejścia panel przygotowań ↔ bojowy (ReelModeSwap, `ui.reel_mode_swap`): przygotowanie → start fali → przerwa.
# godot --path . res://tests/scenes/reel_swap_probe.tscn --write-movie X.png --fixed-fps 30 -- --variant=a|b|old
# Opcje jak w phase_hud_probe oraz [--spin] – jedno kręcenie, [--off] – dawna przemiana (krąg światła), [--rm] –
# przenikanie, [--souls=<n>]. Na stdout `MARK <chwila> <klatka>`.
extends "res://tests/scenes/phase_hud_probe.gd"


func _ready() -> void:
	_arg["souls"] = "60"
	_flags.append("--horda")
	super._ready()


func _horda() -> void:
	DB.balance.override("ui.reel_mode_swap.on", not "--off" in _flags)
	_hud.sign_view.clear()
	while not _hud.visible or SceneTransition3D.covering(get_tree()) \
			or Hourglass.is_paused_by(Hourglass.PAUSE_CLOCK_START):
		await get_tree().process_frame
	Run.souls = int(_arg["souls"])
	await _wait(0.6)
	_mark("wejscie")
	GameAPI.decide({"id": PhaseSystem.ACTION_START_WAVE})
	await _wait(2.3)
	if "--spin" in _flags:
		_lever().pull()
		await _wait(3.0)
	_mark("powrot")
	while BattleReelSystem.active():
		GameAPI.decide({"id": PhaseSystem.ACTION_DEBUG_SKIP})
		GameAPI.advance(1)
	await _wait(1.6)
	_mark("koniec")
	get_tree().quit()


func _mark(n: String) -> void:
	print("MARK %s %d" % [n, Engine.get_process_frames()])
