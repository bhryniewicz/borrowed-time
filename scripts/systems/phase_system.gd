# Petla pietra (24.12.2026; od 26.12.2026 jedyny przebieg gry). Pietro = depth
# (nazwa „floor” to siatka Maszyn). Plany fal: data/floors.json (DB.floors.plans), liczby: balance.json → phase.
# Fazy: PREP_START -(start_wave, bez limitu)-> WAVE -(sala pusta)-> BREAK | HORDE_READY; BREAK -(start_wave)-> WAVE;
#   HORDE_READY -(start_horde, bez limitu)-> HORDE -(boss padl i sala pusta)-> OFFER
#   -(stay_floor)-> BREAK (przed horda HORDE_READY) | -(descend_floor)-> pietro nizej (PREP_START).
#   Bez oferty (limit descend_offers_max, ostatnie pietro) horda przechodzi od razu do
#   nastepnego wpisu. Koniec planu: tylko zejscie; na ostatnim pietrze won = true
#   -> LifeSystem konczy bieg wygrana.
# Dlugosc przebiegu: Depth (run_depth.gd) – boss glowny na pietrze base; z odblokowana glebia po nim OFFER z wyborem
#   close_order (wygrana) | descend_floor (depths_total = dno).
# FALA 2: po wygranej hordzie (przed OFFER) REWARD – wybor perka (PhaseReward, akcja pick_reward), potem dalej;
#   mini-boss walczy na zegarze pietra, a zabity dolewa phase.boss.mini_kill_time_s. Boss glowny ma wlasny czas:
#   min(limit_max_s, limit_s.main + floor(reszta zegara pietra / surplus_s_per_time_s)); limit_s.main 0 = zegar pietra.
#   Pole time_drain_s hordy (data/floors.json): boss zabiera tyle s przy pojawieniu sie.
# Czas: dolewaja go tylko zrodla z phase.time_sources (time_allowed, sprawdza Hourglass.add_sand).
# Blokady (lock_actions): tryb battle – phase.battle_locks; male fale i przerwy (break_lock_phases) – phase.break_locks.
# Czas pietra losuje strumien Rng phase i wpisuje do Run.sand_ticks (reszta z poprzedniego pietra przepada);
#   leci w walce; przed kazda fala stoi i czeka na PLAY (PlayWait, pole play; phase.wait_for_play = false: leci,
#   a przerwa BREAK sama konczy sie po wylosowanym czasie); stoi tez na REWARD i OFFER (phase.decision_pauses).
#   Przegrana = zwykle sand_out.
# Naplyw: co spawn_every_s wychodzi spawn_batch ofiar; bez wolnego pierscienia CZEKAJA w queue (nic nie przepada).
# Walka: stwory maja zycie i stoja na pierscieniach, pulapki bija je same (TrapSystem); wpis konczy pusta sala.
# Boss: stwor z polem boss i zyciem phase.boss.<rodzaj>_hp (boss_out czeka na wolny pierscien; boss_hp to kopia
#   VictimInst.hp do odczytu).
# Zaplata (25.12.2026): nic przy starcie fali; placi dopiero oczyszczony wpis planu (_entry_done) –
#   phase.wave_pay (wave albo horde + rodzaj bossa) -> wave_cleared,
#   wave_paid. Zycie i naprawa Maszyn: MachineHealth (pole health).
# Losowy uklad pieter: FloorGen (pole floor_plans, losowane na starcie zycia; puste = staly plan z data/floors.json).
# Obca firma pietra: FloorFirm (floor_firm, losowana przy wejsciu; ahead.firms = szanse na nastepnym; offer.firm =
#   z ktora gracz trzyma).
# Trasa i Sklep jako przystanek: FloorRoute (pole route). Faza SHOP stoi przed wpisem planu (wave_idx = ten wpis),
#   bez limitu; leave_shop -> room_transition i zwykly dalszy ciag (BREAK albo HORDE_READY).
# Oferta obcej korporacji (SideDealSystem, phase.route.event): faza EVENT tak samo przed wpisem, ale to decyzja –
#   nakladka i pauza side_deal; najpierw drzwi (choose_event_door), potem side_deal_accept
#   albo side_deal_decline -> Sklep, jesli stoi tu tez, albo sala.
# Przejscia sal i pieter: FloorMoves (pole moves) – room_transition w _next_entry, floor_transition przy zejsciu.
# Kto jest bossem pietra: BossPool (pole bosses, data/bosses.json) – losowy z puli, na pietrze base zawsze fabularny.
# Karta bossa pietra: BossCard (pole card, faza BOSS_CARD) – przed wejsciem do ostatniej sali pietra.
# Uklad gniazd i drog pietra: pole layout, losowany przy wejsciu (RoomLayout.draw).
# Sklad fali i wejscia: WavePaths, losowane na wejsciu do fazy z PLANNED (przed fala), pole incoming = zapowiedz.
# Start zegara pietra: FloorClock (pole clock) – piasek stoi, az UI pokaze czas pietra (tylko z ekranem).
# Instancja: Run.phase.
class_name PhaseSystem
extends RefCounted

