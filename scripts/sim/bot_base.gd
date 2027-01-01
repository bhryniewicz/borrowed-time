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
## Automat przygotowawczy przy allow_reels: pociagniecia na krok petli pietra i monety, ktorych bot nie wydaje.
var lever_pulls_per_step: int = 3  # ROBOCZE
var lever_reserve: int = 0  # ROBOCZE
## true = legal() zwraca tez akcje kind "distill" (alembic_distill). Domyslnie bot gotowe naczynie tylko zbiera.
var allow_distill: bool = false
## true = legal() zwraca tez akcje kind "tutorial" (w symulacji samouczek jest wylaczony).
var allow_tutorial: bool = false
## true = available_actions() i Run.snapshot() liczone raz na stan (klucz: tick, zycie, is_alive, EventBus.emitted)
## – te same wyniki co bez pamieci, ok. 10x szybsze kroki bota. Ustaw false, gdy kod zmienia Run/Meta wprost
## (bez zdarzenia) miedzy krokami bota w tym samym ticku.
var cache_reads: bool = true
## Oferta „postaw premie” na raporcie: false = bot zawsze odmawia, true = zawsze stawia (runner: --gamble).
var gamble: bool = false
## Petla pietra: szansa zejscia przy ofercie, ktora pozwala zostac.
var descend_chance: float = 0.5  # ROBOCZE
## Oferta obcej korporacji na trasie: szansa, ze bot podpisze losowy druk, na ktory go stac (inaczej odmawia).
var side_deal_chance: float = 0.0
## Zaklad diabla na trasie: szansa, ze bot go przyjmie (dar i pierwsza wymiane, na ktora go stac, bierze zawsze).
var wager_chance: float = 0.5  # ROBOCZE
## Zly event z wykupem: szansa, ze bot zaplaci, gdy go stac (inaczej przyjmuje kare).
var bad_pay_chance: float = 0.5  # ROBOCZE
## Dzial umow: szansa, ze bot podpisze umowe z losowa kara, na ktora go stac (inaczej odmawia).
var contract_chance: float = 0.5  # ROBOCZE
## Petla pietra: phase_guard = legal() pomija rozbiorke Maszyn i akcje za piasek, po
## ktorych zostaloby mniej niz phase_sand_reserve_s. false = pelna losowosc: bot konczy bieg na 1. pietrze.
var phase_guard: bool = true
var phase_sand_reserve_s: float = 300.0  # ROBOCZE
## Automat bitewny: bot kreci, gdy po zaplacie zostanie mu tyle kazdej waluty z kosztu; krecenia na krok (1 s gry).
var battle_reserve: int = 40  # ROBOCZE
## To samo dla Dusz: sa paliwem automatu, wiec bot niczego nie odklada.
var battle_reserve_souls: int = 0  # ROBOCZE
var battle_pulls_per_step: int = 1  # ROBOCZE
## Stawka automatu bitewnego: 0 = najwyzsza, po ktorej zaplaceniu zostaje battle_stake_spins takich kreceni;
## 1–3 = zawsze ta.
var battle_stake: int = 0
var battle_stake_spins: int = 2  # ROBOCZE
## Naprawia Maszyne (od najbardziej uszkodzonej), gdy jej zycie spadnie do tej czesci pelnego.
var repair_below: float = 0.7  # ROBOCZE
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
			and (allow_tutorial or a["kind"] != Run.TutorialSystem.KIND) \
			and (allow_distill or a["kind"] != AlembicDistill.KIND) and _phase_allows(a))


func _phase_allows(a: Dictionary) -> bool:
	if not phase_guard:
		return true
	if a["id"] == &"dismantle":
		return false
	if a["id"] == BattleReelSystem.ACTION_PULL:
		for k: String in a["cost"]:
			var keep := battle_reserve_souls if k == "souls" else battle_reserve
			if Run.currency_value(StringName(k)) - int(a["cost"][k]) < keep:
				return false
		return true
	var cost := float((a["cost"] as Dictionary).get("sand_s", 0.0))
	return cost <= 0.0 or Hourglass.sand_s() - cost >= phase_sand_reserve_s


