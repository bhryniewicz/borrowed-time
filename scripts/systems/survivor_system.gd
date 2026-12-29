# Ocaleni i Alembik (M6 – P3, P7). Od 22.12.2026 (decyzja autora) Ocalony pochodzi TYLKO z automatu 3×3: linia
# ocalonych -> wybor reels_survivor_pick (ReelSystem.pick_survivor): Alembik (brew), monety albo Dusze (cash; decyzja
# autora 29.12.2026); Kat / Spowiednik (HelperSystem.recruit) czekaja poza lista reels.survivor.targets.
# Karta przy Maszynie, timer decyzji i Prog usuniete.
# Alembik: kotly alembic_cauldrons_start + kupione (alembic_cauldron_costs); saczenie alembic_time_s × stat
# alembic_time_mult; na koncu wynik z tabeli rodzaju (DB.alembic_weights, strumien Rng "alembic"), kociol READY
# czeka na alembic_collect: zawsze +1 krysztal (decyzja autora 24.12.2026 – destylacja nie daje Dusz; wynik souls_x3
# zostaje tylko w gotowym kotle ze starego zapisu i jest wyplacany jak dawniej).
# Gotowe naczynie mozna tez destylowac dalej (alembic_distill, hazard o calosc) – AlembicDistill.
# M10: CRUCIBLE (stat crystal_find_mult) przesuwa tabele (alembic_weights), ALEMBIC TIME – alembic_time_mult.
# Smierc: kotly przepadaja (nowe zycie = nowy system). Instancja: Run.survivors.
class_name SurvivorSystem
extends RefCounted

const KIND_COMMON: StringName = &"common"
const AT_ALEMBIC: StringName = &"alembic"
## Ocalony z automatu 3×3 – przed skierowaniem.
const AT_REELS: StringName = &"reels"
const RECRUITED: StringName = &"recruited"
## Ocalony wymieniony na walute.
const CASHED: StringName = &"cashed"
const CHOICE_ALEMBIC: StringName = &"alembic"
const CHOICE_RECRUIT: StringName = &"recruit"
const STREAM: StringName = &"alembic"
const SOURCE_ALEMBIC: StringName = &"alembic"
## Zrodlo currency_changed wyplaty za Ocalonego.
const SOURCE_CASH: StringName = &"reels_survivor"
const WHY_NO_CAULDRON: StringName = &"no_cauldron"
const WHY_MAX_CAULDRONS: StringName = &"max_cauldrons"
const WHY_NO_SOULS: StringName = &"no_souls"
const WHY_EMPTY: StringName = &"empty"
const WHY_NOT_READY: StringName = &"not_ready"
const CAULDRON_EMPTY: StringName = &"empty"
const CAULDRON_WORKING: StringName = &"working"
const CAULDRON_READY: StringName = &"ready"
const CHOICE_KEYS: Array[String] = ["alembic", "coins", "souls", "recruit"]


## Ocalony (z automatu, w kotle).
class SurvivorInst:
	extends RefCounted
	var id: int = 0
	## Rodzaj tabeli Alembiku.
	var kind: StringName = &"common"
	## Wycena Dusz z chwili ocalenia (Alembik: Dusze × alembic_souls_mult).
	var souls_value: int = 0
	var state: StringName = &"reels"
	var appeared_tick: int = 0

	func to_json() -> Dictionary:
		return {
			"id": id, "kind": String(kind), "souls_value": souls_value, "state": String(state),
			"appeared_s": DB.balance.ticks_to_s(appeared_tick),
		}


