# Bazowy bot symulacji (D50: runner i bot_base – Mechanik; boty strategii scripts/sim/bots/bot_*.gd – Analityk).
# Bot widzi gre tylko przez GameAPI.available_actions(), snapshot() i dziennik zdarzen; decyduje przez GameAPI.decide().
# Wlasny RandomNumberGenerator z seedem z argumentow – NIE rusza strumieni Rng gry.
# Sam BotBase nic nie robi (profil "idle").
class_name BotBase
extends RefCounted

var bot_name: StringName = &"idle"
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
## true = legal() zwraca tez akcje kind "debug" (runner: --allow-debug). Domyslnie bot ich nie widzi (Q-019b),
## wiec zycie konczy piasek, a nie bot.
var allow_debug: bool = false
## true = legal() zwraca tez akcje kind "screen" (open_build / close_screen – pauza). Domyslnie bot ich nie widzi
## (M2 §7: w headless build_machine jest dostepne bez ekranu Budowy).
var allow_screens: bool = false


func _init(bot_seed: int = 0) -> void:
	rng.seed = bot_seed


## Jeden krok decyzji (runner wola go co sekunde gry). Nadpisz w podklasie.
func step() -> void:
	pass


## Legalne akcje (enabled) z GameAPI; bez kind "debug" (chyba ze allow_debug) i "screen" (chyba ze allow_screens).
func legal() -> Array[Dictionary]:
	return GameAPI.available_actions().filter(func(a: Dictionary) -> bool:
		return bool(a["enabled"]) and (allow_debug or a["kind"] != GameAPI.KIND_DEBUG) \
			and (allow_screens or a["kind"] != GameAPI.KIND_SCREEN))


## Legalne akcje o danym id (np. &"place_victim"); kazda ma "preview" z lupem/szansa (API.md §2).
func legal_of(id: StringName) -> Array[Dictionary]:
	return legal().filter(func(a: Dictionary) -> bool: return a["id"] == id)


## Stan zycia w typach JSON (Run.snapshot(): Maszyny, pierscienie, Passa, waluty…) – bez listy akcji.
func state() -> Dictionary:
	return Run.snapshot()


## Wykonuje akcje przez GameAPI (tylko id + params).
func decide(a: Dictionary) -> Dictionary:
	return GameAPI.decide({"id": a["id"], "params": a.get("params", {})})
