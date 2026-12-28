# Sonda paneli automatu bojowego bez części spustu, z jedną i z obiema (28.12.2026) – plansza dla autora, jeden film.
# godot --path . res://tests/scenes/trigger_parts_battle_probe.tscn --write-movie X.png --fixed-fps 10 -- [--lang=pl|en]
# Bez części i z jedną Piorun ma prawie pełną komorę i dopełnia się prawdziwym kręceniem (rzuca się sam);
# z obiema: gotowy Piorun i podwójny Rozruch → kursor na Piorunie → klik. Na stdout `MARK <nazwa> <klatka>`.
extends "res://tests/scenes/battle_skill_slots_probe.gd"


func _states() -> void:
	for n in 2:
		if n > 0:
			_give(n - 1)
		_only("bolt")
		Run.battle.meters["mark"] = 5
		await _wait(1.0)
		_mark("parts%d" % n)
		_target = _lever().get_global_rect().get_center()
		await _wait(0.8)
		_click()
		for i in 50:
			await _wait(0.1)
			if _slots().auto_tag("bolt"):
				break
		_mark("auto%d" % n)
		_target = REST
		await _wait(3.0)
	_give(1)
	Run.battle.meters["mark"] = 5
	_mark("parts2")
	await super._states()


func _give(i: int) -> void:
	var id: String = SLOTS.TRIGGER.parts()[i]
	Run.effects.apply_effect({"type": "battle_manual_part", "part": id}, StringName("counter:" + id))


func _only(id: String) -> void:
	DB.balance.override("battle_reels.symbols", _symbols.map(func(s: Dictionary) -> Dictionary:
		return s.merged({"weight": 12.0 if s["id"] == id else 0.02}, true)))
