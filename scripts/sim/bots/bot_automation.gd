# Bot strategii "automation" (Analityk, M6 §11 p. 7): stawia na pomocnikow – rekrutuje Ocalonych na Kata i Spowiednika,
# (najem na Ladzie wypadl 21.12.2026) zostawia pomocnikom ich ofiary (helpers.leave "all"), perki galezi Pomocnicy.
# Parametry: sim/boty/automation.json; logika wspolna: bot_strategy.gd.
extends "res://scripts/sim/bots/bot_strategy.gd"


func _init(bot_seed: int = 0) -> void:
	super(bot_seed)
	bot_name = &"automation"
	load_profile("automation")
