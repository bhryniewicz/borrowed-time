# Lada Demona (M4, Z6, C6, M8): pozycje z data/counter_items.json, ceny z formul w danych (sciezki balance.json →
# counter), zakupy na zycie, oferta krysztalow odnawiana co counter.restock_s czasu zycia (stoi w pauzie) albo platnym
# resetem (reset_offer, akcja counter_reset). Polka (22.12.2026, decyzja autora): towary z puli counter_items.json,
# losowane strumieniem Rng "shop" na starcie zycia i przy resecie – kupic mozna tylko z polki. Ile ich jest, zalezy od
# pietra (28.12.2026): counter.shelf_by_floor, najwyzej counter.shelf_max.
# Kazdy przystanek Sklepu na trasie ma nowa polke (new_stop, counter.new_shelf_at_stop). Czesci recznego spustu
# (battle_trigger.gd) wchodza na polke osobnym rzutem: part_chance_first, a gdy gracz ma juz jakas – part_chance_next.
# Reset (28.12.2026): jest w sklepie z szansa counter.reset_chance (rzut przy nowym sklepie) i dziala raz na pietro.
# Efekt pozycji wykonuje EffectSystem.apply_effect (zrodlo counter:<id>); pozycja z typem planned = NOT YET.
# Bez UI – ekran Lady czyta to_json() i woła
# GameAPI.decide(buy_counter).
# Instancja: Run.counter.
class_name CounterSystem
extends RefCounted

const SOURCE_PREFIX := "counter:"
const TARGET_MACHINE: StringName = &"machine"
const SOURCE_RESET: StringName = &"counter_reset"
const STREAM: StringName = &"shop"
const MODE_PERCENT: StringName = &"percent_of_blood"
const MODE_FIXED: StringName = &"fixed"
const MODE_GROWTH: StringName = &"growth"
## Z08 (D220): cena = koszt nastepnego poziomu sciezki Zsypu (data/chute_upgrades.json; -1 = max -> limit).
const MODE_CHUTE_LEVEL: StringName = &"chute_level"
## Powody why_disabled (kolejnosc sprawdzania jak tu).
const WHY_UNKNOWN: StringName = &"unknown"
## Towar z puli, ktorego nie ma teraz na polce.
const WHY_NOT_ON_SHELF: StringName = &"not_on_shelf"
const WHY_NOT_YET: StringName = &"not_yet"
const WHY_LOCKED: StringName = &"locked"
const WHY_LIMIT: StringName = &"limit"
const WHY_SOLD_OUT: StringName = &"sold_out"
const WHY_NO_TARGET: StringName = &"no_target"
const WHY_NO_CURRENCY: StringName = &"no_currency"
## Efekty i staty, ktore daja czas (petla pietra wycina takie towary z puli).
const TIME_EFFECTS: Array[String] = ["add_sand_instant", "stop_sand_timed"]
const TIME_STATS: Array[String] = ["sand_rate_mult", "quiet_sand_pct"]
## Reset sklepu: krysztaly pelne i w puli nie ma nic spoza polki.
const WHY_NOTHING_TO_RESET: StringName = &"nothing_to_reset"
const WHY_NO_RESET_HERE: StringName = &"no_reset_here"
const WHY_RESET_USED: StringName = &"reset_used"
## Stan resetu (snapshot counter.reset_state): jest, nie ma go w tym sklepie, zuzyty na tym pietrze.
const RESET_AVAILABLE := "available"
const RESET_NONE := "none"
const RESET_USED := "used"
## Pola efektu z liczbami (moga byc sciezkami balance.json).
const NUMERIC_FIELDS: Array[String] = ["value", "duration_s", "count"]

var effects: EffectSystem
## Zakupy w zyciu: id pozycji -> liczba.
var uses: Dictionary = {}
## Towary na polce (id, w kolejnosci counter_items.json).
var shelf: Array[StringName] = []
## Oferta krysztalow: id krysztalu -> sztuki.
var offer: Dictionary = {}
var restock_left_ticks: int = 0
var restocks: int = 0
## Platne resety w zyciu (cena rosnie: counter.reset_growth^resets).
var resets: int = 0
## Ten sklep ma reset (rzut counter.reset_chance przy nowym sklepie).
var reset_here: bool = false
## Pietro ostatniego resetu (0 = jeszcze zadnego).
var reset_floor: int = 0
## Wydane na Ladzie w zyciu: waluta -> suma (metryka counter_spend_by_item: zdarzenia counter_bought).
var spent: Dictionary = {}
## Piasek kupiony na Ladzie (Upust) w tickach – metryka sand_bought_s.
var sand_bought_ticks: int = 0


