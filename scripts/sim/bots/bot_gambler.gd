# Bot strategii "hazardzista" (Analityk, D50, M8): Próby (Skrzynia Kluczy → Słój Krwi, Cewka Losu), Czarna Koperta
# w kółko (piasek ≥ cena + black_reserve_s), Czerwona/Szara za Krew, podpisuje każdy Drobny Druk, REROLL po złej karcie.
# Parametry: sim/boty/hazardzista.json; logika wspólna: bot_strategy.gd (+ BotBase.envelope_step).
extends "res://scripts/sim/bots/bot_strategy.gd"


func _init(bot_seed: int = 0) -> void:
	super(bot_seed)
	bot_name = &"gambler"
	load_profile("hazardzista")
