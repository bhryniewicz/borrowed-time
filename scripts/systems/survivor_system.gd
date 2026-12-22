# Ocaleni, Alembik i Prog (M6 – P1, P3, P7, D10, K1). Ocalony z Maszyny (ResolveSystem.on_survivor) staje przy niej
# jako karta (SurvivorInst state card) z timerem: zwykly survivors.decide_s (15 s) → wolny kociol Alembiku → Prog;
# rzadki (Niewinny, Szczegolny) survivors.decide_rare_s (30 s) → Prog (decyzja zawsze gracza). Karta nie blokuje
# Maszyny. Decyzje (akcje survivor_* – te same na karcie i na Progu): Alembik (pierwszy wolny kociol), rekrutacja
# (HelperSystem). Chor usuniety na stale 21.12.2026 (decyzja autora).
# Alembik: kotly alembic_cauldrons_start + kupione (alembic_cauldron_costs); saczenie alembic_time_s × stat
# alembic_time_mult; na koncu wynik z tabeli rodzaju (DB.alembic_weights, strumien Rng "alembic"), kociol READY
# czeka na alembic_collect: souls_x3 → Dusze × alembic_souls_mult wyceny z chwili ocalenia, inaczej +1 krysztal.
# M10: CRUCIBLE (stat crystal_find_mult) przesuwa tabele (alembic_weights), ALEMBIC TIME – alembic_time_mult.
# Smierc: karty, Prog i kotly przepadaja (nowe zycie = nowy system).
# Specyfikacja: docs/mechaniki/06_ocaleni_chor_alembik.md, API.md §2.1/§3/§4.1. Instancja: Run.survivors.
class_name SurvivorSystem
extends RefCounted

const KIND_COMMON: StringName = &"common"
const KIND_INNOCENT: StringName = &"innocent"
const KIND_SPECIAL: StringName = &"special"
const AT_CARD: StringName = &"card"
const AT_THRESHOLD: StringName = &"threshold"
const AT_ALEMBIC: StringName = &"alembic"
## Ocalony z automatu 3×3 (spawn_external) – stan tylko na czas decyzji w tym samym wywolaniu.
const AT_REELS: StringName = &"reels"
const RECRUITED: StringName = &"recruited"
const CHOICE_ALEMBIC: StringName = &"alembic"
const CHOICE_RECRUIT: StringName = &"recruit"
const STREAM: StringName = &"alembic"
const SOURCE_ALEMBIC: StringName = &"alembic"
const REASON_RARE: StringName = &"rare_timeout"
const REASON_FULL: StringName = &"full"
const REASON_MACHINE_GONE: StringName = &"machine_gone"
const WHY_NO_CAULDRON: StringName = &"no_cauldron"
const WHY_CANT_RECRUIT: StringName = &"cant_recruit"
const WHY_MAX_CAULDRONS: StringName = &"max_cauldrons"
const WHY_NO_SOULS: StringName = &"no_souls"
const WHY_EMPTY: StringName = &"empty"
const WHY_NOT_READY: StringName = &"not_ready"
const CAULDRON_EMPTY: StringName = &"empty"
const CAULDRON_WORKING: StringName = &"working"
const CAULDRON_READY: StringName = &"ready"
const CHOICE_KEYS: Array[String] = ["alembic", "recruit", "auto_alembic", "threshold"]


## Ocalony (karta przy Maszynie, Prog, kociol).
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
	var marked: bool = false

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
var cauldrons: Array[Cauldron] = []
var cauldrons_bought: int = 0
var survivors_total: int = 0
## Liczniki do metryk (podsumowanie): wybory, wyniki Alembiku.
var choices: Dictionary = {}
var alembic_results: Dictionary = {}
var _connections: Array[Dictionary] = []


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
	})
	return s


## Ocalony spoza Maszyny (automat 3×3 – linia ocalonych, ReelSystem.pick_survivor): zwykly, bez ofiary i Maszyny,
## stan AT_REELS, wpiety na liste kart tylko na czas decyzji (pending() go widzi – decide() / HelperSystem.recruit()
## kieruja go istniejaca sciezka w tym samym wywolaniu). auto_route = od razu domyslna trasa karty zwyklej (wolny
## kociol → Prog; s.state = miejsce). Bez survivor_appeared (to nie lup Maszyny – cele schematow i karta przy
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
	if free_cauldron() >= 0:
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


func pending_all() -> Array[SurvivorInst]:
	var out: Array[SurvivorInst] = []
	out.append_array(cards)
	out.append_array(threshold)
	return out


func can_alembic(_s: SurvivorInst) -> Dictionary:
	return _ok() if free_cauldron() >= 0 else _no(WHY_NO_CAULDRON)


## Decyzja gracza (akcja survivor_alembic; alembic_insert – chamber >= 0) – sprawdz can_* wczesniej.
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
		CHOICE_ALEMBIC:
			_put_alembic(s, chamber if chamber >= 0 else free_cauldron())
	return {"survivor": s.id, "choice": String(choice)}


## Rekrutacja z karty / Progu / automatu: Ocalony znika ze swojego miejsca (koszt i pomocnik – HelperSystem.recruit).
## from = card/threshold/reels. Zwraca Ocalonego (null = brak).
func take_for_recruit(id: int, helper_class: StringName) -> SurvivorInst:
	var s := pending(id)
	if s == null:
		return null
	var from := s.state
	var waited := DB.balance.ticks_to_s(Run.life_time_ticks - s.since_tick)
	cards.erase(s)
	threshold.erase(s)
	s.state = RECRUITED
	choices["recruit"] = int(choices["recruit"]) + 1
	EventBus.emit(&"survivor_decided", {
		"survivor": s.id, "choice": String(CHOICE_RECRUIT), "class": String(helper_class), "from": String(from),
		"kind": String(s.kind), "waited_s": waited,
	})
	return s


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
	summary["alembic_results"] = alembic_results.duplicate()


## Dokad trafi Ocalony po uplywie czasu karty (Q-128) – ta sama regula co _timeout(): rzadki → Prog,
## wolny kociol → Alembik, inaczej Prog. Na Progu: threshold (czeka na decyzje).
func route(s: SurvivorInst) -> StringName:
	if s.state != AT_CARD or s.rare():
		return AT_THRESHOLD
	if free_cauldron() >= 0:
		return AT_ALEMBIC
	return AT_THRESHOLD


func _pending_json(s: SurvivorInst) -> Dictionary:
	var d := s.to_json()
	d["route"] = String(route(s))
	return d


func survivors_json() -> Dictionary:
	return {
		"cards": cards.map(_pending_json),
		"threshold": threshold.map(_pending_json),
		"threshold_count": threshold.size(), "threshold_rare": threshold_rare(), "total": survivors_total,
		"choices": choices.duplicate(),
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