func _init(effect_system: EffectSystem) -> void:
	effects = effect_system


func runs_in_pause() -> bool:
	return false


func dispose() -> void:
	pass


## Start zycia: zakupy 0, pelna oferta, licznik odnowienia od nowa.
func start_life() -> void:
	uses = {}
	spent = {}
	sand_bought_ticks = 0
	restocks = 0
	resets = 0
	reset_floor = 0
	offer = offer_max()
	restock_left_ticks = _restock_ticks()
	_open_shop()


## Towary z puli, ktore da sie wystawic (efekt gotowy, odblokowane, bez wyczerpanego limitu zyciowego).
func pool() -> Array[StringName]:
	var out: Array[StringName] = []
	for it: Variant in DB.counter_items:
		var id := StringName(str((it as Dictionary).get("id", "")))
		if not [WHY_NOT_YET, WHY_LOCKED, WHY_LIMIT].has(_item_block(id)):
			out.append(id)
	return out


## Czesc recznego spustu – na polke wchodzi osobnym rzutem (part_chance), nie w kolejnosci losowania.
static func is_part(id: StringName) -> bool:
	var effect: Dictionary = DB.counter_item(id).get("effect", {})
	return str(effect.get("type", "")) == String(BattleReelSystem.BattleTrigger.EFFECT)


## Szansa brakujacej czesci na nowej polce: rosnie, gdy gracz ma juz jakas czesc.
static func part_chance() -> float:
	var key := "part_chance_first" if BattleReelSystem.BattleTrigger.owned().is_empty() else "part_chance_next"
	return clampf(float(DB.balance.get_value("counter." + key, 1.0)), 0.0, 1.0)


## Pietro Sklepu od 1 (start zycia losuje polke, zanim petla pietra wejdzie na pierwsze).
static func floor_no() -> int:
	return maxi(1, Run.phase.depth) if Run.phase != null else 1


## Ile towarow lezy na polce na tym pietrze; glebiej niz tabela = jej ostatnia liczba.
static func shelf_size() -> int:
	var table: Array = DB.balance.get_value("counter.shelf_by_floor", [])
	return maxi(0, int(table[mini(floor_no(), table.size()) - 1])) if not table.is_empty() else 0


## Bledy polki i resetu w balance.json (DB.validate).
static func validate() -> Array[String]:
	var out: Array[String] = []
	var table: Variant = DB.balance.get_value("counter.shelf_by_floor", [])
	var top := int(DB.balance.get_value("counter.shelf_max", 0))
	if not table is Array or (table as Array).is_empty() \
			or (table as Array).any(func(n: Variant) -> bool: return int(n) < 1 or int(n) > top):
		out.append("balance.json counter.shelf_by_floor: liczby od 1 do shelf_max (%d)" % top)
	for key: String in ["reset_chance", "part_chance_first", "part_chance_next"]:
		var p := float(DB.balance.get_value("counter." + key, -1.0))
		if p < 0.0 or p > 1.0:
			out.append("balance.json counter.%s: 0–1" % key)
	return out


## Nowy sklep: polka i rzut, czy ma reset.
func _open_shop() -> void:
	_draw_shelf()
	reset_here = Rng.roll(STREAM, clampf(float(DB.balance.get_value("counter.reset_chance", 0.0)), 0.0, 1.0))


## Losuje polke: czesci spustu wg part_chance, potem towary spoza obecnej, potem – gdy brakuje do shelf_size() – obecne.
func _draw_shelf() -> void:
	var fresh: Array[StringName] = []
	var rest: Array[StringName] = []
	var parts: Array[StringName] = []
	for id in pool():
		if is_part(id):
			if Rng.roll(STREAM, part_chance()):
				parts.append(id)
			continue
		(rest if shelf.has(id) else fresh).append(id)
	Rng.shuffle(STREAM, fresh)
	Rng.shuffle(STREAM, rest)
	var picked := (parts + fresh + rest).slice(0, shelf_size())
	shelf.clear()
	for it: Variant in shelf_order(picked):
		shelf.append(StringName(str((it as Dictionary)["id"])))


## Przystanek Sklepu na trasie = inny sklep: nowa polka i nowy rzut na reset (zapas krysztalow i cena resetu
## bez zmian) -> counter_restocked z polem items.
func new_stop() -> void:
	if not bool(DB.balance.get_value("counter.new_shelf_at_stop", false)):
		return
	_open_shop()
	EventBus.emit(&"counter_restocked", {"offer": offer.duplicate(), "restocks": restocks,
		"items": shelf.map(func(id: StringName) -> String: return String(id))})


