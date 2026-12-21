# Ocaleni, Chor, Alembik i Prog (M6 – P1–P3, P7, D10, K1). Ocalony z Maszyny (ResolveSystem.on_survivor) staje
# przy niej jako karta (SurvivorInst state card) z timerem: zwykly survivors.decide_s (15 s) → domyslna trasa
# Chor → wolny kociol Alembiku → Prog; rzadki (Niewinny, Szczegolny) survivors.decide_rare_s (30 s) → Prog (decyzja
# zawsze gracza). Karta nie blokuje Maszyny. Decyzje (akcje survivor_* – te same na karcie i na Progu):
# Chor (miejsce zwykle albo miejsce Szczegolnego), Alembik (pierwszy wolny kociol), rekrutacja (HelperSystem).
# Chor: miejsca choir_slots_start + kupione (choir_seat_costs, do choir_slots_max) + stat choir_slots_add;
# dochod wspolnym zegarem co choir_every_s czasu zycia (stoi w pauzie): Σ (choir_income | choir_income_innocent)
# × stat choir_income_mult, w dol do wielokrotnosci resolve.round_to. Szczegolny na swoim miejscu – efekty
# z data/choir_specials.json (zrodlo choir:<special>; obiekty Szczegolnych – M7).
# Alembik: kotly alembic_cauldrons_start + kupione (alembic_cauldron_costs); saczenie alembic_time_s × stat
# alembic_time_mult; na koncu wynik z tabeli rodzaju (DB.alembic_weights, strumien Rng "alembic"), kociol READY
# czeka na alembic_collect: souls_x3 → Dusze × alembic_souls_mult wyceny z chwili ocalenia, inaczej +1 krysztal.
# M10: CRUCIBLE (stat crystal_find_mult) przesuwa tabele (alembic_weights), ALEMBIC TIME – alembic_time_mult.
# 21.12.2026 (decyzja autora): los Ocalonego = Alembik / Kat / Spowiednik; Chor za flaga survivors.choir_enabled
# (domyslnie false: bez decyzji i auto-trasy do Choru, miejsc i rekrutacji z Choru).
# Smierc: karty, Prog i kotly przepadaja (nowe zycie = nowy system).
# Specyfikacja: docs/mechaniki/06_ocaleni_chor_alembik.md, API.md §2.1/§3/§4.1. Instancja: Run.survivors.
class_name SurvivorSystem
extends RefCounted

const KIND_COMMON: StringName = &"common"
const KIND_INNOCENT: StringName = &"innocent"
const KIND_SPECIAL: StringName = &"special"
const AT_CARD: StringName = &"card"
const AT_THRESHOLD: StringName = &"threshold"
const AT_CHOIR: StringName = &"choir"
const AT_ALEMBIC: StringName = &"alembic"
## Ocalony z automatu 3×3 (spawn_external) – stan tylko na czas decyzji w tym samym wywolaniu.
const AT_REELS: StringName = &"reels"
const RECRUITED: StringName = &"recruited"
const CHOICE_CHOIR: StringName = &"choir"
const CHOICE_ALEMBIC: StringName = &"alembic"
const CHOICE_RECRUIT: StringName = &"recruit"
const SEAT_NORMAL: StringName = &"normal"
const SEAT_SPECIAL: StringName = &"special"
const STREAM: StringName = &"alembic"
const SOURCE_CHOIR: StringName = &"choir"
const SOURCE_ALEMBIC: StringName = &"alembic"
## D256 T5: zrodlo piasku Hymnu Choru (sand_added.source).
const SOURCE_HYMN: StringName = &"choir_hymn"
## Q-325 (P-103, P-099 D2): zrodlo Lat Naznaczonego w Chorze (years_changed.source).
const SOURCE_MARKED_CHOIR: StringName = &"marked_choir"
const REASON_RARE: StringName = &"rare_timeout"
const REASON_FULL: StringName = &"full"
const REASON_MACHINE_GONE: StringName = &"machine_gone"
## M8 Zgaszona Swieca – czlonek Choru ucieka (strumien envelopes – Karty Losu).
const REASON_SNUFFED: StringName = &"snuffed"
const ENVELOPES_STREAM: StringName = &"envelopes"
const WHY_CHOIR_OFF: StringName = &"choir_off"
const WHY_CHOIR_FULL: StringName = &"choir_full"
const WHY_SPECIAL_FULL: StringName = &"special_seat_full"
const WHY_NO_CAULDRON: StringName = &"no_cauldron"
const WHY_CANT_RECRUIT: StringName = &"cant_recruit"
const WHY_MAX_SEATS: StringName = &"max_seats"
const WHY_MAX_CAULDRONS: StringName = &"max_cauldrons"
const WHY_NO_SOULS: StringName = &"no_souls"
const WHY_EMPTY: StringName = &"empty"
const WHY_NOT_READY: StringName = &"not_ready"
const CAULDRON_EMPTY: StringName = &"empty"
const CAULDRON_WORKING: StringName = &"working"
const CAULDRON_READY: StringName = &"ready"
const CHOICE_KEYS: Array[String] = ["choir", "alembic", "recruit", "auto_choir", "auto_alembic", "threshold"]


