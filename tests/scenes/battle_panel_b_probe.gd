# Sonda panelu bojowego b (scripts/ui/battle_panel_b.gd): przygotowanie → start fali → spoczynek → kręcenie
# → trafienie z zaklęciem → brak Dusz → koniec fali. Na stdout `MARK <nazwa> <klatka>`.
# godot --path . res://tests/scenes/battle_panel_b_probe.tscn --write-movie X.png --fixed-fps 10 -- [--variant=b] [--rm]
#   [--souls=<n>] – Dusze na starcie walki (domyślnie 24); [--stay] – zostaje w walce (gra ręczna)
extends "res://tests/scenes/phase_hud_probe.gd"

var _symbols: Array


func _ready() -> void:
	_symbols = DB.balance.get_value("battle_reels.symbols", []).duplicate(true)
	_arg.merge({"variant": "b", "souls": "24"}, true)
	_flags.append("--horda")
	super._ready()


func _horda() -> void:
	DB.balance.override("phase.boss.mini_hp", 900)
	DB.balance.override("phase.boss.random_hp", 900)
	DB.balance.override("battle_reels.symbols", _symbols)
	_skip_to(PhaseSystem.HORDE_READY, 4, 1)
	_hud.sign_view.clear()
	Run.souls = int(_arg["souls"])
	while not _hud.visible or SceneTransition3D.covering(get_tree()) \
			or Hourglass.is_paused_by(Hourglass.PAUSE_CLOCK_START):
		await get_tree().process_frame
	await _wait(0.8)
	_mark("start")
	GameAPI.decide({"id": PhaseSystem.ACTION_START_HORDE})
	await _wait(2.6)
	_mark("rest")
	await _wait(0.6)
	if "--stay" in _flags:
		return
	await _spin("", "spin")
	await _spin("bolt", "win")
	Run.souls = 0
	await _wait(1.8)
	_mark("empty")
	await _wait(1.0)
	while BattleReelSystem.active():
		GameAPI.decide({"id": PhaseSystem.ACTION_DEBUG_SKIP})
		GameAPI.advance(1)
	_mark("end")
	await _wait(1.0)
	get_tree().quit()


func _spin(sym: String, mark: String) -> void:
	var list: Array = []
	for s: Dictionary in _symbols:
		if float(s["weight"]) > 0.0:  # zablokowane zostają zablokowane
			list.append(s.merged({"weight": 60 if s["id"] == sym else 2}, true))
	DB.balance.override("battle_reels.symbols", list)
	_lever().pull()
	await _wait(0.7)
	_mark(mark)
	await _wait(2.6)


func _mark(n: String) -> void:
	print("MARK %s %d" % [n, Engine.get_frames_drawn()])
