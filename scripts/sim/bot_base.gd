# Bazowy bot symulacji (D50: runner i bot_base – Mechanik; boty strategii scripts/sim/bots/bot_*.gd – Analityk).
# Bot widzi gre tylko przez GameAPI.available_actions(), snapshot() i dziennik zdarzen; decyduje przez GameAPI.decide().
# Wlasny RandomNumberGenerator z seedem z argumentow – NIE rusza strumieni Rng gry.
# Sam BotBase nic nie robi (profil "idle").
class_name BotBase
extends RefCounted

var bot_name: StringName = &"idle"
var rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _init(bot_seed: int = 0) -> void:
	rng.seed = bot_seed


## Jeden krok decyzji (runner wola go co sekunde gry). Nadpisz w podklasie.
func step() -> void:
	pass


## Legalne akcje (enabled) z GameAPI.
func legal() -> Array[Dictionary]:
	return GameAPI.available_actions().filter(func(a: Dictionary) -> bool: return bool(a["enabled"]))


## Wykonuje akcje przez GameAPI (tylko id + params).
func decide(a: Dictionary) -> Dictionary:
	return GameAPI.decide({"id": a["id"], "params": a.get("params", {})})