const Moves := preload("res://scripts/systems/floor_moves.gd")
const Depth := preload("res://scripts/systems/run_depth.gd")
const Route := preload("res://scripts/systems/floor_route.gd")
const FloorGen := preload("res://scripts/systems/floor_gen.gd")
const FloorFirm := preload("res://scripts/systems/floor_firm.gd")
const SideDeals := preload("res://scripts/systems/side_deal_system.gd")
const BossCard := preload("res://scripts/systems/boss_card.gd")
const BossPool := preload("res://scripts/systems/boss_pool.gd")
const BossAbility := preload("res://scripts/systems/boss_abilities/_hub.gd")
const FloorClock := preload("res://scripts/systems/floor_clock.gd")
const PlayWait := preload("res://scripts/systems/play_wait.gd")
const Pool := preload("res://scripts/systems/creature_pool.gd")
const RoomLayout := preload("res://scripts/systems/room_layout.gd")
const WavePaths := preload("res://scripts/systems/wave_paths.gd")
const STREAM: StringName = &"phase"
const PREP_START: StringName = &"prep_start"
const WAVE: StringName = &"wave"
const BREAK: StringName = &"break"
const HORDE_READY: StringName = &"horde_ready"
const HORDE: StringName = &"horde"
const OFFER: StringName = &"offer"
const REWARD: StringName = &"reward"
const SHOP: StringName = &"shop"
const EVENT: StringName = &"event"
const BOSS_CARD: StringName = &"boss_card"
const MODE_BATTLE: StringName = &"battle"
const MODE_PREP: StringName = &"prep"
const KIND_WAVE := "wave"
const KIND_HORDE := "horde"
## Fazy bez odliczania takze przy wylaczonym phase.wait_for_play.
const UNTIMED: Array[StringName] = [PREP_START, HORDE_READY, SHOP, EVENT]
## Fazy, w ktorych czeka juz konkretna fala: jej sklad i wejscia sa wylosowane i zapowiedziane.
const PLANNED: Array[StringName] = [PREP_START, BREAK, HORDE_READY, SHOP]
## Stan wpisu planu dla UI (floor_entries).
const ENTRY_DONE := "done"
const ENTRY_CURRENT := "current"
const ENTRY_NEXT := "next"
const BOSS_MINI: StringName = &"mini"
const BOSS_MAIN: StringName = &"main"
## Podzialka paska bossa: drobna i gruba.
const BAR_TICKS := 2
## Akcje GameAPI (kind phase).
const KIND: StringName = &"phase"
const ACTION_START_WAVE: StringName = &"start_wave"
const ACTION_START_HORDE: StringName = &"start_horde"
const ACTION_STAY: StringName = &"stay_floor"
const ACTION_DESCEND: StringName = &"descend_floor"
const ACTION_CLOSE: StringName = &"close_order"
const ACTION_LEAVE_SHOP: StringName = &"leave_shop"
const ACTION_DEBUG_SKIP: StringName = &"debug_skip_phase"
const WHY_WRONG_PHASE: StringName = &"wrong_phase"
const WHY_FLOOR_DONE: StringName = &"floor_done"
const WHY_BETWEEN_WAVES: StringName = &"between_waves"
## Powod zmiany piasku (sand_changed.reason).
const SOURCE_FLOOR: StringName = &"floor_entered"
const SOURCE_BOSS_KILL: StringName = &"boss_kill"
const SOURCE_BOSS_CLOCK: StringName = &"boss_clock"
const SOURCE_BOSS_SURPLUS: StringName = &"boss_surplus"
const SOURCE_BOSS_DRAIN: StringName = &"boss_drain"
const SOURCE_WAVE_PAY: StringName = &"wave_pay"

var depth: int = 0
## Uklad gniazd i drog tego pietra (id z data/rooms.json layouts; "" = pierwszy z puli albo bez drog).
var layout: String = ""
var depths_total: int = 0
var phase: StringName = &""
## Reszta przerwy (tylko BREAK odlicza; 0, gdy przerwa czeka na PLAY).
var phase_left_ticks: int = 0
## Wylosowana dlugosc ostatniej przerwy (phase.break_seconds_min–max, strumien Rng phase).
var break_total_ticks: int = 0
## Indeks biezacego (albo nastepnego) wpisu planu.
var wave_idx: int = 0
## Wpisy pietra: {kind: wave|horde, count, boss? (mini|main), attack?, boss_attack?} + pola FloorGen
## (template, stops, spawn_batch?, spawn_every_s?, elite?) i door (firma wybrana na przystanku event).
var plan: Array = []
## Wylosowane plany wszystkich pieter tego zycia ([] = staly uklad).
var floor_plans: Array = []
## Jedyna obca firma tego pietra: {firm, chance} ({} = na tym pietrze nie ma firmy; FloorFirm.roll).
var floor_firm: Dictionary = {}
## Ofiary biezacej fali, ktore jeszcze nie wyszly.
var to_spawn: int = 0
var spawn_left_ticks: int = 0
## Ofiary, ktore wyszly i czekaja na wolny pierscien.
var queue: int = 0
## Id ofiary-bossa (-1 = nie ma) i jej rodzaj.
var boss_id: int = -1
var boss_kind: StringName = &""
var boss_hp: int = 0
var boss_hp_max: int = 0
## Wejscie bossa biezacej hordy (&"" = nie ma albo bez drog).
var boss_path: StringName = &""
## Boss poza sala – staje na pierwszym wolnym pierscieniu.
var boss_out: VictimSystem.VictimInst = null
var bosses_killed: int = 0
## Ostatnia wyplata za fale: {kind, boss, pay {waluta: ile}} ({} = jeszcze nie bylo).
var last_pay: Dictionary = {}
## Czas dany na biezacego bossa (0 = walka na zegarze pietra).
var boss_limit_s: float = 0.0
var descend_offers_used: int = 0
## Wylosowany czas pietra i chwila wejscia (Run.life_time_ticks).
var floor_time_ticks: int = 0
var floor_started_tick: int = 0
var wave_started_tick: int = 0
## Pierwsza grupa fali jeszcze nie wyszla (perki wave_lead_* dzialaja raz na fale).
var lead_pending: bool = false
## Ostatnie pietro wyczyszczone – LifeSystem konczy bieg wygrana.
var won: bool = false
## Glebia otwarta dla tej postaci na starcie zycia (Depth.is_open): po bossie pietra base wybor zamiast konca.
var deep_open: bool = false
## Pietra, na ktorych w tym zyciu padl boss glowny (LevelSystem: wygrana, pieczatki, odblokowanie glebi).
var main_bosses: Array[int] = []
var reward: PhaseReward = PhaseReward.new()
var health: MachineHealth = MachineHealth.new()
var moves: Moves = Moves.new()
var route: Route = Route.new()
var card: BossCard = BossCard.new()
var bosses: BossPool = BossPool.new()
## Umiejetnosc bossa biezacego wpisu (snapshot boss.ability).
var ability: BossAbility = BossAbility.new()
var clock: FloorClock = FloorClock.new()
var play: PlayWait = PlayWait.new()


## Namiastka dla scripts/ui (flagi phase.enabled nie ma od 26.12.2026): petla pietra jest zawsze.
static func enabled() -> bool:
	return true


## Trwa (albo wlasnie sie skonczylo) zycie z ukladem pietra.
static func on() -> bool:
	return Run.phase != null