## Brakujace czesci spustu i ich szansa na nastepnej polce: [{id, name_key, chance}].
func part_chances() -> Array:
	var out: Array = []
	for id in pool():
		if is_part(id):
			out.append({"id": String(id), "name_key": str(DB.counter_item(id).get("name_key", "")),
				"chance": part_chance()})
	return out


## Definicje towarow o podanych id w kolejnosci counter_items.json.
static func shelf_order(ids: Array) -> Array:
	return DB.counter_items.filter(func(it: Dictionary) -> bool: return ids.has(StringName(str(it.get("id", "")))))


## Definicje towarow na polce (akcje buy_counter, snapshot).
func shelf_items() -> Array:
	return shelf_order(shelf)


## Odnowienie oferty krysztalow (czas zycia bez pauz – na Ladzie stoi, bo Lada to pauza).
func tick(_ticks: int = 1) -> void:
	restock_left_ticks -= 1
	if restock_left_ticks > 0:
		return
	offer = offer_max()
	restocks += 1
	restock_left_ticks = _restock_ticks()
	EventBus.emit(&"counter_restocked", {"offer": offer.duplicate(), "restocks": restocks})


## Pelna oferta: {krysztal: counter.offer_<krysztal>} dla kazdej pozycji z polem offer.
func offer_max() -> Dictionary:
	var out := {}
	for it: Variant in DB.counter_items:
		var c := str((it as Dictionary).get("offer", ""))
		if c != "":
			out[c] = int(DB.balance.get_value("counter.offer_%s" % c, 0))
	return out


## Cena w walucie pozycji (int) × price_mult_all (M8 Demon Pamieta, zaokr. do resolve.round_to). -1 = brak ceny.
func price(id: StringName) -> int:
	var base := _base_price(id)
	var pm := effects.stat(&"price_mult_all") if effects != null else 1.0
	if base <= 0 or is_equal_approx(pm, 1.0):
		return base
	return ResolveSystem.round_currency(base * pm)


## Cena bez price_mult_all (-1 = koniec listy cen = limit).
func _base_price(id: StringName) -> int:
	var it := DB.counter_item(id)
	if it.is_empty():
		return -1
	var p: Dictionary = it.get("price", {})
	var n := int(uses.get(id, 0))
	var b := DB.balance
	match StringName(str(p.get("mode", ""))):
		MODE_PERCENT:
			var pct := b.resolve_num(p.get("pct")) + b.resolve_num(p.get("step_pp")) * n
			return maxi(roundi(b.resolve_num(p.get("min"))), ResolveSystem.round_currency(Run.blood * pct))
		MODE_FIXED:
			return roundi(b.resolve_num(p.get("value")))
		MODE_GROWTH:
			return ResolveSystem.round_currency(b.resolve_num(p.get("base")) * pow(b.resolve_num(p.get("mult"), 1.0), n))
		MODE_CHUTE_LEVEL:
			if Run.chute == null:
				return -1
			var nx := Run.chute.next_level(StringName(str(p.get("path", ""))))
			return int(nx.get("cost", 0)) if not nx.is_empty() else -1
	push_error("CounterSystem.price: nieznany price.mode '%s' (%s)" % [p.get("mode", ""), id])
	return -1


## Limit zakupow w zyciu: limit (liczba/sciezka balance.json; 0 = bez limitu).
func limit_of(id: StringName) -> int:
	return roundi(DB.balance.resolve_num(DB.counter_item(id).get("limit", 0)))


## Blokada towaru niezalezna od polki, celu i waluty ("" = brak): unknown / not_yet / locked / limit.
func _item_block(id: StringName) -> StringName:
	var it := DB.counter_item(id)
	if it.is_empty():
		return WHY_UNKNOWN
	var type := StringName(str((it.get("effect", {}) as Dictionary).get("type", "")))
	if not EffectSystem.is_implemented(type) or not DB.milestone_ready(it.get("milestone", "")) or _time_cut(it):
		return WHY_NOT_YET
	if bool(it.get("requires_unlock", false)) and not effects.unlocked_items.has(id):
		return WHY_LOCKED
	var lim := limit_of(id)
	if (lim > 0 and int(uses.get(id, 0)) >= lim) or price(id) < 0:
		return WHY_LIMIT
	var family := StringName(str((it.get("effect", {}) as Dictionary).get("family", "")))
	if type == &"family_unlock" and not Run.is_family_locked(family):
		return WHY_LIMIT
	if type == BattleReelSystem.BattleTrigger.EFFECT \
			and BattleReelSystem.BattleTrigger.has_part(str((it["effect"] as Dictionary).get("part", ""))):
		return WHY_LIMIT
	if type == BattleReelSystem.BattleFuel.EFFECT \
			and BattleReelSystem.BattleFuel.mode() == str((it["effect"] as Dictionary).get("fuel", "")):
		return WHY_LIMIT
	return &""


