# Bot losowy: z prawdopodobienstwem act_chance bierze losowa legalna akcje z available_actions().
# Krecenie jest stale (BotBase.phase_step): przygotowawczym, gdy ma monety, bojowym, gdy ma Dusze.
class_name BotRandom
extends BotBase

## Szansa dzialania w kroku. ROBOCZE (M0 §5).
var act_chance: float = 0.3  # ROBOCZE


func _init(bot_seed: int = 0) -> void:
	super(bot_seed)
	bot_name = &"random"
	side_deal_chance = 0.5  # ROBOCZE
	allow_reels = true


func step() -> void:
	if rng.randf() >= act_chance:
		return
	var actions := legal()
	if actions.is_empty():
		return
	decide(actions[rng.randi_range(0, actions.size() - 1)])