## Ocalony (karta przy Maszynie, Prog, Chor, kociol).
class SurvivorInst:
	extends RefCounted
	var id: int = 0
	var victim: int = 0
	var weight: StringName = &""
	var look: StringName = &"plain"
	var kind: StringName = &"common"
	var special: StringName = &""
	## Wycena Dusz z chwili ocalenia (Alembik: Dusze × alembic_souls_mult).
	var souls_value: int = 0
	var machine: int = -1
	var def_id: StringName = &""
	var state: StringName = &"card"
	var decide_left_ticks: int = 0
	var decide_total_ticks: int = 0
	var appeared_tick: int = 0
	## Czas zycia wejscia w biezacy stan (Prog – threshold_wait_s).
	var since_tick: int = 0
	## Q-325 (P-103, P-099 D2): Ocalony z Naznaczonego – w Chorze daje Lata co victims.marked_choir_years_every_s.
	var marked: bool = false
	var marked_left_ticks: int = 0

	func rare() -> bool:
		return kind != &"common"

	func can_recruit() -> bool:
		return kind != &"special"

	func to_json() -> Dictionary:
		return {
			"id": id, "victim": victim, "weight": String(weight), "look": String(look),
			"kind": String(kind), "special": String(special), "rare": rare(), "souls_value": souls_value,
			"machine": machine, "def": String(def_id), "state": String(state),
			"left_s": DB.balance.ticks_to_s(maxi(0, decide_left_ticks)) if state == &"card" else 0.0,
			"total_s": DB.balance.ticks_to_s(decide_total_ticks), "can_recruit": can_recruit(),
			"appeared_s": DB.balance.ticks_to_s(appeared_tick), "marked": marked,
		}


## Kociol Alembiku (= komora; 17.12.2026 – 3 komory, wybor komory: AlembicChambers).
class Cauldron:
	extends RefCounted
	var survivor: SurvivorInst = null
	var left_ticks: int = 0
	var total_ticks: int = 0
	var result: StringName = &""
	var ready: bool = false

	func occupied() -> bool:
		return survivor != null

	## Rodzaj tabeli Alembiku: rodzaj Ocalonego (common/innocent/special); "" = pusty.
	func table_kind() -> StringName:
		return survivor.kind if survivor != null else &""

	func state() -> StringName:
		if not occupied():
			return &"empty"
		return &"ready" if ready else &"working"

	func clear() -> void:
		survivor = null
		ready = false
		result = &""


var effects: EffectSystem
var next_id: int = 1
var cards: Array[SurvivorInst] = []
var threshold: Array[SurvivorInst] = []
## Czlonkowie na miejscach zwyklych (zwykli i Niewinni).
var choir: Array[SurvivorInst] = []
var special_member: SurvivorInst = null
var seats_bought: int = 0
var cauldrons: Array[Cauldron] = []
var cauldrons_bought: int = 0
var choir_ticks: int = 0
var survivors_total: int = 0
## Liczniki do metryk (podsumowanie): wybory, dochod Choru, wyniki Alembiku, najwiecej czlonkow.
var choices: Dictionary = {}
var choir_income_total: int = 0
var choir_max_members: int = 0
var alembic_results: Dictionary = {}
## D256 T5 Hymn Choru: wlewy piasku za wejscia do Choru w zyciu (limit stat choir_join_sand_uses) i suma (ticki).
var hymn_uses: int = 0
var hymn_sand_ticks: int = 0
## Q-325: Lata z Naznaczonych w Chorze (suma w zyciu).
var marked_choir_years: float = 0.0
## Efekty okresowe Szczegolnego: [{effect, every_ticks, left_ticks, source}].
var _special_timers: Array[Dictionary] = []
var _connections: Array[Dictionary] = []
## Chor jako 4. opcja losu Ocalonego (survivors.choir_enabled; decyzja autora 21.12.2026 – domyslnie wylaczony).
var choir_enabled: bool:
	get:
		return bool(DB.balance.get_value("survivors.choir_enabled", false))


func _init(effect_system: EffectSystem = null) -> void:
	effects = effect_system
	for k in CHOICE_KEYS:
		choices[k] = 0
	_listen(&"machine_dismantled", _on_machine_dismantled)


func runs_in_pause() -> bool:
	return false


func dispose() -> void:
	for c in _connections:
		if EventBus.is_connected(c["signal"], c["callable"]):
			EventBus.disconnect(c["signal"], c["callable"])
	_connections.clear()


## Start zycia (Run.start_floor): kotly startowe.
func start_life() -> void:
	cauldrons.clear()
	for i in int(DB.balance.get_value("survivors.alembic_cauldrons_start", 0)):
		cauldrons.append(Cauldron.new())


