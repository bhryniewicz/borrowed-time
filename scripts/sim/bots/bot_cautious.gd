# Bot strategii "ostrozny" (Analityk, M4 §11 p. 7): kupuje tylko to, co bezpiecznie wydluza zycie –
# Upust i Okup, bez krysztalow, Zlomowiska i Szalu. Parametry i polityka `economy`: sim/boty/ostrozny.json.
extends "res://scripts/sim/bots/bot_strategy.gd"


func _init(bot_seed: int = 0) -> void:
	super(bot_seed)
	bot_name = &"cautious"
	load_profile("ostrozny")