## Czy zrodlo moze dolac czas: tylko phase.time_sources. Nazwa na liscie: automat
## (z moca klasy) = reels, zaklecia = battle_reels, inne = zrodlo bez id (kill, credit, counter, perk, crystal…).
static func time_allowed(source: StringName) -> bool:
	if not on() or source == GameAPI.KIND_DEBUG:
		return true
	var name := String(source).get_slice(":", 0)
	if source == ReelClassPower.SOURCE:
		name = String(ReelSystem.SOURCE_WIN)
	elif String(source).begins_with(BattleReelSystem.SOURCE_PREFIX):
		name = String(BattleReelSystem.STREAM)
	return (DB.balance.get_value("phase.time_sources", []) as Array).has(name)


## Tylko na odliczenie przejscia, karty albo startu zegara (tick nic wiecej wtedy nie robi).
func runs_in_pause() -> bool:
	return moves.holds() or card.active() or clock.holds()


func dispose() -> void:
	pass


## Run.start_floor (po Zsypie): pierwsze pietro.
func start_life() -> void:
	depths_total = Depth.base()
	deep_open = Depth.is_open(Run.character)
	floor_plans = FloorGen.make_run(Depth.deep() if deep_open else depths_total)
	_enter_floor(1)


func tick(_ticks: int = 1) -> void:
	if won:
		return
	if moves.holds():
		moves.tick()
		return
	if card.active():
		if card.tick():
			_leave_card(false)
		return
	if clock.holds():
		clock.tick()
		return
	match phase:
		BREAK when not play.held:
			phase_left_ticks -= 1
			if phase_left_ticks <= 0:
				_start_entry()
		WAVE, HORDE:
			_release()
			_land()
			health.tick()
			ability.tick()
	if is_fighting() and _is_clear():
		_entry_done()


# --- odczyt ----------------------------------------------------------------------------------------------------

func mode() -> StringName:
	var battle: Array = DB.balance.get_value("phase.battle_phases", [])
	return MODE_BATTLE if battle.has(String(phase)) else MODE_PREP


## Trwa fala albo horda (stwory moga bic Maszyny).
func is_fighting() -> bool:
	return phase == WAVE or phase == HORDE


## Automat jest teraz bitewny: kazda fala i horda (phase.battle_reel_every_wave) albo tylko tryb battle (false).
## Blokady zakupow (lock_actions) ida osobno – za mode().
func reel_battle() -> bool:
	return mode() == MODE_BATTLE or (is_fighting() and bool(DB.balance.get_value("phase.battle_reel_every_wave", false)))


## Przygotowania bez limitu: faza trwa, az gracz ja zakonczy.
func is_untimed() -> bool:
	return UNTIMED.has(phase) or play.held


## Reszta przerwy w sekundach (0 poza BREAK).
func break_left_s() -> float:
	return DB.balance.ticks_to_s(phase_left_ticks) if phase == BREAK else 0.0


## Cala dlugosc trwajacej przerwy (0 poza BREAK); zapis sprzed losowania nie ma dlugosci – wtedy reszta.
func break_total_s() -> float:
	return DB.balance.ticks_to_s(maxi(break_total_ticks, phase_left_ticks)) if phase == BREAK else 0.0


## Caly uklad pietra dla UI: [{wave (od 1), kind: wave|mini|main, state: done|current|next, count}]. current = wpis,
## ktory trwa albo na ktory czekamy (przygotowania, przerwa); na REWARD i OFFER wygrana horda jest juz done.
func floor_entries() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var cleared := phase == REWARD or phase == OFFER or won
	for i in plan.size():
		var state := ENTRY_NEXT
		if i < wave_idx or (i == wave_idx and cleared):
			state = ENTRY_DONE
		elif i == wave_idx:
			state = ENTRY_CURRENT
		out.append({"wave": i + 1, "kind": _entry_kind(i), "state": state, "count": int(plan[i].get("count", 0))})
	return out


## Tozsamosc bossa (BossPool.info): walczacego teraz, a poza walka tego z konca pietra.
func boss_info() -> Dictionary:
	return bosses.floor_info() if boss_kind == &"" else _info_of(boss_kind)


## Boss z ostatniego wpisu pietra jest z puli; horda w srodku pietra ma zawsze zwyklego mini-bossa.
func _info_of(kind: StringName) -> Dictionary:
	return bosses.floor_info() if is_last_entry() else BossPool.info(String(kind))


## Trasa pietra dla UI i botow (opis wezla: floor_route.gd).
func route_nodes() -> Array[Dictionary]:
	return Route.nodes(plan, floor_entries(), depth, String(phase) if phase == SHOP or phase == EVENT else "",
		str(floor_firm.get("firm", "")))


## Nakladka GameAPI (blokuje reszte akcji) = powod pauzy.
func overlay() -> StringName:
	if phase == REWARD:
		return Hourglass.PAUSE_PHASE_REWARD
	if phase == EVENT:
		return Hourglass.PAUSE_SIDE_DEAL
	if phase == BOSS_CARD:
		return Hourglass.PAUSE_BOSS_CARD
	return Hourglass.PAUSE_PHASE_OFFER if phase == OFFER and not won else &""


## Decyzja (perk, zejscie) trzyma zegar: zero piasku czeka na jej koniec (LifeSystem). Karta bossa nie ratuje.
func holds_clock() -> bool:
	return phase != BOSS_CARD and overlay() != &"" and Hourglass.is_paused_by(overlay())


static func plan_of(floor_depth: int) -> Array:
	var plans: Array = DB.floors.get("plans", [])
	return plans[clampi(floor_depth, 1, plans.size()) - 1] if not plans.is_empty() else []


## Plan pietra w tym zyciu: wylosowany albo staly.
func _floor_plan(floor_depth: int) -> Array:
	return floor_plans[floor_depth - 1] if floor_depth <= floor_plans.size() else plan_of(floor_depth)


## Wszystkie fale biegu (gdy gracz wyczysci kazde pietro do konca).
func waves_in_run() -> int:
	var n := 0
	for d in range(1, depths_total + 1):
		n += _floor_plan(d).size()
	return n


## Stwory do konca fali: na sali, w kolejce i jeszcze nie wypuszczone (z bossem).
func enemies_left() -> int:
	return to_spawn + queue + Run.chute.waiting().size() + int(boss_out != null) + Run.traps.field.jailed.size()