## Towar daje czas (sekundy albo wolniejszy zegar), a w petli pietra Sklep go nie sprzedaje (phase.time_sources).
func _time_cut(it: Dictionary) -> bool:
	if PhaseSystem.time_allowed(StringName(SOURCE_PREFIX + str(it.get("id", "")))):
		return false
	var effect: Dictionary = it.get("effect", {})
	return TIME_EFFECTS.has(str(effect.get("type", ""))) or TIME_STATS.has(str(effect.get("stat", "")))


## {ok, why}. check_target = false: bez sprawdzania celu (karta pozycji w UI przed wyborem Maszyny).
func can_buy(id: StringName, params: Dictionary = {}, check_target: bool = true) -> Dictionary:
	var it := DB.counter_item(id)
	if not it.is_empty() and not shelf.has(id):
		return _no(WHY_NOT_ON_SHELF)
	var block := _item_block(id)
	if block != &"":
		return _no(block)
	var p := price(id)
	var c := str(it.get("offer", ""))
	if c != "" and int(offer.get(c, 0)) <= 0:
		return _no(WHY_SOLD_OUT)
	if check_target and StringName(str(it.get("target", ""))) == TARGET_MACHINE:
		if not params.has("machine") or Run.machines == null or Run.machines.get_inst(int(params["machine"])) == null:
			return _no(WHY_NO_TARGET)
	if Run.currency_value(StringName(str(it.get("currency", "")))) < p:
		return _no(WHY_NO_CURRENCY)
	return {"ok": true, "why": &""}


## Zakup (sprawdz can_buy wczesniej): zaplata, licznik, oferta, efekt (zrodlo counter:<id>) -> counter_bought.
func buy(id: StringName, params: Dictionary = {}) -> Dictionary:
	var it := DB.counter_item(id)
	var p := price(id)
	var currency := StringName(str(it.get("currency", "")))
	var source := StringName(SOURCE_PREFIX + String(id))
	# Feedback 14.11.2026 (UPUST KRWI): stack_per_use – kazdy zakup osobnym zrodlem (counter:<id>:<n>), mody sie sumuja.
	if bool(it.get("stack_per_use", false)):
		source = StringName("%s%s:%d" % [SOURCE_PREFIX, id, int(uses.get(id, 0)) + 1])
	Run.spend(currency, p, source)
	uses[id] = int(uses.get(id, 0)) + 1
	spent[String(currency)] = int(spent.get(String(currency), 0)) + p
	var c := str(it.get("offer", ""))
	if c != "":
		offer[c] = int(offer.get(c, 0)) - 1
	var effect := resolved_effect(it, params)
	var sand_before := Run.sand_ticks
	effects.apply_effect(effect, source)
	if str(effect.get("type", "")) == "add_sand_instant":
		sand_bought_ticks += Run.sand_ticks - sand_before
	var payload := {
		"item": String(id), "section": str(it.get("section", "")), "currency": String(currency), "price": p,
		"uses": int(uses[id]), "machine": int(params.get("machine", -1)),
		"offer_left": int(offer.get(c, 0)) if c != "" else -1, "life_time_s": DB.balance.ticks_to_s(Run.life_time_ticks),
	}
	EventBus.emit(&"counter_bought", payload)
	return payload


## Towar za darmo (spotkanie gift): sam efekt, bez zaplaty, polki i licznika zakupow.
func grant(id: StringName, source: StringName) -> void:
	effects.apply_effect(resolved_effect(DB.counter_item(id)), source)


## Efekt pozycji z liczbami rozwiazanymi z balance.json, celem (machine) i zetonem (chip) – gotowy do apply_effect.
func resolved_effect(it: Dictionary, params: Dictionary = {}) -> Dictionary:
	var effect: Dictionary = (it.get("effect", {}) as Dictionary).duplicate(true)
	for k in NUMERIC_FIELDS:
		if effect.has(k):
			effect[k] = DB.balance.resolve_num(effect[k])
	if StringName(str(it.get("target", ""))) == TARGET_MACHINE:
		effect["machine"] = int(params.get("machine", -1))
	if it.has("chip"):
		effect["chip"] = (it["chip"] as Dictionary).duplicate(true)
	return effect


# --- reset sklepu (decyzje autora 21 i 28.12.2026, ROBOCZE) ----------------------------------------------------