## Kociol Alembiku (= komora; 17.12.2026 – 3 komory, wybor komory: AlembicChambers).
class Cauldron:
	extends RefCounted
	var survivor: SurvivorInst = null
	var left_ticks: int = 0
	var total_ticks: int = 0
	var result: StringName = &""
	var ready: bool = false
	## Sztuk krysztalu `result` w gotowym naczyniu.
	var amount: int = 1
	## Udane destylacje w tym naczyniu (= numer nastepnej proby liczac od 0).
	var level: int = 0
	## Co da nastepna udana destylacja (wylosowane z gory; "" = nie da sie destylowac).
	var next_result: StringName = &""

	func occupied() -> bool:
		return survivor != null

	## Rodzaj tabeli Alembiku (rodzaj Ocalonego); "" = pusty.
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
		amount = 1
		level = 0
		next_result = &""


var effects: EffectSystem
var next_id: int = 1
var cauldrons: Array[Cauldron] = []
var cauldrons_bought: int = 0
var survivors_total: int = 0
## Liczniki do metryk (podsumowanie): wybory, wyniki Alembiku.
var choices: Dictionary = {}
var alembic_results: Dictionary = {}
var distill_stats: Dictionary = {"tries": 0, "wins": 0, "lost": 0}


func _init(effect_system: EffectSystem = null) -> void:
	effects = effect_system
	for k in CHOICE_KEYS:
		choices[k] = 0


func runs_in_pause() -> bool:
	return false


func dispose() -> void:
	pass


## Po wczytaniu zapisu (SaveCodec): gotowe naczynie bez nastepnego krysztalu albo z gorszym (stary zapis) losuje go.
func after_load() -> void:
	for c in cauldrons:
		if c.ready and not AlembicDistill.has_valid_next(c):
			AlembicDistill.roll_next(c)


## Start zycia (Run.start_floor): kotly startowe.
func start_life() -> void:
	cauldrons.clear()
	for i in int(DB.balance.get_value("survivors.alembic_cauldrons_start", 0)):
		cauldrons.append(Cauldron.new())


func tick(_ticks: int = 1) -> void:
	for i in cauldrons.size():
		var c := cauldrons[i]
		if not c.occupied() or c.ready:
			continue
		c.left_ticks -= 1
		if c.left_ticks <= 0:
			_alembic_finish(i)


# --- Ocalony z automatu -------------------------------------------------------------------------------------------

## Nowy Ocalony z linii automatu -> survivor_appeared (hooki efektow, metryki). Dalej brew(), cash() albo recruited().
func spawn(souls_value: int) -> SurvivorInst:
	survivors_total += 1
	var s := SurvivorInst.new()
	s.id = next_id
	next_id += 1
	s.kind = KIND_COMMON
	s.souls_value = maxi(0, souls_value)
	s.state = AT_REELS
	s.appeared_tick = Run.life_time_ticks
	EventBus.emit(&"survivor_appeared", {
		"survivor": s.id, "machine": -1, "kind": String(s.kind), "souls_value": s.souls_value, "from": String(AT_REELS),
	})
	return s


func can_alembic() -> Dictionary:
	return _ok() if free_cauldron() >= 0 else _no(WHY_NO_CAULDRON)


## Ocalony do pierwszego wolnego kotla (sprawdz can_alembic) -> survivor_decided, alembic_started, alembic_inserted.
func brew(s: SurvivorInst) -> int:
	var index := free_cauldron()
	_decided(s, CHOICE_ALEMBIC, &"")
	_put_alembic(s, index)
	return index


## Ocalony zostaje pomocnikiem (pomocnika dodaje HelperSystem.recruit).
func recruited(s: SurvivorInst, helper_class: StringName) -> void:
	s.state = RECRUITED
	_decided(s, CHOICE_RECRUIT, helper_class)


## Ocalony wymieniony od razu na stala kwote waluty (monety albo Dusze; choice = cel akcji).
func cash(s: SurvivorInst, choice: StringName, currency: StringName, amount: int) -> void:
	s.state = CASHED
	_decided(s, choice, &"")
	Run.earn(currency, amount, SOURCE_CASH)