## Zostaly juz tylko stwory w areszcie umiejetnosci – wracaja od razu.
func is_only_jailed_left() -> bool:
	return to_spawn <= 0 and queue <= 0 and boss_out == null and Run.chute.waiting().is_empty()


## Biezacy (albo nastepny) wpis planu.
func entry() -> Dictionary:
	return plan[wave_idx] if wave_idx < plan.size() else {}


## Jego rodzaj: wave | mini | main.
func entry_kind() -> String:
	return _entry_kind(wave_idx)


func is_last_entry() -> bool:
	return wave_idx >= plan.size() - 1


## Co czeka pietro nizej (Depth.ahead) + firms {firma: szansa 0–1} ({} = tam nie ma firmy); {} = to juz dno.
func _ahead_json() -> Dictionary:
	var out := Depth.ahead(depth, deep_open)
	return out if out.is_empty() else out.merged({"firms": FloorFirm.chances_on(depth + 1)})


## Oferta teraz: {} poza OFFER.
func offer_json() -> Dictionary:
	if phase != OFFER or won:
		return {}
	var next: Dictionary = {} if is_last_entry() else plan[wave_idx + 1]
	var ahead := Depth.ahead(depth, deep_open)
	return {
		"can_close": depth >= depths_total, "next_name": str(ahead.get("name", "")), "next_boss": str(ahead.get("boss", "")),
		"goal": ahead.get("goal", {}),
		"chance": descend_offers_used, "chances": _offers_max(), "final": is_last_entry(), "can_stay": not is_last_entry(),
		"next_depth": depth + 1, "next_time_min_s": _time_s("min"), "next_time_max_s": _time_s("max"),
		"next_wave": {"kind": str(next.get("kind", "")), "count": int(next.get("count", 0))},
		"firm": str(FloorFirm.ally().get("firm", "")),
	}


func to_json() -> Dictionary:
	return {
		"enabled": true, "phase": String(phase), "mode": String(mode()), "depth": depth, "depths": depths_total,
		"floors": Depth.to_json(deep_open), "ahead": _ahead_json(),
		"wave": wave_idx + 1, "waves": plan.size(), "left_s": break_left_s(), "untimed": is_untimed(),
		"break_total_s": break_total_s(),
		"room": wave_idx + 1, "rooms_on_floor": plan.size(), "transition": moves.to_json(),
		"boss_card": card.to_json(), "clock_start": clock.to_json(), "play": play.to_json(),
		"reel_mode": String(BattleReelSystem.reel_mode()),
		"plan": plan.map(func(e: Dictionary) -> String: return str(e.get("kind", ""))), "entries": floor_entries(),
		"route": route_nodes(), "floor_firm": floor_firm.duplicate(),
		"to_spawn": to_spawn, "queue": queue,
		"floor_boss": bosses.floor_info(),
		"boss": boss_info().merged({"victim": boss_id, "kind": String(boss_kind), "hp": boss_hp, "hp_max": boss_hp_max,
			"limit_s": boss_limit_s, "bar_ticks_hp": _bar_ticks(), "path_id": String(boss_path),
			"ability": ability.to_json()}),
		"incoming": WavePaths.incoming_json(),
		"last_pay": last_pay.duplicate(true), "attackers": MachineHealth.attacks(),
		"offer": offer_json(), "reward": reward.to_json(), "floor_time_s": DB.balance.ticks_to_s(floor_time_ticks),
		"floor_elapsed_s": DB.balance.ticks_to_s(Run.life_time_ticks - floor_started_tick),
	}


## Pole podsumowania zycia (life_settled.phase).
func settle(summary: Dictionary) -> void:
	ability.finish(false)
	summary["phase"] = {"depth": depth, "depths": depths_total, "phase": String(phase), "wave": wave_idx + 1,
		"waves": plan.size(), "bosses": bosses_killed, "sand_left_s": Hourglass.sand_s(),
		"main_bosses": main_bosses.duplicate()}


# --- akcje -----------------------------------------------------------------------------------------------------

## start_wave i start_horde (poza swoja faza wylaczone: wrong_phase); na REWARD tylko
## pick_reward, na OFFER tylko stay_floor i descend_floor.
func actions() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if phase == REWARD:
		return reward.actions()
	if phase == EVENT:
		return Run.side_deals.actions()
	if phase == BOSS_CARD:
		out.append(_action(BossCard.ACTION_DONE, true, &""))
		return out
	if phase == OFFER:
		var stay := not is_last_entry()
		out.append(_action(ACTION_STAY, stay, WHY_FLOOR_DONE))
		out.append(_action(ACTION_DESCEND, true, &""))
		out.append(_action(ACTION_CLOSE, depth >= depths_total, WHY_WRONG_PHASE))
		return out
	if moves.holds():
		out.append(_action(Moves.ACTION_SKIP, true, &""))
	if clock.ready:
		out.append(_action(FloorClock.ACTION_START, true, &""))
	out.append(_action(ACTION_START_WAVE, phase == PREP_START or phase == BREAK, WHY_WRONG_PHASE))
	out.append(_action(ACTION_START_HORDE, phase == HORDE_READY, WHY_WRONG_PHASE))
	if phase == SHOP:
		out.append(_action(ACTION_LEAVE_SHOP, true, &""))
	out.append_array(health.actions())
	return out


## Wylacza akcje, ktorych kind albo id jest na liscie: tryb battle – battle_locks (battle_mode), fazy
## break_lock_phases – break_locks (between_waves; nie, gdy gra czeka na PLAY). Jedyne miejsce blokady –
## wola GameAPI.available_actions(), wiec decide() tez je odrzuca.
func lock_actions(list: Array[Dictionary]) -> void:
	var locks: Array = []
	var why := WHY_BETWEEN_WAVES
	if mode() == MODE_BATTLE:
		locks = DB.balance.get_value("phase.battle_locks", [])
		why = BattleReelSystem.WHY_BATTLE_MODE
	elif not play.held and (DB.balance.get_value("phase.break_lock_phases", []) as Array).has(String(phase)):
		locks = DB.balance.get_value("phase.break_locks", [])
	for a in list:
		if locks.has(String(a["kind"])) or locks.has(String(a["id"])):
			a["enabled"] = false
			a["why_disabled"] = why
		elif a["kind"] == GameAPI.KIND_COUNTER and phase != SHOP and Route.only_on_route():
			a["enabled"] = false
			a["why_disabled"] = Route.WHY_ON_ROUTE