func tick(_ticks: int = 1) -> void:
	for s in cards.duplicate():
		s.decide_left_ticks -= 1
		if s.decide_left_ticks <= 0:
			_timeout(s)
	_choir_tick()
	_marked_choir_tick()
	_special_tick()
	for i in cauldrons.size():
		var c := cauldrons[i]
		if not c.occupied() or c.ready:
			continue
		c.left_ticks -= 1
		if c.left_ticks <= 0:
			_alembic_finish(i)


# --- pojawienie i timer -------------------------------------------------------------------------------------------

## Ocalony z Maszyny (ResolveSystem): karta z timerem 15 s (zwykly) / 30 s (rzadki).
func on_survivor(m: MachineSystem.MachineInst, v: VictimSystem.VictimInst) -> SurvivorInst:
	survivors_total += 1
	var s := SurvivorInst.new()
	s.id = next_id
	next_id += 1
	s.victim = v.id
	s.weight = v.weight_id
	s.look = v.look
	s.special = v.special_id
	s.kind = KIND_SPECIAL if v.special_id != &"" else (KIND_INNOCENT if v.is_rare else KIND_COMMON)
	s.souls_value = v.souls
	s.marked = v.marked
	s.machine = m.id if m != null else -1
	s.def_id = m.def_id if m != null else &""
	s.state = AT_CARD
	var key := "survivors.decide_rare_s" if s.rare() else "survivors.decide_s"
	s.decide_total_ticks = maxi(1, DB.balance.s_to_ticks(float(DB.balance.get_value(key, 0.0))))
	s.decide_left_ticks = s.decide_total_ticks
	s.appeared_tick = Run.life_time_ticks
	s.since_tick = Run.life_time_ticks
	cards.append(s)
	EventBus.emit(&"survivor_appeared", {
		"survivor": s.id, "machine": s.machine, "def": String(s.def_id), "victim": v.id,
		"weight": String(v.weight_id), "look": String(v.look), "kind": String(s.kind),
		"special": String(s.special), "souls_value": s.souls_value, "rare": s.rare(),
		"decide_s": DB.balance.ticks_to_s(s.decide_total_ticks), "to": String(AT_CARD),
		"choir_count": Run.choir_count, "choir_slots": seats(),
	})
	return s


## Ocalony spoza Maszyny (automat 3×3 – linia ocalonych, ReelSystem.pick_survivor): zwykly, bez ofiary i Maszyny,
## stan AT_REELS, wpiety na liste kart tylko na czas decyzji (pending() go widzi – decide() / HelperSystem.recruit()
## kieruja go istniejaca sciezka w tym samym wywolaniu). auto_route = od razu domyslna trasa karty zwyklej (Chor →
## wolny kociol → Prog; s.state = miejsce). Bez survivor_appeared (to nie lup Maszyny – cele schematow i karta przy
## Maszynie go nie dotycza); liczy sie do survivors_total.
func spawn_external(souls_value: int, auto_route: bool = false) -> SurvivorInst:
	survivors_total += 1
	var s := SurvivorInst.new()
	s.id = next_id
	next_id += 1
	s.victim = -1
	s.kind = KIND_COMMON
	s.souls_value = maxi(0, souls_value)
	s.machine = -1
	s.state = AT_REELS
	s.decide_total_ticks = 1
	s.decide_left_ticks = 1
	s.appeared_tick = Run.life_time_ticks
	s.since_tick = Run.life_time_ticks
	cards.append(s)
	if auto_route:
		_timeout(s)
	return s


func _timeout(s: SurvivorInst) -> void:
	cards.erase(s)
	if s.rare():
		_to_threshold(s, REASON_RARE)
		return
	if _can_join_choir(s):
		choices["auto_choir"] = int(choices["auto_choir"]) + 1
		EventBus.emit(&"survivor_auto_routed", {"survivor": s.id, "to": String(AT_CHOIR), "kind": String(s.kind)})
		_join_choir(s)
	elif free_cauldron() >= 0:
		choices["auto_alembic"] = int(choices["auto_alembic"]) + 1
		EventBus.emit(&"survivor_auto_routed", {"survivor": s.id, "to": String(AT_ALEMBIC), "kind": String(s.kind)})
		_put_alembic(s, free_cauldron())
	else:
		EventBus.emit(&"survivor_auto_routed", {"survivor": s.id, "to": String(AT_THRESHOLD), "kind": String(s.kind)})
		_to_threshold(s, REASON_FULL)


func _to_threshold(s: SurvivorInst, reason: StringName) -> void:
	cards.erase(s)
	s.state = AT_THRESHOLD
	s.machine = -1
	s.since_tick = Run.life_time_ticks
	threshold.append(s)
	choices["threshold"] = int(choices["threshold"]) + 1
	EventBus.emit(&"survivor_to_threshold", {
		"survivor": s.id, "kind": String(s.kind), "reason": String(reason), "threshold_count": threshold.size(),
		"threshold_rare": threshold_rare(),
	})


