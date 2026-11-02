# Bot strategii "pol-na-pol" (Analityk, D50): trzyma udzial Krwi w srodku (Wyrok + Pokuta, Proba dla rzadkich).
# Parametry: sim/boty/pol-na-pol.json; logika wspolna: bot_strategy.gd.
extends "res://scripts/sim/bots/bot_strategy.gd"


func _init(bot_seed: int = 0) -> void:
	super(bot_seed)
	bot_name = &"balanced"
	load_profile("pol-na-pol")