## Debug (kind debug): przeskok fazy – lista debug w GameAPI.
func debug_action(ok: bool, why: StringName) -> Dictionary:
	var a := _action(ACTION_DEBUG_SKIP, ok, why)
	a["kind"] = GameAPI.KIND_DEBUG
	return a


## Wykonuje akcje z listy (GameAPI.decide sprawdzil enabled).
func decide(id: StringName, params: Dictionary = {}) -> Dictionary:
	match id:
		PhaseReward.ACTION_PICK:
			release()
			reward.pick(StringName(str(params["id"])))
			_after_horde()
		Moves.ACTION_SKIP:
			moves.finish(true)
		FloorClock.ACTION_START:
			clock.finish(FloorClock.BY_UI)
		ACTION_START_WAVE, ACTION_START_HORDE:
			moves.finish(true)
			clock.finish(FloorClock.BY_WAVE)
			_start_entry()
		SideDeals.ACTION_ACCEPT, SideDeals.ACTION_DECLINE:
			release()
			var deal := Run.side_deals.accept(str(params["id"])) if id == SideDeals.ACTION_ACCEPT \
				else Run.side_deals.decline()
			_after_event()
			return deal
		SideDeals.ACTION_DOOR:
			var chosen := Run.side_deals.choose_door(str(params["door"]), wave_idx + 1)
			plan[wave_idx]["door"] = chosen["door"]
			route.sync(route_nodes(), depth)
			Run.side_deals.announce_offer()
			return chosen
		ACTION_LEAVE_SHOP:
			_go_to_entry()
		BossCard.ACTION_DONE:
			_leave_card(true)
		ACTION_STAY:
			release()
			_next_entry()
		ACTION_CLOSE:
			release()
			won = true
			route.sync(route_nodes(), depth)
		ACTION_DESCEND:
			release()
			if depth >= depths_total:
				depths_total = Depth.deep()
			EventBus.emit(&"floor_descended", {"from": depth, "to": depth + 1, "left_s": Hourglass.sand_s()})
			moves.enter_floor(depth, depth + 1)
			_enter_floor(depth + 1)
		MachineHealth.ACTION_REPAIR:
			return health.repair_slot(int(params["slot"]))
		ACTION_DEBUG_SKIP:
			moves.finish(true)
			clock.finish(FloorClock.BY_WAVE)
			_skip()
	return {"phase": String(phase), "depth": depth, "wave": wave_idx + 1}


## Zdejmuje pauze decyzji i przejscia (wybor, koniec zycia przy otwartej ofercie – GameAPI.end_life).
func release() -> void:
	moves.cancel()
	card.cancel()
	clock.cancel()
	play.cancel()
	for why: StringName in [Hourglass.PAUSE_PHASE_REWARD, Hourglass.PAUSE_PHASE_OFFER, Hourglass.PAUSE_SIDE_DEAL]:
		if Hourglass.is_paused_by(why):
			Hourglass.pop_pause(why)


## TrapSystem: boss dostal obrazenia (machine -1 = zaklecie).
func on_boss_hit(v: VictimSystem.VictimInst, damage: int, machine: int) -> void:
	if v.id != boss_id:
		return
	boss_hp = TrapSystem.points(v)
	EventBus.emit(&"boss_hit", {"victim": boss_id, "kind": String(boss_kind), "machine": machine,
		"damage": damage, "hp": boss_hp, "hp_max": boss_hp_max}.merged(RoomLayout.where(v)))
	if damage > 0:
		ability.on_hurt()


## TrapSystem: boss padl.
func on_boss_killed(v: VictimSystem.VictimInst, machine: int) -> void:
	if v.id != boss_id:
		return
	bosses_killed += 1
	EventBus.emit(&"boss_killed", {"victim": v.id, "kind": String(boss_kind), "machine": machine, "depth": depth,
		"time_s": DB.balance.ticks_to_s(Run.life_time_ticks - wave_started_tick)}.merged(RoomLayout.where(v)))
	ability.finish(true)
	if boss_kind == BOSS_MINI:
		Hourglass.add_sand(DB.balance.s_to_ticks(_num("boss.mini_kill_time_s")), SOURCE_BOSS_KILL)


# --- zaklecia automatu bitewnego (typy efektow EffectSystem) ------------------------------------------------------

## Pietno: boss dostaje od pulapek × mult przez czas; bez bossa stwor z najwiekszym zyciem na sali (remis – pierwszy
## w kolejce). false = brak celu.
func mark_target(mult: float, ticks: int, source: StringName) -> bool:
	if boss_hp > 0:
		return Run.effects.add_mod(&"boss_damage_mult", &"mult", mult, source, ticks)
	var best: VictimSystem.VictimInst = null
	for v: VictimSystem.VictimInst in Run.chute.waiting():
		if best == null or v.hp > best.hp:
			best = v
	if best == null or mult <= 0.0:
		return false
	best.mark_mult = mult
	best.mark_until = Run.life_time_ticks + ticks
	return true


## Wolne pierscienie biora nastepnych od razu (miedzy ciosami jednego zaklecia).
func refill() -> void:
	_land()


# --- przejscia -------------------------------------------------------------------------------------------------

func _enter_floor(to: int) -> void:
	depth = to
	layout = RoomLayout.draw(layout)
	plan = _floor_plan(depth).duplicate(true)
	floor_firm = FloorFirm.roll(depth)
	bosses.enter_floor(depth, Depth.base())
	wave_idx = 0
	descend_offers_used = 0
	_clear_boss()
	Run.battle.enter_floor()
	Run.traps.enter_floor()
	Run.effects.drop_delayed(SideDeals.SOURCE_PREFIX, &"add_sand_instant")  # czas z drukow nie przechodzi nizej
	var s := Rng.randi_range(STREAM, int(_num("floor_time_s.min")), int(_num("floor_time_s.max")))
	floor_time_ticks = DB.balance.s_to_ticks(s * Run.effects.stat(&"floor_time_mult"))
	floor_started_tick = Run.life_time_ticks
	Hourglass.set_sand(floor_time_ticks, SOURCE_FLOOR)
	clock.begin()
	EventBus.emit(&"floor_entered", {"depth": depth, "depths": depths_total, "waves": plan.size(), "layout": layout,
		"boss": bosses.floor_id,
		"time_s": DB.balance.ticks_to_s(floor_time_ticks)})
	_set_phase(PREP_START)
	_announce_prep()