## Legalne akcje o danym id (np. &"build_machine"); czesc ma "preview".
func legal_of(id: StringName) -> Array[Dictionary]:
	return legal().filter(func(a: Dictionary) -> bool: return a["id"] == id)


## Stan zycia w typach JSON (Run.snapshot(): Maszyny, pierscienie, waluty…) – bez listy akcji.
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
	jackpot_step()
	for guard in OVERLAY_GUARD:
		var picks := legal_of(&"pick_shackle") if Run.is_alive else ([] as Array[Dictionary])
		if picks.is_empty():
			return
		decide(picks[0])


## Jackpot bebna bonusowego: losowa karta (kazdy zalegly wybor otwiera sie osobno).
func jackpot_step() -> void:
	if not Run.is_alive or not Run.jackpot.is_open():
		return
	var cards := legal_of(Run.JackpotPick.ACTION)
	if not cards.is_empty():
		decide(cards[rng.randi_range(0, cards.size() - 1)])


## Petla pietra: naprawia Maszyny, ustawia stawke i kreci automatem bitewnym (battle_reserve), bierze
## losowy perk po hordzie, domyka oferte zejscia (schodzi z szansa descend_chance; gdy nie da sie zostac – zawsze),
## od razu wlacza horde i fale.
func phase_step() -> void:
	if not Run.is_alive:
		return
	jackpot_step()
	_repair_step()
	lever_step()
	_stake_step()
	cast_step()  # gotowe z poprzedniej fali – przed kreceniem, inaczej symbole przepadaja
	for i in battle_pulls_per_step:
		for a in legal_of(BattleReelSystem.ACTION_PULL):
			decide(a)
		cast_step()
	var perks := legal_of(PhaseReward.ACTION_PICK)
	if not perks.is_empty():
		decide(perks[rng.randi_range(0, perks.size() - 1)])
	if not legal_of(PhaseSystem.ACTION_DESCEND).is_empty():
		var stay := legal_of(PhaseSystem.ACTION_STAY)
		decide(legal_of(PhaseSystem.ACTION_DESCEND)[0] if stay.is_empty() or rng.randf() < descend_chance else stay[0])
	advance_step()
	choice_step()
	side_deal_step()
	encounter_step()
	for a in legal_of(PhaseSystem.ACTION_LEAVE_SHOP):
		decide(a)
	var start := legal_of(PhaseSystem.ACTION_START_HORDE)
	if start.is_empty():
		start = legal_of(PhaseSystem.ACTION_START_WAVE)
	if not start.is_empty():
		decide(start[0])


## Oprozniona sala: bot od razu idzie dalej.
func advance_step() -> void:
	for a in legal_of(PhaseSystem.ACTION_ADVANCE):
		decide(a)


## „Co dalej?”: losowe drzwi.
func choice_step() -> void:
	var doors := legal_of(PhaseSystem.RoomChoice.ACTION_PICK)
	if not doors.is_empty():
		decide(doors[rng.randi_range(0, doors.size() - 1)])


## Oferta obcej korporacji: przy side_deal_chance > 0 losowe otwarte drzwi i podpis z ta szansa, inaczej odmowa.
func side_deal_step() -> void:
	var doors := legal_of(PhaseSystem.SideDeals.ACTION_DOOR) if side_deal_chance > 0.0 else ([] as Array[Dictionary])
	if not doors.is_empty():
		decide(doors[rng.randi_range(0, doors.size() - 1)])
	var no := legal_of(PhaseSystem.SideDeals.ACTION_DECLINE)
	if no.is_empty():
		return
	var deals := legal_of(PhaseSystem.SideDeals.ACTION_ACCEPT)
	if side_deal_chance > 0.0 and not deals.is_empty() and rng.randf() < side_deal_chance:
		decide(deals[rng.randi_range(0, deals.size() - 1)])
	else:
		decide(no[0])


