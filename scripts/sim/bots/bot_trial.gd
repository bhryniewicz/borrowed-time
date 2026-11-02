# Bot kontrolny "proba" (Analityk, D50): wszystko do Proby (Skrzynie Kluczy).
# Kontrola szansy UI = kod na duzej liczbie rzutow (scenariusz m2/m2_proba_10k).
# Parametry: sim/boty/proba.json; logika wspolna: bot_strategy.gd.
extends "res://scripts/sim/bots/bot_strategy.gd"


func _init(bot_seed: int = 0) -> void:
	super(bot_seed)
	bot_name = &"trial"
	load_profile("proba")
