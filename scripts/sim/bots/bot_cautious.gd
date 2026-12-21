# Bot strategii "ostrozny" (Analityk, M4 §11 p. 7): kupuje tylko to, co bezpiecznie wydluza zycie –
# w sklepie tylko Upust (bez krysztalow, Zlomowiska i automatu; Okup wypadl ze sklepu 21.12.2026).
# Parametry i polityka `economy`: sim/boty/ostrozny.json.
extends "res://scripts/sim/bots/bot_strategy.gd"


func _init(bot_seed: int = 0) -> void:
	super(bot_seed)
	bot_name = &"cautious"
	load_profile("ostrozny")
