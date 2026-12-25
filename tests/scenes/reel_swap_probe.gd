# Sonda przemiany automatu (ReelModeSwap, `ui.reel_mode_swap`): przygotowanie → start fali → jedno kręcenie → przerwa.
# godot --path . res://tests/scenes/reel_swap_probe.tscn --write-movie X.png --fixed-fps 20
# Opcje jak w phase_hud_probe oraz [--old] – dawna przemiana.
extends "res://tests/scenes/phase_hud_probe.gd"


func _ready() -> void:
	_flags.append("--horda")
	super._ready()


func _horda() -> void:
	DB.balance.override("ui.reel_mode_swap", not "--old" in _flags)
	_hud.sign_view.clear()
	while not _hud.visible:
		await get_tree().process_frame
	await _wait(0.5)
	print("PROBE start ", Engine.get_process_frames())
	GameAPI.decide({"id": PhaseSystem.ACTION_START_WAVE})
	await _wait(1.6)
	_lever().pull()
	await _wait(3.0)
	print("PROBE koniec fali ", Engine.get_process_frames(), " ", Run.phase.phase)
	while BattleReelSystem.active():
		GameAPI.decide({"id": PhaseSystem.ACTION_DEBUG_SKIP})
		GameAPI.advance(1)
	await _wait(1.6)
	print("PROBE stop ", Run.phase.phase)
	get_tree().quit()