## Rozbiorka Maszyny z karta – Ocalony od razu na Prog (06 §3, ROBOCZE).
func _on_machine_dismantled(p: Dictionary) -> void:
	if not Run.is_alive:
		return
	for s in cards.duplicate():
		if s.machine == int(p.get("machine", -1)):
			_to_threshold(s, REASON_MACHINE_GONE)


# --- decyzje ------------------------------------------------------------------------------------------------------

## Ocalony na karcie albo na Progu (null = brak).
func pending(id: int) -> SurvivorInst:
	for s in cards:
		if s.id == id:
			return s
	for s2 in threshold:
		if s2.id == id:
			return s2
	return null


func choir_member(id: int) -> SurvivorInst:
	for s in choir:
		if s.id == id:
			return s
	return null


func pending_all() -> Array[SurvivorInst]:
	var out: Array[SurvivorInst] = []
	out.append_array(cards)
	out.append_array(threshold)
	return out


## {ok, why} – Chor dla Ocalonego (Szczegolny: miejsce Szczegolnego).
func can_choir(s: SurvivorInst) -> Dictionary:
	if not choir_enabled:
		return _no(WHY_CHOIR_OFF)
	if s.kind == KIND_SPECIAL:
		return _ok() if _special_free() else _no(WHY_SPECIAL_FULL)
	return _ok() if choir.size() < seats() else _no(WHY_CHOIR_FULL)


func _can_join_choir(s: SurvivorInst) -> bool:
	return bool(can_choir(s)["ok"])


func can_alembic(_s: SurvivorInst) -> Dictionary:
	return _ok() if free_cauldron() >= 0 else _no(WHY_NO_CAULDRON)


## Decyzja gracza (akcja survivor_choir / survivor_alembic; alembic_insert – chamber >= 0) – sprawdz can_* wczesniej.
func decide(id: int, choice: StringName, chamber: int = -1) -> Dictionary:
	var s := pending(id)
	if s == null:
		return {}
	var from := s.state
	var waited := DB.balance.ticks_to_s(Run.life_time_ticks - s.since_tick)
	cards.erase(s)
	threshold.erase(s)
	choices[String(choice)] = int(choices.get(String(choice), 0)) + 1
	EventBus.emit(&"survivor_decided", {
		"survivor": s.id, "choice": String(choice), "class": "", "from": String(from), "kind": String(s.kind),
		"waited_s": waited,
	})
	match choice:
		CHOICE_CHOIR:
			_join_choir(s)
		CHOICE_ALEMBIC:
			_put_alembic(s, chamber if chamber >= 0 else free_cauldron())
	return {"survivor": s.id, "choice": String(choice)}


## Rekrutacja z karty / Progu / Choru: Ocalony znika ze swojego miejsca (koszt i pomocnik – HelperSystem.recruit).
## from = card/threshold/choir. Zwraca Ocalonego (null = brak).
func take_for_recruit(id: int, from_choir: bool, helper_class: StringName) -> SurvivorInst:
	var s := choir_member(id) if from_choir else pending(id)
	if s == null:
		return null
	var from := s.state
	var waited := DB.balance.ticks_to_s(Run.life_time_ticks - s.since_tick)
	if from_choir:
		choir.erase(s)
		Run.choir_count = choir.size()
		EventBus.emit(&"choir_left", {"survivor": s.id, "kind": String(s.kind), "reason": String(RECRUITED)})
	else:
		cards.erase(s)
		threshold.erase(s)
	s.state = RECRUITED
	choices["recruit"] = int(choices["recruit"]) + 1
	EventBus.emit(&"survivor_decided", {
		"survivor": s.id, "choice": String(CHOICE_RECRUIT), "class": String(helper_class), "from": String(from),
		"kind": String(s.kind), "waited_s": waited,
	})
	return s


# --- Chor ---------------------------------------------------------------------------------------------------------

## M8 Zgaszona Swieca: losowy czlonek Choru na miejscu zwyklym (nie Szczegolny) ucieka -> choir_left {reason:
## snuffed}. false = pusty Chor (karta stosuje fallback_card).
func choir_remove_random(source: StringName) -> bool:
	if choir.is_empty():
		return false
	var s := choir[Rng.randi_range(ENVELOPES_STREAM, 0, choir.size() - 1)]
	choir.erase(s)
	s.state = REASON_SNUFFED
	Run.choir_count = choir.size()
	EventBus.emit(&"choir_left", {"survivor": s.id, "kind": String(s.kind), "reason": String(REASON_SNUFFED),
		"source": String(source)})
	return true