## available | none (ten sklep nie ma resetu) | used (juz byl na tym pietrze, takze w innym sklepie).
func reset_state() -> String:
	if not reset_here:
		return RESET_NONE
	return RESET_USED if reset_floor == floor_no() else RESET_AVAILABLE


func reset_currency() -> StringName:
	return StringName(str(DB.balance.get_value("counter.reset_currency", "blood")))


## Cena resetu: do 5(reset_cost × reset_growth^resety w zyciu) × price_mult_all.
func reset_price() -> int:
	var b := DB.balance
	var p := float(b.get_value("counter.reset_cost", 0)) * pow(float(b.get_value("counter.reset_growth", 1.0)), resets)
	return ResolveSystem.round_currency(p * (effects.stat(&"price_mult_all") if effects != null else 1.0))


## {ok, why}: no_reset_here / reset_used / nothing_to_reset (krysztaly pelne, w puli nic spoza polki) / no_currency.
func can_reset() -> Dictionary:
	var state := reset_state()
	if state != RESET_AVAILABLE:
		return _no(WHY_NO_RESET_HERE if state == RESET_NONE else WHY_RESET_USED)
	if offer == offer_max() and not pool().any(func(id: StringName) -> bool: return not shelf.has(id)):
		return _no(WHY_NOTHING_TO_RESET)
	if Run.currency_value(reset_currency()) < reset_price():
		return _no(WHY_NO_CURRENCY)
	return {"ok": true, "why": &""}


## Reset (sprawdz can_reset): zaplata, nowa polka, pelna oferta krysztalow, licznik odnowienia od nowa ->
## counter_reset {.., items: [id]}. Limity i ceny zakupow w zyciu bez zmian.
func reset_offer() -> Dictionary:
	var p := reset_price()
	var cur := reset_currency()
	Run.spend(cur, p, SOURCE_RESET)
	spent[String(cur)] = int(spent.get(String(cur), 0)) + p
	resets += 1
	reset_floor = floor_no()
	offer = offer_max()
	restock_left_ticks = _restock_ticks()
	_draw_shelf()
	var payload := {"currency": String(cur), "price": p, "resets": resets, "offer": offer.duplicate(),
		"items": shelf.map(func(id: StringName) -> String: return String(id)),
		"life_time_s": DB.balance.ticks_to_s(Run.life_time_ticks)}
	EventBus.emit(&"counter_reset", payload)
	return payload


# --- stan ------------------------------------------------------------------------------------------------------

## Stan Lady dla UI i botow (API.md §4.1 counter).
func to_json() -> Dictionary:
	var items: Array = []
	for it: Variant in shelf_items():
		var d: Dictionary = it
		var id := StringName(str(d.get("id", "")))
		var can := can_buy(id, {}, false)
		var row := {
			"id": String(id), "section": str(d.get("section", "")), "currency": str(d.get("currency", "")),
			"price": price(id), "uses": int(uses.get(id, 0)), "limit": limit_of(id), "enabled": bool(can["ok"]),
			"why": String(can["why"]), "milestone": str(d.get("milestone", "")), "target": str(d.get("target", "")),
			"offer": str(d.get("offer", "")), "effect": str((d.get("effect", {}) as Dictionary).get("type", "")),
			"part": str((d.get("effect", {}) as Dictionary).get("part", "")),
			"name_key": str(d.get("name_key", "")), "desc_key": str(d.get("desc_key", "")),
			"desc_args": TextFmt.args(d.get("desc_args", {}), d) if d.get("desc_args", null) is Dictionary else {},
			"say_key": str(d.get("say_key", "")), "icon_id": str(d.get("icon_id", "")),
		}
		items.append(row)
	return {
		"items": items, "offer": offer.duplicate(), "offer_max": offer_max(),
		"restock_left_s": DB.balance.ticks_to_s(maxi(0, restock_left_ticks)),
		"restock_s": float(DB.balance.get_value("counter.restock_s", 0.0)), "restocks": restocks,
		"shelf_size": shelf_size(), "shelf_max": int(DB.balance.get_value("counter.shelf_max", 0)),
		"reset_state": reset_state(), "resets": resets,
		"reset_price": reset_price(), "reset_currency": String(reset_currency()),
		"part_chances": part_chances(),
		"spent": spent.duplicate(), "sand_bought_s": DB.balance.ticks_to_s(sand_bought_ticks),
	}


func _restock_ticks() -> int:
	return maxi(1, DB.balance.s_to_ticks(float(DB.balance.get_value("counter.restock_s", 0.0))))


static func _no(why: StringName) -> Dictionary:
	return {"ok": false, "why": why}