func _set_phase(to: StringName, left_s: float = 0.0) -> void:
	phase = to
	phase_left_ticks = DB.balance.s_to_ticks(left_s)
	Run.battle.sync()
	var waits := play.sync(phase)
	if PLANNED.has(phase):
		_plan_entry()
	if PLANNED.has(phase) or phase == BOSS_CARD:
		ability.prepare(ability_boss())
	EventBus.emit(&"phase_changed", {"phase": String(phase), "mode": String(mode()), "depth": depth,
		"wave": wave_idx + 1, "waves": plan.size(), "left_s": left_s})
	route.sync(route_nodes(), depth)
	if waits:
		EventBus.emit(&"play_wait_changed", play.to_json().merged({"phase": String(phase), "depth": depth}))


func _plan_entry() -> void:
	WavePaths.ensure(entry(), entry_kind(), depth == 1 and wave_idx == 0)


## Id bossa biezacego wpisu (BossPool), po ktorym laduje sie umiejetnosc: z konca pietra, w srodku mini; "" = fala.
func ability_boss() -> String:
	var kind := _boss_of(entry())
	return bosses.floor_id if kind != &"" and is_last_entry() else String(kind)


## SaveCodec: zapis sprzed czekania na PLAY (albo z innym phase.wait_for_play) dostaje pauze wedlug danych.
func after_load() -> void:
	play.sync(phase)
	if play.held:
		phase_left_ticks = 0
	if not floor_firm.has("chance"):  # zycie sprzed jednej firmy na pietro
		floor_firm = FloorFirm.roll(depth)
	if depths_total < Depth.base():  # zycie sprzed dluzszego przebiegu: dolosuj brakujace pietra
		for d in range(floor_plans.size() + 1, Depth.base() + 1 if not floor_plans.is_empty() else 0):
			floor_plans.append(FloorGen.make_floor(d))
		depths_total = Depth.base()
	if bosses.depth != depth:  # zycie sprzed puli bossow
		bosses.enter_floor(depth, Depth.base())
	if ability.id == "" and PLANNED.has(phase):  # zycie sprzed umiejetnosci bossow
		ability.prepare(ability_boss())


## Start przygotowan bez limitu (PREP_START, HORDE_READY).
func _announce_prep() -> void:
	EventBus.emit(&"prep_started", {"depth": depth, "wave": wave_idx + 1, "waves": plan.size(),
		"kind": _entry_kind(wave_idx), "untimed": is_untimed()})


## Biezacy wpis planu rusza; horda najpierw staje w HORDE_READY i czeka na gracza.
func _start_entry() -> void:
	var e: Dictionary = plan[wave_idx]
	var horde := str(e.get("kind", "")) == KIND_HORDE
	if horde and phase != HORDE_READY:
		_set_phase(HORDE_READY)
		EventBus.emit(&"horde_ready", {"depth": depth, "wave": wave_idx + 1, "count": int(e.get("count", 0)),
			"boss": String(_boss_of(e))})
		_announce_prep()
		return
	if phase == BREAK:
		EventBus.emit(&"break_ended", {"depth": depth, "wave": wave_idx + 1, "left_s": break_left_s(),
			"early": phase_left_ticks > 0 or play.held})
	_plan_entry()
	to_spawn = int(e.get("count", 0))
	queue = 0
	spawn_left_ticks = 0
	lead_pending = true
	wave_started_tick = Run.life_time_ticks
	Run.chute.waves += 1
	Run.chute.spawn_attack = float(e.get("attack", 0.0))
	Run.chute.spawns = (e.get("spawns", []) as Array).duplicate(true)
	Run.chute.elite_left = int(e.get("elite", 0)) if Run.chute.spawns.is_empty() else 0
	Run.chute.elite_weight = StringName(str(e.get("elite_weight", "")))
	_set_phase(HORDE if horde else WAVE)
	EventBus.emit(&"wave_started", {"depth": depth, "wave": wave_idx + 1, "kind": str(e.get("kind", "")),
		"boss": String(_boss_of(e)), "count": to_spawn, "template": str(e.get("template", ""))})
	if horde:
		boss_path = StringName(str(e.get("boss_path", "")))
		_spawn_boss(_boss_of(e), float(e.get("boss_attack", 0.0)))
		_start_boss_clock()
		EventBus.emit(&"boss_started", boss_info().merged({"victim": boss_id, "kind": String(boss_kind),
			"depth": depth, "wave": wave_idx + 1, "limit_s": boss_limit_s}))
		Hourglass.remove_sand(DB.balance.s_to_ticks(float(e.get("time_drain_s", 0.0))), SOURCE_BOSS_DRAIN)
		ability.start_fight()


## Start hordy z bossem glownym: zegar = Depth.boss_time_s, takze gdy na pietrze zostalo mniej.
func _start_boss_clock() -> void:
	var left := Hourglass.sand_s()
	boss_limit_s = Depth.boss_time_s(left) if boss_kind == BOSS_MAIN else 0.0
	if boss_limit_s <= 0.0:
		return
	var surplus := maxf(0.0, left - boss_limit_s)
	var bonus := mini(ResolveSystem.round_currency(surplus * _num("boss.surplus_blood_per_s")),
		int(_num("boss.surplus_blood_max")))
	Hourglass.set_sand(DB.balance.s_to_ticks(boss_limit_s), SOURCE_BOSS_CLOCK)
	Run.earn(&"blood", bonus, SOURCE_BOSS_CLOCK)
	EventBus.emit(&"boss_clock_set", {"limit_s": boss_limit_s, "left_s": left, "surplus_s": surplus,
		"bonus_s": boss_limit_s - _num("boss.limit_s.main"), "bonus": bonus})