## Miejsca zwykle: start + kupione (do choir_slots_max) + stat choir_slots_add (Cieply Chor – M8).
func seats() -> int:
	var start := int(DB.balance.get_value("survivors.choir_slots_start", 0))
	var bought_max := int(DB.balance.get_value("survivors.choir_slots_max", start))
	var add := int(effects.stat(&"choir_slots_add")) if effects != null else 0
	return mini(start + seats_bought, maxi(start, bought_max)) + maxi(0, add)


func special_seats() -> int:
	return int(DB.balance.get_value("survivors.choir_special_seats", 0))


func _special_free() -> bool:
	return special_seats() > 0 and special_member == null


## Cena kolejnego miejsca w Duszach (−1 = limit).
func next_seat_cost() -> int:
	var costs: Array = DB.balance.get_value("survivors.choir_seat_costs", [])
	var start := int(DB.balance.get_value("survivors.choir_slots_start", 0))
	if seats_bought >= costs.size() or start + seats_bought >= int(DB.balance.get_value("survivors.choir_slots_max", 0)):
		return -1
	return int(costs[seats_bought])


func can_buy_seat() -> Dictionary:
	var price := next_seat_cost()
	if price < 0:
		return _no(WHY_MAX_SEATS)
	if Run.souls < price:
		return _no(WHY_NO_SOULS)
	return _ok()


func buy_seat() -> Dictionary:
	var price := next_seat_cost()
	Run.spend(&"souls", price, &"choir_seat")
	seats_bought += 1
	var p := {"seats": seats(), "price": price, "bought": seats_bought}
	EventBus.emit(&"choir_seat_bought", p)
	return p


func _join_choir(s: SurvivorInst) -> void:
	s.state = AT_CHOIR
	s.machine = -1
	s.since_tick = Run.life_time_ticks
	s.marked_left_ticks = _marked_choir_every_ticks()
	var seat := SEAT_NORMAL
	if s.kind == KIND_SPECIAL:
		seat = SEAT_SPECIAL
		special_member = s
		_special_join(s)
	else:
		choir.append(s)
		Run.choir_count = choir.size()
		choir_max_members = maxi(choir_max_members, choir.size())
	var hymn_s := _choir_hymn()
	EventBus.emit(&"choir_joined", {
		"survivor": s.id, "kind": String(s.kind), "seat": String(seat), "members": choir.size(), "seats": seats(),
		"hymn_sand_s": hymn_s, "hymn_uses": hymn_uses,
	})


## D256 T5 (decyzja autora 15.11.2026): +choir_join_sand_s piasku za wejscie do Choru, najwyzej choir_join_sand_uses
## razy w zyciu – Hourglass.add_sand zrodlem choir_hymn (wlew skonczony, poza limitem zabojstw). Zwraca dodane s.
func _choir_hymn() -> float:
	var v := effects.stat(&"choir_join_sand_s")
	if v <= 0.0 or hymn_uses >= roundi(effects.stat(&"choir_join_sand_uses")):
		return 0.0
	hymn_uses += 1
	var before := Run.sand_ticks
	Hourglass.add_sand(DB.balance.s_to_ticks(v), SOURCE_HYMN)
	hymn_sand_ticks += Run.sand_ticks - before
	return DB.balance.ticks_to_s(Run.sand_ticks - before)


## Dochod co choir_every_s (wspolny zegar czasu zycia) – 0 przy pustym Chorze (zdarzenie tylko przy > 0).
func income() -> int:
	var raw := 0.0
	for s in choir:
		var key := "survivors.choir_income_innocent" if s.kind == KIND_INNOCENT else "survivors.choir_income"
		raw += float(DB.balance.get_value(key, 0))
	if raw <= 0.0:
		return 0
	raw *= network_mult()
	raw *= effects.stat(&"choir_income_mult") if effects != null else 1.0
	var step := float(DB.balance.get_value("resolve.round_to", 1))
	if step <= 0.0:
		return floori(raw + ResolveSystem.EPS)
	return int(floorf(raw / step + ResolveSystem.EPS) * step)


## P-099 pkt 3 / P-101 A (D1 b, przelacznik do pomiaru Analityka, ROBOCZE): 1 + choir_network_pct × liczba glow
## w Chorze (zwykli + niewinni, bez Szczegolnego). Przy 0 (domyslnie, kanon K2) = 1.0 – bez zmian.
func network_mult() -> float:
	return 1.0 + float(DB.balance.get_value("survivors.choir_network_pct", 0.0)) * choir.size()


func _every_ticks() -> int:
	return DB.balance.s_to_ticks(float(DB.balance.get_value("survivors.choir_every_s", 0.0)))


func _choir_tick() -> void:
	var every := _every_ticks()
	if every <= 0:
		return
	choir_ticks += 1
	if choir_ticks < every:
		return
	choir_ticks = 0
	var n := income()
	if n <= 0:
		return
	choir_income_total += n
	Run.earn(&"souls", n, SOURCE_CHOIR)
	EventBus.emit(&"choir_income", {
		"souls": n, "members": choir.size(), "innocents": choir.filter(func(s: SurvivorInst) -> bool:
			return s.kind == KIND_INNOCENT).size(),
		"mult": effects.stat(&"choir_income_mult") if effects != null else 1.0, "network_mult": network_mult(),
	})