func _decided(s: SurvivorInst, choice: StringName, helper_class: StringName) -> void:
	choices[String(choice)] = int(choices.get(String(choice), 0)) + 1
	EventBus.emit(&"survivor_decided", {
		"survivor": s.id, "choice": String(choice), "class": String(helper_class), "from": String(AT_REELS),
		"kind": String(s.kind),
	})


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


func free_cauldrons() -> int:
	return cauldrons.filter(func(c: Cauldron) -> bool: return not c.occupied()).size()


func alembic_ticks() -> int:
	var m := effects.stat(&"alembic_time_mult") if effects != null else 1.0
	return maxi(1, DB.balance.s_to_ticks(float(DB.balance.get_value("survivors.alembic_time_s", 0.0)) * m))


func _put_alembic(s: SurvivorInst, index: int) -> void:
	if index < 0 or index >= cauldrons.size():
		push_error("SurvivorSystem._put_alembic: brak kotla %d" % index)
		return
	var c := cauldrons[index]
	s.state = AT_ALEMBIC
	c.clear()
	c.survivor = s
	c.total_ticks = alembic_ticks()
	c.left_ticks = c.total_ticks
	c.ready = false
	c.result = &""
	EventBus.emit(&"alembic_started", {
		"cauldron": index, "survivor": s.id, "kind": String(s.kind), "time_s": DB.balance.ticks_to_s(c.total_ticks),
	})
	AlembicChambers.emit_inserted(index, c, String(AT_REELS))


## Tabela Alembiku rodzaju po statach (M10 CRUCIBLE): stopnie = crystal_find_mult − 1; kazdy przesuwa
## survivors.crystal_find_shift_pts pkt wagi z souls_x3 po rowno na survivors.crystal_find_targets (obecne w tabeli).
## Tabela bez souls_x3 (od 24.12.2026 kazda) – bez zmian, stat bez skutku.
## Kolejnosc kluczy zostaje (determinizm pick_weighted).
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
	if result == null:  # same zerowe wagi (tylko --override): pierwszy krysztal, nigdy Dusze
		result = w.keys()[0] if not w.is_empty() else DB.all(&"crystals")[0].get(&"id")
	c.result = StringName(str(result))
	c.ready = true
	AlembicDistill.roll_next(c)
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


## Odbior: krysztal (amount sztuk; 1 bez destylacji) do zapasu (zrodlo alembic); souls_x3 (stary zapis) – Dusze ×
## alembic_souls_mult wyceny. auto = bez decyzji gracza (najlepszy krysztal z destylacji).
func collect(index: int, auto: bool = false) -> Dictionary:
	var c := cauldrons[index]
	var souls := 0
	var crystal := ""
	if c.result == DB.ALEMBIC_SOULS:
		souls = AlembicChambers.souls_yield(c.survivor)
		Run.earn(&"souls", souls, SOURCE_ALEMBIC)
	else:
		crystal = String(c.result)
		Run.add_crystal(c.result, c.amount, SOURCE_ALEMBIC)
	var p := {"cauldron": index, "kind": String(c.survivor.kind), "result": String(c.result), "souls": souls,
		"crystal": crystal, "amount": c.amount, "level": c.level, "auto": auto}
	c.clear()
	EventBus.emit(&"alembic_collected", p)
	return p


# --- stan ---------------------------------------------------------------------------------------------------------

## Pola podsumowania (API.md §4.5 M6).
func settle(summary: Dictionary) -> void:
	summary["survivor_choices"] = choices.duplicate()
	summary["alembic_results"] = alembic_results.duplicate()
	summary["alembic_distill"] = distill_stats.duplicate()


func survivors_json() -> Dictionary:
	return {
		"total": survivors_total, "choices": choices.duplicate(),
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
		"chambers": AlembicChambers.chambers_json(self),
	}


static func _ok() -> Dictionary:
	return {"ok": true, "why": &""}


static func _no(why: StringName) -> Dictionary:
	return {"ok": false, "why": why}