func _entry_done() -> void:
	var horde := phase == HORDE
	Run.traps.field.leave_battle()
	MachineHealth.leave_battle()
	EventBus.emit(&"wave_cleared", {"depth": depth, "wave": wave_idx + 1, "kind": KIND_HORDE if horde else KIND_WAVE,
		"time_s": DB.balance.ticks_to_s(Run.life_time_ticks - wave_started_tick)})
	_pay_entry(KIND_HORDE if horde else KIND_WAVE)
	_clear_boss()
	if is_last_entry() and depth >= depths_total:
		main_bosses.append(depth)
		if deep_open and depths_total < Depth.deep():
			_open_offer()
		else:
			won = true
			route.sync(route_nodes(), depth)
	elif not horde:
		_next_entry()
	elif reward.open():
		_open_decision(REWARD)
		reward.announce()
	else:
		_after_horde()


## Zaplata za oczyszczony wpis: phase.wave_pay.<wave|horde> + phase.wave_pay.<rodzaj bossa>.
func _pay_entry(kind: String) -> void:
	var table: Dictionary = DB.balance.get_value("phase.wave_pay", {})
	var pay := {}
	for key: String in [kind, String(boss_kind)]:
		var row: Dictionary = table.get(key, {})
		for cur: String in row:
			pay[cur] = int(pay.get(cur, 0)) + int(row[cur])
	for cur: String in pay:
		Run.earn(StringName(cur), int(pay[cur]), SOURCE_WAVE_PAY)
	last_pay = {"kind": kind, "boss": String(boss_kind), "pay": pay}
	EventBus.emit(&"wave_paid", last_pay.merged({"depth": depth, "wave": wave_idx + 1}))


## Po nagrodzie: oferta zejscia albo nastepny wpis.
func _after_horde() -> void:
	if is_last_entry():
		_open_offer()
	elif depth < depths_total and descend_offers_used < _offers_max():
		descend_offers_used += 1
		_open_offer()
	else:
		_next_entry()


## Nastepny wpis planu; gdy stoi przed nim oferta obcej korporacji albo Sklep – najpierw przystanek.
func _next_entry() -> void:
	wave_idx += 1
	if Route.stops_before(plan, wave_idx, depth).has(Route.EVENT) \
			and Run.side_deals.open(depth, str(floor_firm.get("firm", ""))):
		_open_decision(EVENT)
		Run.side_deals.announce()
	else:
		_after_event()


func _after_event() -> void:
	if Route.stops_before(plan, wave_idx, depth).has(Route.SHOP):
		Run.counter.new_stop()
		_set_phase(SHOP)
	else:
		_go_to_entry()


## Droga do sali biezacego wpisu; przed ostatnia sala pietra najpierw karta bossa.
func _go_to_entry() -> void:
	var boss := _boss_of(plan[wave_idx])
	if is_last_entry() and BossCard.shows(boss):
		_set_phase(BOSS_CARD)
		card.open(boss, bosses.floor_id, depth, wave_idx + 1, plan.size())
	else:
		_enter_entry_room()


func _leave_card(skipped: bool) -> void:
	card.finish(skipped, depth)
	_enter_entry_room()


## Wejscie do sali biezacego wpisu: mala fala po przerwie (z limitem tylko bez czekania na PLAY),
## horda od razu w HORDE_READY.
func _enter_entry_room() -> void:
	moves.enter_room(wave_idx, wave_idx + 1, depth, plan.size())
	if str((plan[wave_idx] as Dictionary).get("kind", "")) == KIND_HORDE:
		_start_entry()
	else:
		var s := 0
		if not PlayWait.wants(BREAK):
			s = Rng.randi_range(STREAM, int(_num("break_seconds_min")), int(_num("break_seconds_max")))
		break_total_ticks = DB.balance.s_to_ticks(s)
		_set_phase(BREAK, s)
		EventBus.emit(&"break_started", {"depth": depth, "wave": wave_idx + 1, "waves": plan.size(),
			"left_s": break_left_s(), "total_s": break_total_s()})


func _open_decision(to: StringName) -> void:
	_set_phase(to)
	if bool(DB.balance.get_value("phase.decision_pauses", false)):
		Hourglass.push_pause(overlay())


func _open_offer() -> void:
	_open_decision(OFFER)
	EventBus.emit(&"descend_offered", offer_json().merged({"depth": depth, "left_s": Hourglass.sand_s()}))


## Debug: przygotowania i przerwa – start; fala i horda – stwory znikaja, wpis sie konczy.
func _skip() -> void:
	if phase == SHOP:
		_go_to_entry()
		return
	if phase == PREP_START or phase == BREAK or phase == HORDE_READY:
		_start_entry()
		return
	to_spawn = 0
	queue = 0
	boss_out = null
	boss_hp = 0
	Run.traps.field.jailed.clear()
	for v: VictimSystem.VictimInst in Run.chute.waiting():
		Run.chute.take(v.id)


# --- naplyw i boss ---------------------------------------------------------------------------------------------

func _release() -> void:
	if to_spawn <= 0:
		return
	spawn_left_ticks -= 1
	if spawn_left_ticks > 0:
		return
	var n := mini(to_spawn, maxi(1, int(_spawn_num("spawn_batch"))))
	to_spawn -= n
	queue += n
	spawn_left_ticks = DB.balance.s_to_ticks(_spawn_num("spawn_every_s"))


## Tempo naplywu: pole wpisu (szablon sali) albo phase.*.
func _spawn_num(key: String) -> float:
	return float((plan[wave_idx] as Dictionary).get(key, _num(key)))


## Wolne pierscienie: najpierw boss, potem kolejka.
func _land() -> void:
	if boss_out != null and Run.chute.land_victim(boss_out, boss_path):
		boss_out = null
	if queue <= 0:
		return
	var n := Run.chute.spawn_batch(queue, lead_pending)
	queue -= n
	lead_pending = lead_pending and n <= 0


func _is_clear() -> bool:
	return is_only_jailed_left() and boss_hp <= 0 and not Run.traps.field.has_jailed()


## Rodzaj wpisu dla UI: wave | mini | main.
func _entry_kind(idx: int) -> String:
	var boss := String(_boss_at(plan[idx], idx))
	return KIND_WAVE if boss == "" else boss


## Boss glowny = ostatni wpis ostatniego pietra; inaczej pole boss wpisu albo mini.
func _boss_of(e: Dictionary) -> StringName:
	return _boss_at(e, wave_idx)


