# Sonda skóry bojowej prawego panelu (BattleSkin): zwykły panel → start hordy (przemiana) → kręcenia z zaklęciami →
# koniec hordy (powrót).
# Film: godot --path . res://tests/scenes/battle_skin_probe.tscn --write-movie X.avi --fixed-fps 60
# Opcje jak w phase_hud_probe ([--rm], [--lang=pl|en], [--machines=<n>], [--boss-hp=<n>]) oraz [--stay] – bez powrotu
# (zostaje w walce, gra ręczna).
extends "res://tests/scenes/phase_hud_probe.gd"

## Symbol, który dominuje w kolejnych kręceniach ("" – wszystkie po równo).
const CASTS: Array[String] = ["", "bolt", "blood_rain"]


var _symbols: Array


func _ready() -> void:
	_symbols = DB.balance.get_value("battle_reels.symbols", []).duplicate(true)
	_flags.append("--horda")
	super._ready()


func _horda() -> void:
	DB.balance.override("phase.boss.mini_hp", 14)
	DB.balance.override("phase.boss.random_hp", 14)
	DB.balance.override("phase.descend_offers_max", 0)  # po nagrodzie od razu powrót panelu
	DB.balance.override("battle_reels.symbols", _symbols)
	_skip_to(PhaseSystem.HORDE_READY, 4, 1)
	_hud.sign_view.clear()
	while not _hud.visible:
		await get_tree().process_frame
	await _wait(0.5)
	await _click_start()
	_target = _lever().get_global_rect().get_center()
	await _wait(1.6)
	for id in CASTS:
		var list: Array = []
		for s: Dictionary in _symbols:
			if float(s["weight"]) > 0.0:  # symbole zablokowane zostają zablokowane
				list.append(s.merged({"weight": 16 if s["id"] == id else 1}, true))
		DB.balance.override("battle_reels.symbols", list)
		_click()
		await _wait(2.6)
	_click()  # drugi klik w czasie jazdy: bębny stają od razu
	await _wait(0.75)
	_click()
	await _wait(1.8)
	if "--stay" in _flags:
		return
	while Run.phase.mode() == PhaseSystem.MODE_BATTLE:  # reszta hordy znika
		GameAPI.decide({"id": PhaseSystem.ACTION_DEBUG_SKIP})
		GameAPI.advance(1)
	await _wait(1.6)
	_target = _hud.offer.reward.forms()[1].get_global_rect().get_center() + Vector2(0, 250)
	await _wait(0.8)
	_click()
	while Run.phase.phase == PhaseSystem.REWARD:
		await get_tree().process_frame
	await _wait(1.8)
	get_tree().quit()
