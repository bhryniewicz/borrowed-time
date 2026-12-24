# Bazowy bot headless (runner, testy sim). Widzi gre tylko przez GameAPI.available_actions(), snapshot() i dziennik
# zdarzen; decyduje przez GameAPI.decide(). Wlasny RandomNumberGenerator z seedem z argumentow – NIE rusza strumieni
# Rng gry. Sam BotBase nic nie robi (profil "idle") poza domykaniem ekranow blokujacych (Kajdany, plansze odblokowan).
# 22.12.2026 (decyzja autora): boty strategii i polityki balansu usuniete – zostaje bot losowy (BotRandom).
class_name BotBase
extends RefCounted

## Zapas petli years_step (wiecej wyborow Kajdan na raz nie ma).
const OVERLAY_GUARD := 16

var bot_name: StringName = &"idle"
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
## true = legal() zwraca tez akcje kind "debug" (runner: --allow-debug). Domyslnie bot ich nie widzi (Q-019b),
## wiec zycie konczy piasek, a nie bot.
var allow_debug: bool = false
## true = legal() zwraca tez akcje kind "screen" (open_build / close_screen). Domyslnie bot ich nie widzi
## (M2 §7: w headless build_machine jest dostepne bez ekranu Budowy).
var allow_screens: bool = false
## M12: true = legal() zwraca tez akcje kind "menu" (open_menu, resume, main_menu, quit, continue_run).
var allow_menu: bool = false
## Automat 3×3: true = legal() zwraca tez akcje kind "reels" (pull_lever).
var allow_reels: bool = false
## true = legal() zwraca tez akcje kind "distill" (alembic_distill). Domyslnie bot gotowe naczynie tylko zbiera.
var allow_distill: bool = false
## true = available_actions() i Run.snapshot() liczone raz na stan (klucz: tick, zycie, is_alive, EventBus.emitted)
## – te same wyniki co bez pamieci, ok. 10x szybsze kroki bota. Ustaw false, gdy kod zmienia Run/Meta wprost
## (bez zdarzenia) miedzy krokami bota w tym samym ticku.
var cache_reads: bool = true
## Oferta „postaw premie” na raporcie: false = bot zawsze odmawia, true = zawsze stawia (runner: --gamble).
var gamble: bool = false
var _cache_key: Array = []
var _cache_actions: Array[Dictionary] = []
var _cache_state: Dictionary = {}


func _init(bot_seed: int = 0) -> void:
	rng.seed = bot_seed


## Jeden krok decyzji (runner wola go co sekunde gry). Nadpisz w podklasie.
func step() -> void:
	pass


## Legalne akcje (enabled) z GameAPI; bez kind "debug", "screen", "menu", "reels", "distill" (chyba ze allow_*).
func legal() -> Array[Dictionary]:
	return all_actions().filter(func(a: Dictionary) -> bool:
		return bool(a["enabled"]) and (allow_debug or a["kind"] != GameAPI.KIND_DEBUG) \
			and (allow_screens or a["kind"] != GameAPI.KIND_SCREEN) and (allow_menu or a["kind"] != GameAPI.KIND_MENU) \
			and (allow_reels or a["kind"] != ReelSystem.KIND) \
			and (allow_distill or a["kind"] != AlembicDistill.KIND))


## Legalne akcje o danym id (np. &"place_victim"); kazda ma "preview" z lupem/szansa.
func legal_of(id: StringName) -> Array[Dictionary]:
	return legal().filter(func(a: Dictionary) -> bool: return a["id"] == id)


## Stan zycia w typach JSON (Run.snapshot(): Maszyny, pierscienie, Passa, waluty…) – bez listy akcji.
func state() -> Dictionary:
	if not cache_reads:
		return Run.snapshot()
	_check_cache()
	if _cache_state.is_empty():
		_cache_state = Run.snapshot()
	return _cache_state


## GameAPI.available_actions() (z pamiecia podreczna przy cache_reads). Wynik tylko do odczytu.
func all_actions() -> Array[Dictionary]:
	if not cache_reads:
		return GameAPI.available_actions()
	_check_cache()
	if _cache_actions.is_empty():
		_cache_actions = GameAPI.available_actions()
	return _cache_actions


func _check_cache() -> void:
	var key := [Run.tick_count, Run.life_index, Run.is_alive, EventBus.emitted]
	if key != _cache_key:
		_cache_key = key
		_cache_actions = []
		_cache_state = {}


## Miedzy zyciami (runner: po life_settled i przed begin_life): plansze odblokowania postaci i Kregow,
## potem oferta „postaw premie” (wg `gamble`).
func between_step() -> void:
	var guard := 0
	while not legal_of(&"continue_unlock").is_empty() and guard < DB.all(&"characters").size() + DB.circle_count():
		decide(legal_of(&"continue_unlock")[0])
		guard += 1
	for a in legal_of(ShareGambleSystem.ACTION):
		if bool(a["params"]["accept"]) == gamble:
			decide(a)


## M9: wybor Kajdan – pierwsza karta z oferty (runner wola PIERWSZY po advance: nakladka pauzuje gre i blokuje akcje).
func years_step() -> void:
	for guard in OVERLAY_GUARD:
		var picks := legal_of(&"pick_shackle") if Run.is_alive else ([] as Array[Dictionary])
		if picks.is_empty():
			return
		decide(picks[0])


## Wykonuje akcje przez GameAPI (tylko id + params).
func decide(a: Dictionary) -> Dictionary:
	return GameAPI.decide({"id": a["id"], "params": a.get("params", {})})
