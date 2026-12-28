# Sonda klikalnych umiejętności (scripts/ui/battle_skill_slots.gd): boss na zegarze → części → kręcenia → klik.
# godot --path . res://tests/scenes/battle_skill_slots_probe.tscn --write-movie X.png --fixed-fps 10 -- [opcje]
#   [--parts=0|1|2] ile części ma gracz; [--variant=old|a|b] [--lang=pl|en] [--rm]
#   domyślnie plansza stanów: Piętno w ładowaniu, Piorun i Rozruch gotowe → kursor na Piorunie → klik
#   [--klik] film: trzy kręcenia, gotowe umiejętności odpala mysz
#   [--stay] – gra ręczna
# Na stdout `MARK <nazwa> <klatka>`.
extends "res://tests/scenes/phase_hud_probe.gd"

const SLOTS := preload("res://scripts/ui/battle_skill_slots.gd")
const SPINS: Array[Dictionary] = [{"bolt": 6, "mark": 3}, {"mark": 5, "frenzy": 4}, {"frenzy": 5, "bolt": 4}]
const NEEDS := {"bolt": 6, "mark": 7, "frenzy": 8}

var _symbols: Array


func _ready() -> void:
	_symbols = DB.balance.get_value("battle_reels.symbols", []).duplicate(true)
	_arg.merge({"parts": "2"}, true)
	_flags.append("--horda")
	super._ready()


func _horda() -> void:
	DB.balance.override("phase.boss.mini_hp", 5000)
	DB.balance.override("phase.boss.random_hp", 5000)
	DB.balance.override("battle_reels.symbols", _symbols)
	_skip_to(PhaseSystem.HORDE_READY, 4, 1)
	_hud.sign_view.clear()
	while not _hud.visible or SceneTransition3D.covering(get_tree()) \
			or Hourglass.is_paused_by(Hourglass.PAUSE_CLOCK_START):
		await get_tree().process_frame
	for id: String in SLOTS.TRIGGER.parts().slice(0, int(_arg["parts"])):
		Run.effects.apply_effect({"type": "battle_manual_part", "part": id}, StringName("counter:" + id))
	_mark("start")
	GameAPI.decide({"id": PhaseSystem.ACTION_START_HORDE})
	await _wait(1.8)
	if "--stay" in _flags:
		return
	if "--klik" in _flags:
		await _klik()
	else:
		await _states()
	get_tree().quit()


func _slots() -> SLOTS:
	return get_tree().root.find_child("SkillSlots", true, false) as SLOTS


func _aim(id: String) -> void:
	_target = _slots().slot(id).get_global_rect().get_center()


func _states() -> void:
	Run.battle.meters["mark"] = 5
	if SLOTS.TRIGGER.manual():
		Run.battle.trigger.hold("bolt", 1, false)
		Run.battle.trigger.hold("frenzy", 1, false)
	await _wait(1.6)
	_mark("rest")
	_aim("bolt")
	await _wait(2.6)
	_mark("hover")
	_click()
	_mark("click")
	await _wait(1.6)
	_mark("after")
	_aim("mark")
	await _wait(1.6)
	_mark("charging")
	await _wait(0.4)


## Wagi dobrane, żeby po dwóch–trzech kręceniach coś było gotowe (zero wyłączyłoby komorę).
func _klik() -> void:
	for id: String in NEEDS:
		DB.balance.override("battle_reels.spells.%s.charge_need" % id, NEEDS[id])
	for w in SPINS:
		DB.balance.override("battle_reels.symbols", _symbols.map(func(s: Dictionary) -> Dictionary:
			return s.merged({"weight": w.get(s["id"], 0.02)}, true)))
		_target = _lever().get_global_rect().get_center()
		await _wait(0.6)
		_click()
		_mark("spin")
		await _wait(2.9)
	for id: String in _slots().skin.charged_ids():
		_aim(id)
		await _wait(0.9)
		_click()
		_mark("cast_" + id)
		await _wait(1.3)
	_target = REST
	await _wait(0.8)


func _mark(n: String) -> void:
	print("MARK %s %d" % [n, Engine.get_frames_drawn()])
