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
## M3: kolejnosc zakupu perkow w on_life_settled (id perkow). Pusta = pole `perk_priority` z `params` profilu
## (boty strategii: sim/boty/<profil>.json), a gdy i tego brak – bot nic nie kupuje.
var perk_priority: Array = []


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


## M3: runner wola po life_settled, przed begin_life. Domyslnie: kupuje perki wg perk_priority_list().
## Zwraca id kupionych perkow (runner dopisuje je do summary zycia jako perks_bought).
func on_life_settled(_summary: Dictionary) -> Array:
	return buy_perks(perk_priority_list())


## Lista priorytetow: perk_priority albo `params.perk_priority` profilu bota strategii (Analityk).
func perk_priority_list() -> Array:
	if not perk_priority.is_empty():
		return perk_priority
	var p: Variant = get(&"params")
	if p is Dictionary:
		var lst: Variant = (p as Dictionary).get("perk_priority", [])
		if lst is Array:
			return lst
	return []


## Kupuje perki po kolei z listy: wyryty / zablokowany / NOT YET – pomija; za malo Blizn – przerywa (oszczedza na
## nastepny z listy). Tylko przez available_actions() + decide (wym. 4). Zwraca id kupionych.
func buy_perks(priority: Array) -> Array:
	var bought: Array = []
	for id: Variant in priority:
		var a := _buy_action(String(id))
		if a.is_empty():
			continue
		if not bool(a["enabled"]):
			if a["why_disabled"] == ScarTreeSystem.WHY_NO_SCARS:
				break
			continue
		if bool(decide(a).get("ok", false)):
			bought.append(String(id))
	return bought


func _buy_action(perk: String) -> Dictionary:
	for a in GameAPI.available_actions():
		if a["id"] == &"buy_perk" and String(a["params"].get("perk", "")) == perk:
			return a
	return {}


## Wykonuje akcje przez GameAPI (tylko id + params).
func decide(a: Dictionary) -> Dictionary:
	return GameAPI.decide({"id": a["id"], "params": a.get("params", {})})
