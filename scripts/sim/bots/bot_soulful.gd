# Bot strategii "duszny" (Analityk, D50): Pokuta – ocala, buduje Szklana Sciezke (Dusze).
# Parametry: sim/boty/duszny.json; logika wspolna: bot_strategy.gd.
extends "res://scripts/sim/bots/bot_strategy.gd"


func _init(bot_seed: int = 0) -> void:
	super(bot_seed)
	bot_name = &"soulful"
	load_profile("duszny")
