# Sonda całego automatu bojowego (wariant a): film start fali → kręcenia → zaklęcia rzucane same → z częściami
# wyzwalacza zaklęcie czeka na zielono i odpala je klik → koniec fali i zamknięcie automatu.
# godot --path . res://tests/scenes/battle_whole_probe.tscn --write-movie X.avi --fixed-fps 30 -- --variant=a
#   [--still --lever=a|b --out=<plik.png>] – sam zrzut ekranu: trzy stany komór naraz; --hover = kursor na stawkach
# Na stdout `MARK <nazwa> <klatka>`.
extends "res://tests/scenes/phase_hud_probe.gd"

const TRIGGER := preload("res://scripts/systems/battle_trigger.gd")
const TURNS: Array[Dictionary] = [{"bolt": 8, "mark": 5}, {"mark": 8, "cleanup": 6}, {"cleanup": 8, "bolt": 4}]
const MANUAL: Array[Dictionary] = [{"frenzy": 9, "bolt": 5}]
const PULL_S := 3.4

var _symbols: Array


func _ready() -> void:
	_symbols = DB.balance.get_value("battle_reels.symbols", []).duplicate(true)
	_arg.merge({"variant": "a", "lever": "a", "souls": "46", "out": ""}, true)
	_flags.append("--horda")
	super._ready()


func _horda() -> void:
	DB.balance.override("phase.boss.mini_hp", 5000)
	DB.balance.override("phase.boss.random_hp", 5000)
	DB.balance.override("battle_reels.symbols", _symbols)
	DB.balance.override(BattleLever.KEY, str(_arg["lever"]))
	_skip_to(PhaseSystem.HORDE_READY, 4, 1)
	_hud.sign_view.clear()
	while not _hud.visible or SceneTransition3D.covering(get_tree()) \
			or Hourglass.is_paused_by(Hourglass.PAUSE_CLOCK_START):
		await get_tree().process_frame
	Run.souls = int(_arg["souls"])
	Run.sand_ticks = DB.balance.s_to_ticks(525.0)
	if "--still" in _flags:
		await _still()
	else:
		await _movie()
	get_tree().quit()


func _still() -> void:
	_parts()
	GameAPI.decide({"id": PhaseSystem.ACTION_START_HORDE})
	await _wait(2.5)
	Run.battle.meters["mark"] = 4
	Run.battle.meters["cleanup"] = 3
	Run.battle.trigger.hold("bolt", 1, false)
	Run.battle.trigger.hold("frenzy", 1, false)
	if "--hover" in _flags:
		_target = (get_tree().root.find_child("Stakes", true, false) as Control).get_global_rect().get_center()
		get_viewport().warp_mouse(_target)
	await _wait(3.0)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(str(_arg["out"]))


func _movie() -> void:
	_mark("start")
	await _wait(0.8)
	await _click_start()
	await _wait(2.6)
	_mark("automat")
	await _pulls(TURNS)
	_parts()
	_mark("reczny")
	await _pulls(MANUAL)
	_target = REST
	await _wait(1.6)
	_mark("czeka")
	var ids := Run.battle.trigger.ready.keys()
	if not ids.is_empty():
		_target = (get_tree().root.find_child("Skill_" + str(ids[0]), true, false) as Control) \
			.get_global_rect().get_center()
		await _wait(1.0)
		_click()
		_mark("klik")
		await _wait(2.4)
	_target = REST
	_mark("koniec")
	while BattleReelSystem.active():
		GameAPI.decide({"id": PhaseSystem.ACTION_DEBUG_SKIP})
		GameAPI.advance(1)
	await _wait(1.6)
	_mark("nagroda")
	GameAPI.decide({"id": PhaseReward.ACTION_PICK, "params": {"id": String(Run.phase.reward.choices[0])}})
	await _wait(1.2)
	GameAPI.decide({"id": PhaseSystem.ACTION_STAY})
	_mark("zamkniecie")
	await _wait(4.0)
	_mark("stop %s" % Run.phase.phase)


func _pulls(list: Array[Dictionary]) -> void:
	_target = _lever().get_global_rect().get_center() + Vector2(0, 30)
	await _wait(0.8)
	for w in list:
		DB.balance.override("battle_reels.symbols", _symbols.map(func(s: Dictionary) -> Dictionary:
			return s.merged({"weight": 0 if int(s["weight"]) == 0 else int(w.get(s["id"], 1))}, true)))
		_click()
		_mark("pociagniecie")
		await _wait(PULL_S)
		_mark("komory %s" % [Run.battle.meters])


func _parts() -> void:
	for id: String in TRIGGER.parts():
		Run.effects.apply_effect({"type": "battle_manual_part", "part": id}, StringName("counter:" + id))


func _mark(n: String) -> void:
	print("MARK %s %d" % [n, Engine.get_process_frames()])