func _boss_at(e: Dictionary, idx: int) -> StringName:
	if str(e.get("kind", "")) != KIND_HORDE:
		return &""
	if depth >= depths_total and idx >= plan.size() - 1:
		return BOSS_MAIN
	return StringName(str(e.get("boss", BOSS_MINI)))


func _spawn_boss(kind: StringName, attack: float) -> void:
	var v := Run.victims.roll_victim(VictimSystem.SOURCE_CHUTE, false)
	v.boss = kind
	v.attack = attack
	boss_out = v
	boss_id = v.id
	boss_kind = kind
	var deep_mult := Depth.boss_hp_mult(depth) if kind == BOSS_MAIN else 1.0
	TrapSystem.set_hp(v, _num("boss.%s_hp" % kind) * deep_mult * TrapSystem.hp_mult())
	boss_hp_max = v.hp_max
	boss_hp = boss_hp_max
	EventBus.emit(&"boss_spawned", boss_info().merged({"victim": v.id, "kind": String(kind), "depth": depth, "hp": boss_hp,
		"hp_max": boss_hp_max, "path_id": String(boss_path)}))


func _clear_boss() -> void:
	ability.finish(false)
	boss_id = -1
	boss_kind = &""
	boss_hp = 0
	boss_hp_max = 0
	boss_out = null
	boss_path = &""
	boss_limit_s = 0.0


## Podzialka paska bossa w punktach zycia: [drobna, gruba] ([] = nie ma bossa).
func _bar_ticks() -> Array:
	return DB.balance.get_value("phase.boss.bar_ticks_hp.%s" % boss_kind, []) if boss_kind != &"" else []


# --- pomocnicze ------------------------------------------------------------------------------------------------

func _offers_max() -> int:
	return int(_num("descend_offers_max"))


## Granica losowanego czasu pietra (po stacie floor_time_mult).
func _time_s(edge: String) -> float:
	return _num("floor_time_s.%s" % edge) * Run.effects.stat(&"floor_time_mult")


static func _num(key: String) -> float:
	return float(DB.balance.get_value("phase.%s" % key, 0.0))


func _action(id: StringName, ok: bool, why: StringName) -> Dictionary:
	return {"id": id, "kind": KIND, "params": {}, "cost": {}, "enabled": ok, "why_disabled": &"" if ok else why,
		"label_key": "ACTION_%s" % String(id).to_upper()}


## Bledy data/floors.json i phase.* (DB.validate).
static func validate() -> Array[String]:
	var out: Array[String] = []
	var plans: Variant = DB.floors.get("plans", null)
	if not plans is Array or (plans as Array).is_empty():
		return ["floors.json: brak planow pieter (plans)"]
	for i in (plans as Array).size():
		var rows: Variant = plans[i]
		var where := "floors.json pietro %d" % (i + 1)
		if not rows is Array or (rows as Array).is_empty():
			out.append("%s: pusty plan" % where)
			continue
		for e: Variant in rows:
			if not e is Dictionary or not [KIND_WAVE, KIND_HORDE].has(str((e as Dictionary).get("kind", ""))):
				out.append("%s: wpis bez kind wave|horde" % where)
			elif float((e as Dictionary).get("time_drain_s", 0.0)) < 0.0:
				out.append("%s: time_drain_s musi byc >= 0" % where)
			elif float((e as Dictionary).get("attack", 0.0)) < 0.0 or float((e as Dictionary).get("boss_attack", 0.0)) < 0.0:
				out.append("%s: attack i boss_attack musza byc >= 0" % where)
			elif int((e as Dictionary).get("count", 0)) <= 0:
				out.append("%s: count musi byc > 0" % where)
			elif not [String(BOSS_MINI), String(BOSS_MAIN)].has(str((e as Dictionary).get("boss", BOSS_MINI))):
				out.append("%s: boss = mini | main" % where)
		var last: Variant = (rows as Array).back()
		if last is Dictionary and str((last as Dictionary).get("kind", "")) != KIND_HORDE:
			out.append("%s: ostatni wpis musi byc horda" % where)
	if _num("floor_time_s.min") <= 0.0 or _num("floor_time_s.max") < _num("floor_time_s.min"):
		out.append("balance.json phase.floor_time_s: 0 < min <= max")
	if _num("break_seconds_min") < 1.0 or _num("break_seconds_max") < _num("break_seconds_min"):
		out.append("balance.json phase.break_seconds_min/max: 1 <= min <= max")
	out.append_array(PhaseReward.validate())
	out.append_array(MachineHealth.validate())
	out.append_array(Moves.validate())
	out.append_array(BossCard.validate())
	out.append_array(FloorClock.validate())
	out.append_array(PlayWait.validate())
	out.append_array(Route.validate())
	out.append_array(FloorGen.validate())
	out.append_array(TrapSystem.validate())
	out.append_array(Pool.validate())
	var pays: Dictionary = DB.balance.get_value("phase.wave_pay", {})
	for key: String in [KIND_WAVE, KIND_HORDE, String(BOSS_MINI), String(BOSS_MAIN)]:
		if not pays.get(key, null) is Dictionary:
			out.append("balance.json phase.wave_pay: brak '%s'" % key)
			continue
		for cur: String in pays[key]:
			if not BattleReelSystem.CURRENCIES.has(cur) or int(pays[key][cur]) < 0:
				out.append("balance.json phase.wave_pay.%s: '%s' – znana waluta i kwota >= 0" % [key, cur])
	var limits: Dictionary = DB.balance.get_value("phase.boss.limit_s", {})
	for k: String in limits:
		if k != String(BOSS_MAIN) or float(limits[k]) < 0.0:
			out.append("balance.json phase.boss.limit_s: tylko klucz main, wartosc >= 0 (jest '%s')" % k)
	for k: String in [String(BOSS_MINI), String(BOSS_MAIN)]:
		var bar: Array = DB.balance.get_value("phase.boss.bar_ticks_hp.%s" % k, [])
		if bar.size() != BAR_TICKS or float(bar.min()) <= 0.0:
			out.append("balance.json phase.boss.bar_ticks_hp.%s: [drobna, gruba], obie > 0" % k)
	out.append_array(Depth.validate())
	for k: String in ["boss.mini_hp", "boss.main_hp", "boss.deep_hp_mult", "spawn_batch"]:
		if _num(k) < 1.0:
			out.append("balance.json phase.%s musi byc >= 1" % k)
	return out