## Q-325 (P-103, P-099 D2 – przelacznik Analityka, ROBOCZE): okres Lat Naznaczonego w Chorze w tickach;
## 0 = wylaczone (victims.marked_choir_years_every_s 0 – kanon: raty przy ocaleniu).
static func _marked_choir_every_ticks() -> int:
	var every_s := float(DB.balance.get_value("victims.marked_choir_years_every_s", 0.0))
	return DB.balance.s_to_ticks(every_s) if every_s > 0.0 else 0


static func marked_choir_on() -> bool:
	return _marked_choir_every_ticks() > 0


## Kazdy Ocalony Naznaczony na miejscu Choru (zwyklym albo Szczegolnego) co every_s czasu zycia od wejscia:
## +victims.marked_choir_years Lat (zrodlo marked_choir), przyciete do years.source_cap_pct × Prog (L2). Wyjscie
## z Choru (rekrutacja, Zgaszona Swieca) konczy wyplaty.
func _marked_choir_tick() -> void:
	var every := _marked_choir_every_ticks()
	if every <= 0 or Run.years_sys == null:
		return
	var members: Array[SurvivorInst] = choir.duplicate()
	if special_member != null:
		members.append(special_member)
	for s in members:
		if not s.marked:
			continue
		s.marked_left_ticks -= 1
		if s.marked_left_ticks > 0:
			continue
		s.marked_left_ticks = every
		var n := marked_choir_amount()
		if n <= 0.0 or not Run.is_alive:
			continue
		marked_choir_years += n
		Run.years_sys.add_years(n, SOURCE_MARKED_CHOIR)


## Lata jednej wyplaty: victims.marked_choir_years, max years.source_cap_pct × Prog (L2 – zadne zrodlo > 10% naraz).
static func marked_choir_amount() -> float:
	var n := float(DB.balance.get_value("victims.marked_choir_years", 0.0))
	var thr := Run.years_sys.threshold if Run.years_sys != null else 0.0
	var cap := float(DB.balance.get_value("years.source_cap_pct", 0.0)) * thr
	return minf(n, cap) if cap > 0.0 else n


func next_payment_s() -> float:
	return DB.balance.ticks_to_s(maxi(0, _every_ticks() - choir_ticks))


## Szczegolny siada: efekty bez every_s do konca zycia (zrodlo choir:<special>), okresowe – timery.
func _special_join(s: SurvivorInst) -> void:
	var entry := DB.choir_special(s.special)
	var source := StringName("choir:%s" % s.special)
	for e: Variant in entry.get("effects", []):
		if not e is Dictionary:
			continue
		var eff := _resolved((e as Dictionary))
		if eff.has("every_s"):
			var every := maxi(1, DB.balance.s_to_ticks(float(eff["every_s"])))
			_special_timers.append({"effect": eff, "every": every, "left": every, "source": source})
		elif effects != null:
			effects.apply_effect(eff, source)


func _special_tick() -> void:
	for t in _special_timers:
		t["left"] = int(t["left"]) - 1
		if int(t["left"]) <= 0:
			t["left"] = int(t["every"])
			if effects != null:
				effects.apply_effect(t["effect"], t["source"])


static func _resolved(e: Dictionary) -> Dictionary:
	var out := e.duplicate(true)
	for k: String in ["value", "every_s", "cap"]:
		if out.has(k):
			out[k] = DB.balance.resolve_num(out[k])
	return out


# --- Alembik ------------------------------------------------------------------------------------------------------

func cauldrons_max() -> int:
	return int(DB.balance.get_value("survivors.alembic_cauldrons_start", 0)) \
		+ (DB.balance.get_value("survivors.alembic_cauldron_costs", []) as Array).size()


func next_cauldron_cost() -> int:
	var costs: Array = DB.balance.get_value("survivors.alembic_cauldron_costs", [])
	return int(costs[cauldrons_bought]) if cauldrons_bought < costs.size() else -1


func can_buy_cauldron() -> Dictionary:
	var price := next_cauldron_cost()
	if price < 0:
		return _no(WHY_MAX_CAULDRONS)
	if Run.souls < price:
		return _no(WHY_NO_SOULS)
	return _ok()


func buy_cauldron() -> Dictionary:
	var price := next_cauldron_cost()
	Run.spend(&"souls", price, &"cauldron")
	cauldrons_bought += 1
	cauldrons.append(Cauldron.new())
	var p := {"cauldrons": cauldrons.size(), "price": price}
	EventBus.emit(&"cauldron_bought", p)
	return p


