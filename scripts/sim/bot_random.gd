# Bot losowy: z prawdopodobienstwem act_chance bierze losowa legalna akcje z available_actions().
class_name BotRandom
extends BotBase

## Szansa dzialania w kroku. ROBOCZE (M0 §5).
var act_chance: float = 0.3  # ROBOCZE


func _init(bot_seed: int = 0) -> void:
	super(bot_seed)
	bot_name = &"random"


func step() -> void:
	if rng.randf() >= act_chance:
		return
	var actions := legal()
	if actions.is_empty():
		return
	decide(actions[rng.randi_range(0, actions.size() - 1)])


## M3: po smierci kupuje losowe dostepne perki (wlasny RNG bota), dopoki jakis jest enabled.
func on_life_settled(_summary: Dictionary) -> Array:
	var bought: Array = []
	while true:
		var buys := legal_of(&"buy_perk")
		if buys.is_empty():
			break
		var a := buys[rng.randi_range(0, buys.size() - 1)]
		if not bool(decide(a).get("ok", false)):
			break
		bought.append(String(a["params"]["perk"]))
	return bought
