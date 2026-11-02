# Bot strategii "krwawy" (Analityk, D50): Wyrok – zabija, buduje Klatki z Piaskiem (Krew i Passa).
# Parametry: sim/boty/krwawy.json; logika wspolna: bot_strategy.gd.
extends "res://scripts/sim/bots/bot_strategy.gd"


func _init(bot_seed: int = 0) -> void:
	super(bot_seed)
	bot_name = &"bloody"
	load_profile("krwawy")