## Indeks pierwszego pustego kotla (−1 = brak).
func free_cauldron() -> int:
	for i in cauldrons.size():
		if not cauldrons[i].occupied():
			return i
	return -1


func alembic_ticks() -> int:
	var m := effects.stat(&"alembic_time_mult") if effects != null else 1.0
	return maxi(1, DB.balance.s_to_ticks(float(DB.balance.get_value("survivors.alembic_time_s", 0.0)) * m))


func _put_alembic(s: SurvivorInst, index: int) -> void:
	if index < 0 or index >= cauldrons.size():
		_to_threshold(s, REASON_FULL)
		return
	var c := cauldrons[index]
	var from := String(s.state)
	s.state = AT_ALEMBIC
	s.machine = -1
	s.since_tick = Run.life_time_ticks
	c.clear()
	c.survivor = s
	c.total_ticks = alembic_ticks()
	c.left_ticks = c.total_ticks
	c.ready = false
	c.result = &""
	EventBus.emit(&"alembic_started", {
		"cauldron": index, "survivor": s.id, "kind": String(s.kind), "time_s": DB.balance.ticks_to_s(c.total_ticks),
	})
	AlembicChambers.emit_inserted(index, c, from)


## Tabela Alembiku rodzaju po statach (M10 CRUCIBLE): stopnie = crystal_find_mult − 1; kazdy przesuwa
## survivors.crystal_find_shift_pts pkt wagi z souls_x3 po rowno na survivors.crystal_find_targets (obecne w tabeli).
## Tabela bez souls_x3 (Szczegolni, Niewinni) – bez zmian. Kolejnosc kluczy zostaje (determinizm pick_weighted).
func alembic_weights(kind: StringName) -> Dictionary:
	var w := DB.alembic_weights(kind)
	var steps := (effects.stat(&"crystal_find_mult") if effects != null else 1.0) - 1.0
	if steps <= 0.0 or not w.has(String(DB.ALEMBIC_SOULS)):
		return w
	var targets: Array = (DB.balance.get_value("survivors.crystal_find_targets", []) as Array).filter(
		func(t: Variant) -> bool: return w.has(str(t)))
	if targets.is_empty():
		return w
	var key := String(DB.ALEMBIC_SOULS)
	var moved := minf(float(w[key]), steps * float(DB.balance.get_value("survivors.crystal_find_shift_pts", 0.0)))
	w[key] = float(w[key]) - moved
	for t: Variant in targets:
		w[str(t)] = float(w[str(t)]) + moved / targets.size()
	return w


## Koniec saczenia: wynik z tabeli rodzaju (strumien alembic) – kociol READY czeka na odbior.
func _alembic_finish(index: int) -> void:
	var c := cauldrons[index]
	var w := alembic_weights(c.table_kind())
	var result: Variant = Rng.pick_weighted(STREAM, w.keys(), w.values())
	c.result = StringName(str(result)) if result != null else DB.ALEMBIC_SOULS
	c.ready = true
	alembic_results[String(c.result)] = int(alembic_results.get(String(c.result), 0)) + 1
	EventBus.emit(&"alembic_ready", {
		"cauldron": index, "survivor": c.survivor.id, "kind": String(c.survivor.kind), "result": String(c.result),
	})


func can_collect(index: int) -> Dictionary:
	if index < 0 or index >= cauldrons.size() or not cauldrons[index].occupied():
		return _no(WHY_EMPTY)
	if not cauldrons[index].ready:
		return _no(WHY_NOT_READY)
	return _ok()


## Odbior: Dusze × alembic_souls_mult wyceny (souls_x3) albo +1 krysztal do zapasu (zrodlo alembic).
func collect(index: int) -> Dictionary:
	var c := cauldrons[index]
	var souls := 0
	var crystal := ""
	if c.result == DB.ALEMBIC_SOULS:
		souls = AlembicChambers.souls_yield(c.survivor)
		Run.earn(&"souls", souls, SOURCE_ALEMBIC)
	else:
		crystal = String(c.result)
		Run.add_crystal(c.result, 1, SOURCE_ALEMBIC)
	var p := {"cauldron": index, "kind": String(c.survivor.kind), "result": String(c.result), "souls": souls,
		"crystal": crystal}
	c.clear()
	EventBus.emit(&"alembic_collected", p)
	return p


# --- stan ---------------------------------------------------------------------------------------------------------

func threshold_rare() -> int:
	return threshold.filter(func(s: SurvivorInst) -> bool: return s.rare()).size()


## Pola podsumowania (API.md §4.5 M6).
func settle(summary: Dictionary) -> void:
	summary["survivor_choices"] = choices.duplicate()
	summary["choir_income_total"] = choir_income_total
	summary["choir_max_members"] = choir_max_members
	summary["alembic_results"] = alembic_results.duplicate()
	summary["choir_hymn_uses"] = hymn_uses
	summary["choir_hymn_sand_s"] = DB.balance.ticks_to_s(hymn_sand_ticks)
	if marked_choir_on():
		summary["marked_choir_years"] = marked_choir_years