## Spotkanie: dar, pierwsza dostepna wymiana albo zaklad (wager_chance), losowa opcja Przegrupowania, umowa
## (contract_chance), zly event: wykup (bad_pay_chance) albo kara; potem dalej.
func encounter_step() -> void:
	if legal_of(PhaseSystem.Encounter.ACTION_LEAVE).is_empty():
		return
	var take := legal_of(PhaseSystem.Encounter.Gift.ACTION) + legal_of(PhaseSystem.Encounter.CrystalTrade.ACTION)
	var bet := legal_of(PhaseSystem.Encounter.Wager.ACTION)
	if not bet.is_empty() and rng.randf() < wager_chance:
		take.append(bet[0])
	var breaks := legal_of(PhaseSystem.Encounter.Regroup.ACTION)
	if not breaks.is_empty():
		take.append(breaks[rng.randi_range(0, breaks.size() - 1)])
	var deals := legal_of(PhaseSystem.Encounter.Contracts.ACTION)
	if not deals.is_empty() and rng.randf() < contract_chance:
		take.append(deals[rng.randi_range(0, deals.size() - 1)])
	var buy_out := legal_of(PhaseSystem.Encounter.Bad.ACTION_PAY)
	if not buy_out.is_empty() and rng.randf() < bad_pay_chance:
		take.append(buy_out[0])
	take.append_array(legal_of(PhaseSystem.Encounter.Bad.ACTION))
	if not take.is_empty():
		decide(take[0])
	years_step()  # umowa z kara decree: wybor Rozporzadzenia
	for a in legal_of(PhaseSystem.Encounter.ACTION_LEAVE):
		decide(a)


## Automat przygotowawczy: Ocalony z poprzedniego krecenia dostaje losowa role, potem krecenia, na ktore stac.
func lever_step() -> void:
	if not allow_reels:
		return
	for i in lever_pulls_per_step:
		var picks := legal_of(ReelSystem.ACTION_SURVIVOR_PICK)
		if not picks.is_empty():
			decide(picks[rng.randi_range(0, picks.size() - 1)])
		for a in legal_of(ReelSystem.ACTION_PULL):
			if Run.blood - int((a["cost"] as Dictionary).get("blood", 0)) >= lever_reserve:
				decide(a)


## Reczne rzucanie zaklec: bot odpala kazda gotowa komore od razu.
func cast_step() -> void:
	for a in legal_of(BattleReelSystem.BattleTrigger.ACTION):
		decide(a)


func _repair_step() -> void:
	var list := legal_of(MachineHealth.ACTION_REPAIR).filter(func(a: Dictionary) -> bool:
		return float(a["preview"]["hp"]) <= repair_below * float(a["preview"]["hp_max"]))
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a["preview"]["hp"]) < int(b["preview"]["hp"]))
	for a: Dictionary in list:
		decide(a)  # na dalsze moze juz nie starczyc Zlomu – GameAPI odrzuci


func _stake_step() -> void:
	var list: Array = state()["battle_reels"].get("stakes", [])
	var want := battle_stake
	for s: Dictionary in list:
		var fits := true
		for k: String in s["cost"]:
			fits = fits and Run.currency_value(StringName(k)) >= int(s["cost"][k]) * (battle_stake_spins + 1)
		if battle_stake == 0 and (want == 0 or fits):
			want = int(s["level"])
	for a in legal_of(BattleReelSystem.ACTION_STAKE):
		if int(a["params"]["level"]) == want:
			decide(a)


## Wykonuje akcje przez GameAPI (tylko id + params).
func decide(a: Dictionary) -> Dictionary:
	return GameAPI.decide({"id": a["id"], "params": a.get("params", {})})