## Dokad trafi Ocalony po uplywie czasu karty (Q-128) – ta sama regula co _timeout(): rzadki → Prog,
## wolne miejsce w Chorze → Chor, wolny kociol → Alembik, inaczej Prog. Na Progu: threshold (czeka na decyzje).
func route(s: SurvivorInst) -> StringName:
	if s.state != AT_CARD or s.rare():
		return AT_THRESHOLD
	if _can_join_choir(s):
		return AT_CHOIR
	if free_cauldron() >= 0:
		return AT_ALEMBIC
	return AT_THRESHOLD


func _pending_json(s: SurvivorInst) -> Dictionary:
	var d := s.to_json()
	d["route"] = String(route(s))
	return d


## Dochod jednego czlonka Choru za wyplate (Q-128): baza rodzaju × stat choir_income_mult, bez zaokraglenia
## (zaokraglenie w dol do resolve.round_to dotyczy sumy – income()).
func member_income(kind: StringName) -> float:
	var key := "survivors.choir_income_innocent" if kind == KIND_INNOCENT else "survivors.choir_income"
	var mult := effects.stat(&"choir_income_mult") if effects != null else 1.0
	return float(DB.balance.get_value(key, 0)) * mult * network_mult()


func _member_json(s: SurvivorInst) -> Dictionary:
	var d := s.to_json()
	d["income"] = member_income(s.kind)
	return d


func survivors_json() -> Dictionary:
	return {
		"cards": cards.map(_pending_json),
		"threshold": threshold.map(_pending_json),
		"threshold_count": threshold.size(), "threshold_rare": threshold_rare(), "total": survivors_total,
		"choices": choices.duplicate(),
	}


## Chor (snapshot run.choir) – pola M2 (choir_count, choir_slots, income, next_payment_s, survivors_total) zostaja.
func to_json() -> Dictionary:
	return {
		"members": choir.map(_member_json),
		"special_member": special_member.to_json() if special_member != null else {},
		"seats": seats(), "seats_start": int(DB.balance.get_value("survivors.choir_slots_start", 0)),
		"seats_max": int(DB.balance.get_value("survivors.choir_slots_max", 0)), "seats_bought": seats_bought,
		"special_seats": special_seats(), "count": choir.size(),
		"innocents": choir.filter(func(s: SurvivorInst) -> bool: return s.kind == KIND_INNOCENT).size(),
		"income": income(), "income_per_member": member_income(KIND_COMMON),
		"hymn_sand_s": effects.stat(&"choir_join_sand_s"), "hymn_uses": hymn_uses,
		"hymn_uses_max": roundi(effects.stat(&"choir_join_sand_uses")),
		"income_per_innocent": member_income(KIND_INNOCENT),
		"income_mult": effects.stat(&"choir_income_mult") if effects != null else 1.0,
		"network_mult": network_mult(),
		"every_s": float(DB.balance.get_value("survivors.choir_every_s", 0.0)), "next_payment_s": next_payment_s(),
		"next_seat_cost": next_seat_cost(), "choir_count": choir.size(), "choir_slots": seats(),
		"survivors_total": survivors_total, "choir_enabled": choir_enabled,
	}


func alembic_json() -> Dictionary:
	var cs: Array = []
	for i in cauldrons.size():
		var c := cauldrons[i]
		var d := {
			"index": i, "state": String(c.state()), "survivor": c.survivor.to_json() if c.survivor != null else {},
			"kind": String(c.table_kind()),
			"left_s": DB.balance.ticks_to_s(maxi(0, c.left_ticks)) if c.occupied() else 0.0,
			"total_s": DB.balance.ticks_to_s(c.total_ticks) if c.occupied() else 0.0,
			"progress": 1.0 - float(c.left_ticks) / float(c.total_ticks) if c.occupied() and c.total_ticks > 0
				else 0.0,
		}
		if c.ready:
			d["result"] = String(c.result)
		cs.append(d)
	var tables := {}
	for k in DB.ALEMBIC_KINDS:
		tables[String(k)] = alembic_weights(k)
	return {
		"cauldrons": cs, "count": cauldrons.size(), "max": cauldrons_max(), "next_cost": next_cauldron_cost(),
		"time_s": DB.balance.ticks_to_s(alembic_ticks()),
		"souls_mult": float(DB.balance.get_value("survivors.alembic_souls_mult", 1)), "tables": tables,
		"chambers": AlembicChambers.chambers_json(self), "candidates": AlembicChambers.candidates_json(self),
	}


func _listen(event: StringName, c: Callable) -> void:
	EventBus.connect(event, c)
	_connections.append({"signal": event, "callable": c})


static func _ok() -> Dictionary:
	return {"ok": true, "why": &""}


static func _no(why: StringName) -> Dictionary:
	return {"ok": false, "why": why}
