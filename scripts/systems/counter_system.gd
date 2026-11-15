# Lada Demona (M4, Z6, C6, M8): pozycje z data/counter_items.json, ceny z formul w danych (sciezki balance.json →
# counter), zakupy na zycie, oferta krysztalow odnawiana co counter.restock_s czasu zycia (stoi w pauzie), Okup jako
# mnoznik tempa Klepsydry (Hourglass.push_rate_mult(&"ransom")). Efekt pozycji wykonuje EffectSystem.apply_effect
# (zrodlo counter:<id>); pozycja z typem planned = NOT YET. Bez UI – ekran Lady czyta to_json() i woła
# GameAPI.decide(buy_counter). Specyfikacja: docs/mechaniki/08_trofea_haki_zaplecze_lada.md §2.5, API.md.
# Instancja: Run.counter.
class_name CounterSystem
extends RefCounted

const SOURCE_PREFIX := "counter:"
const TARGET_MACHINE: StringName = &"machine"
## M9: Zerwanie Kajdan – params.shackle (noszone, nie Ostatnie).
const TARGET_SHACKLE: StringName = &"shackle"
const CURRENCY_YEARS: StringName = &"years"
const RATE_ID: StringName = &"ransom"
const MODE_PERCENT: StringName = &"percent_of_blood"
const MODE_LIST: StringName = &"list"
const MODE_FIXED: StringName = &"fixed"
const MODE_GROWTH: StringName = &"growth"
## Z08 (D220): cena = koszt nastepnego poziomu sciezki Zsypu (data/chute_upgrades.json; -1 = max -> limit).
const MODE_CHUTE_LEVEL: StringName = &"chute_level"
## Feedback 14.11.2026 (HARTOWANIE): cena = values[poziom wskazanej Maszyny] (params.machine; bez celu – poziom 0;
## koniec listy = limit tej Maszyny).
const MODE_MACHINE_LEVEL: StringName = &"machine_level"
## Powody why_disabled (kolejnosc sprawdzania jak tu).
const WHY_UNKNOWN: StringName = &"unknown"
const WHY_NOT_YET: StringName = &"not_yet"
const WHY_LOCKED: StringName = &"locked"
const WHY_LIMIT: StringName = &"limit"
const WHY_SOLD_OUT: StringName = &"sold_out"
const WHY_NO_TARGET: StringName = &"no_target"
const WHY_NO_CURRENCY: StringName = &"no_currency"
## M6: najem pomocnika bez wolnego miejsca (HelperSystem.can_add).
const WHY_HELPERS_FULL: StringName = &"helpers_full"
## Feedback 14.11.2026 (C): +1 SLOT przy pelnej posadzce (limit backroom.key_slot_max_spots wspolny z Kluczem).
const WHY_FLOOR_FULL: StringName = &"floor_full"
## D256 T4 Godzina na Kredyt (efekt sand_on_credit): dlug Daniny trwa / Danina wylaczona.
const WHY_DEBT_ACTIVE: StringName = &"debt_active"
const WHY_NO_TRIBUTE: StringName = &"no_tribute"
## Pola efektu z liczbami (moga byc sciezkami balance.json).
const NUMERIC_FIELDS: Array[String] = ["value", "duration_s", "count"]

var effects: EffectSystem
## Zakupy w zyciu: id pozycji -> liczba.
var uses: Dictionary = {}
## Oferta krysztalow: id krysztalu -> sztuki.
var offer: Dictionary = {}
var restock_left_ticks: int = 0
var restocks: int = 0
## Staty, ktorych zmiana przelicza tempo Okupu (Q-185).
const RANSOM_STATS: Array[StringName] = [&"ransom_cap", &"souls_to_sand_mult"]

## Stopien Okupu (0–3).
var ransom_level: int = 0
## Wydane na Ladzie w zyciu: waluta -> suma (metryka counter_spend_by_item: zdarzenia counter_bought).
var spent: Dictionary = {}
## Piasek kupiony na Ladzie (Upust) w tickach – metryka sand_bought_s.
var sand_bought_ticks: int = 0


func _init(effect_system: EffectSystem) -> void:
	effects = effect_system
	# Q-185: mnoznik Okupu odswiezany przy kazdej zmianie statow ransom_cap / souls_to_sand_mult (Kajdany, Zerwanie,
	# efekty na czas, Oko z Kaplicy) – nie tylko przy zakupie.
	EventBus.effect_added.connect(_on_effect_changed)
	EventBus.effect_removed.connect(_on_effect_changed)


func runs_in_pause() -> bool:
	return false


func dispose() -> void:
	if EventBus.effect_added.is_connected(_on_effect_changed):
		EventBus.effect_added.disconnect(_on_effect_changed)
	if EventBus.effect_removed.is_connected(_on_effect_changed):
		EventBus.effect_removed.disconnect(_on_effect_changed)


func _on_effect_changed(p: Dictionary) -> void:
	if ransom_level > 0 and RANSOM_STATS.has(StringName(str(p.get("stat", "")))):
		refresh_ransom()


## Start zycia: zakupy 0, pelna oferta, licznik odnowienia od nowa, Okup zdjety.
func start_life() -> void:
	uses = {}
	spent = {}
	sand_bought_ticks = 0
	ransom_level = 0
	restocks = 0
	offer = offer_max()
	restock_left_ticks = _restock_ticks()
	Hourglass.pop_rate_mult(RATE_ID)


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
## M9: ceny w latach × Krag years_price_mult (VI: ×1.25), zaokr. w gore do calych lat; price_mult_all ich nie dotyczy
## (ROBOCZE – Lichwa mnozy waluty, nie lata).
## params.machine – cena pozycji z celem Maszyna (machine_level). Z11: najem pomocnika za 0, gdy zostal darmowy
## (HelperSystem.free_hires_left – stat hire_free_first).
func price(id: StringName, params: Dictionary = {}) -> int:
	if _is_free_hire(id):
		return 0
	var base := _base_price(id, params)
	if base > 0 and StringName(str(DB.counter_item(id).get("currency", ""))) == CURRENCY_YEARS:
		return ceili(base * float(Run.circle_def().get("years_price_mult", 1.0)) - ResolveSystem.EPS)
	var pm := effects.stat(&"price_mult_all") if effects != null else 1.0
	if base <= 0 or is_equal_approx(pm, 1.0):
		return base
	return ResolveSystem.round_currency(base * pm)


func _is_free_hire(id: StringName) -> bool:
	var it := DB.counter_item(id)
	return str((it.get("effect", {}) as Dictionary).get("type", "")) == "hire_helper" and Run.helpers != null \
		and Run.helpers.free_hires_left() > 0


## Cena bez price_mult_all (-1 = koniec listy cen = limit).
func _base_price(id: StringName, params: Dictionary = {}) -> int:
	var it := DB.counter_item(id)
	if it.is_empty():
		return -1
	var p: Dictionary = it.get("price", {})
	var n := uses_count(id)
	var b := DB.balance
	match StringName(str(p.get("mode", ""))):
		MODE_PERCENT:
			var pct := b.resolve_num(p.get("pct")) + b.resolve_num(p.get("step_pp")) * n
			return maxi(roundi(b.resolve_num(p.get("min"))), ResolveSystem.round_currency(Run.blood * pct))
		MODE_LIST:
			var values: Variant = b.resolve(p.get("values"), [])
			return int(values[n]) if values is Array and n < (values as Array).size() else -1
		MODE_FIXED:
			return roundi(b.resolve_num(p.get("value")))
		MODE_GROWTH:
			return ResolveSystem.round_currency(b.resolve_num(p.get("base")) * pow(b.resolve_num(p.get("mult"), 1.0), n))
		MODE_CHUTE_LEVEL:
			if Run.chute == null:
				return -1
			var nx := Run.chute.next_level(StringName(str(p.get("path", ""))))
			return int(nx.get("cost", 0)) if not nx.is_empty() else -1
		MODE_MACHINE_LEVEL:
			var lv := 0
			if Run.machines != null and params.has("machine"):
				var mi := Run.machines.get_inst(int(params["machine"]))
				lv = mi.temper if mi != null else 0
			var vals: Variant = b.resolve(p.get("values"), [])
			return int(vals[lv]) if vals is Array and lv < (vals as Array).size() else -1
	push_error("CounterSystem.price: nieznany price.mode '%s' (%s)" % [p.get("mode", ""), id])
	return -1


## Zakupy liczone do ceny: pozycja albo (M6, uses_group + helpers.hire_counter_shared) suma zakupow grupy
## (najem Kata i Spowiednika – licznik wspolny, ROBOCZE).
func uses_count(id: StringName) -> int:
	var group := str(DB.counter_item(id).get("uses_group", ""))
	if group == "" or not bool(DB.balance.get_value("helpers.hire_counter_shared", false)):
		return int(uses.get(id, 0))
	var n := 0
	for it: Variant in DB.counter_items:
		if str((it as Dictionary).get("uses_group", "")) == group:
			n += int(uses.get(StringName(str((it as Dictionary).get("id", ""))), 0))
	return n


## Limit zakupow w zyciu: limit (liczba/sciezka) albo M9 limit_stat (wartosc statu – Ostatnia Szansa: last_chance_uses).
func limit_of(id: StringName) -> int:
	var it := DB.counter_item(id)
	var ls := str(it.get("limit_stat", ""))
	if ls != "" and effects != null:
		return roundi(effects.stat(StringName(ls)))
	return roundi(DB.balance.resolve_num(it.get("limit", 0)))


## {ok, why}. check_target = false: bez sprawdzania celu (karta pozycji w UI przed wyborem Maszyny).
func can_buy(id: StringName, params: Dictionary = {}, check_target: bool = true) -> Dictionary:
	var it := DB.counter_item(id)
	if it.is_empty():
		return _no(WHY_UNKNOWN)
	var effect: Dictionary = it.get("effect", {})
	var type := StringName(str(effect.get("type", "")))
	if not EffectSystem.is_implemented(type) or not DB.milestone_ready(it.get("milestone", "")):
		return _no(WHY_NOT_YET)
	if bool(it.get("requires_unlock", false)) and not effects.unlocked_items.has(id):
		return _no(WHY_LOCKED)
	var lim := limit_of(id)
	var p := price(id, params)
	if (lim > 0 and int(uses.get(id, 0)) >= lim) or p < 0:
		return _no(WHY_LIMIT)
	var tw := _type_why(type, params, check_target, effect)
	if tw != &"":
		return _no(tw)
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
	var p := price(id, params)
	var free_hire := _is_free_hire(id)
	var currency := StringName(str(it.get("currency", "")))
	var source := StringName(SOURCE_PREFIX + String(id))
	# Feedback 14.11.2026 (UPUST KRWI): stack_per_use – kazdy zakup osobnym zrodlem (counter:<id>:<n>), mody sie sumuja.
	if bool(it.get("stack_per_use", false)):
		source = StringName("%s%s:%d" % [SOURCE_PREFIX, id, int(uses.get(id, 0)) + 1])
	if free_hire:
		Run.helpers.use_free_hire()
	Run.spend(currency, p, source)
	uses[id] = int(uses.get(id, 0)) + 1
	spent[String(currency)] = int(spent.get(String(currency), 0)) + p
	var c := str(it.get("offer", ""))
	if c != "":
		offer[c] = int(offer.get(c, 0)) - 1
	var effect := resolved_effect(it, params)
	if str(effect.get("type", "")) == "hire_helper":
		effect["price"] = p
		effect["currency"] = String(currency)
		effect["machine"] = int(params.get("machine", -1))
	var sand_before := Run.sand_ticks
	effects.apply_effect(effect, source)
	if str(effect.get("type", "")) in ["add_sand_instant", "sand_on_credit"]:
		sand_bought_ticks += Run.sand_ticks - sand_before
	var payload := {
		"item": String(id), "section": str(it.get("section", "")), "currency": String(currency), "price": p,
		"free_hire": free_hire,
		"uses": int(uses[id]), "machine": int(params.get("machine", -1)), "ransom_level": ransom_level,
		"shackle": str(params.get("shackle", "")),
		"offer_left": int(offer.get(c, 0)) if c != "" else -1, "life_time_s": DB.balance.ticks_to_s(Run.life_time_ticks),
	}
	EventBus.emit(&"counter_bought", payload)
	return payload


## Efekt pozycji z liczbami rozwiazanymi z balance.json, celem (machine) i zetonem (chip) – gotowy do apply_effect.
func resolved_effect(it: Dictionary, params: Dictionary = {}) -> Dictionary:
	var effect: Dictionary = (it.get("effect", {}) as Dictionary).duplicate(true)
	for k in NUMERIC_FIELDS:
		if effect.has(k):
			effect[k] = DB.balance.resolve_num(effect[k])
	if StringName(str(it.get("target", ""))) == TARGET_MACHINE:
		effect["machine"] = int(params.get("machine", -1))
	if StringName(str(it.get("target", ""))) == TARGET_SHACKLE:
		effect["shackle"] = str(params.get("shackle", ""))
	if it.has("chip"):
		effect["chip"] = (it["chip"] as Dictionary).duplicate(true)
	return effect


## Powody zalezne od typu efektu: Okup (limit), najem (helpers_full); M9 pozycje za Lata – Pieczec (sealed_already,
## no_stage), Zerwanie (no_target / is_final / no_shackle), Ostatnia Szansa (armed). &"" = mozna.
func _type_why(type: StringName, params: Dictionary, check_target: bool, effect: Dictionary = {}) -> StringName:
	if type == &"ransom_step" and not _ransom_room():
		return WHY_LIMIT
	var fw := _room_why(type, effect)
	if fw != &"":
		return fw
	var ys := Run.years_sys
	if ys == null:
		return &""
	match type:
		&"seal_shackle":
			return ys.can_seal()["why"]
		&"break_shackle":
			if ys.shackles.is_empty():
				return YearsSystem.WHY_NO_SHACKLE
			if check_target:
				if not params.has("shackle"):
					return WHY_NO_TARGET
				return ys.can_break(StringName(str(params["shackle"])))["why"]
		&"last_chance_arm":
			if ys.last_chance_stock > 0:
				return YearsSystem.WHY_ARMED
	return &""


## Miejsce na skutek: najem (helpers_full / no_free_machine – HelperSystem.can_add_class), +1 SLOT (floor_full);
## D256 Kredyt (sand_on_credit / tribute_debt): no_tribute (Danina wylaczona), debt_active (dlug trwa).
func _room_why(type: StringName, effect: Dictionary) -> StringName:
	if type == &"sand_on_credit" or type == &"tribute_debt":
		if Run.tribute == null or not Run.tribute.enabled():
			return WHY_NO_TRIBUTE
		return WHY_DEBT_ACTIVE if Run.tribute.has_debt() else &""
	if type == &"hire_helper":
		if Run.helpers == null:
			return WHY_HELPERS_FULL
		var ca := Run.helpers.can_add_class(StringName(str(effect.get("class", ""))))
		return &"" if bool(ca["ok"]) else StringName(ca["why"])
	if type == &"add_floor_slot" and (Run.backroom == null or Run.slots_total >= Run.backroom.max_spots()):
		return WHY_FLOOR_FULL
	return &""


# --- Okup ------------------------------------------------------------------------------------------------------

## Efekt ransom_step: +1 stopien (false = limit). Tempo przeliczane od razu.
func add_ransom_level(_source: StringName) -> bool:
	if not _ransom_room():
		return false
	ransom_level += 1
	refresh_ransom()
	return true


## Spowolnienie z Okupu (0–ransom_cap) po Oku z Kaplicy (souls_to_sand_mult).
func ransom_pct() -> float:
	var step := float(DB.balance.get_value("counter.ransom_step", 0.0))
	return minf(step * ransom_level, effects.stat(&"ransom_cap")) * effects.stat(&"souls_to_sand_mult")


## Mnoznik tempa Okupu w Klepsydrze (podmiana; wolane po zakupie, po oddaniu Oka i przy zmianie RANSOM_STATS – Q-185).
func refresh_ransom() -> void:
	if ransom_level <= 0:
		Hourglass.pop_rate_mult(RATE_ID)
	else:
		Hourglass.push_rate_mult(RATE_ID, 1.0 - ransom_pct())


func _ransom_room() -> bool:
	var step := float(DB.balance.get_value("counter.ransom_step", 0.0))
	return step * (ransom_level + 1) <= effects.stat(&"ransom_cap") + ResolveSystem.EPS


# --- stan ------------------------------------------------------------------------------------------------------

## Stan Lady dla UI i botow (API.md §4.1 counter).
func to_json() -> Dictionary:
	var items: Array = []
	for it: Variant in DB.counter_items:
		var d: Dictionary = it
		var id := StringName(str(d.get("id", "")))
		var can := can_buy(id, {}, false)
		var row := {
			"id": String(id), "section": str(d.get("section", "")), "currency": str(d.get("currency", "")),
			"price": price(id), "uses": int(uses.get(id, 0)), "limit": limit_of(id), "enabled": bool(can["ok"]),
			"why": String(can["why"]), "milestone": str(d.get("milestone", "")), "target": str(d.get("target", "")),
			"offer": str(d.get("offer", "")), "effect": str((d.get("effect", {}) as Dictionary).get("type", "")),
			"name_key": str(d.get("name_key", "")), "desc_key": str(d.get("desc_key", "")),
			"desc_args": TextFmt.args(d.get("desc_args", {}), d) if d.get("desc_args", null) is Dictionary else {},
			"say_key": str(d.get("say_key", "")), "icon_id": str(d.get("icon_id", "")),
		}
		items.append(row)
	return {
		"items": items, "offer": offer.duplicate(), "offer_max": offer_max(),
		"restock_left_s": DB.balance.ticks_to_s(maxi(0, restock_left_ticks)),
		"restock_s": float(DB.balance.get_value("counter.restock_s", 0.0)), "restocks": restocks,
		"ransom_level": ransom_level, "ransom_pct": ransom_pct(), "ransom_cap": effects.stat(&"ransom_cap"),
		"spent": spent.duplicate(), "sand_bought_s": DB.balance.ticks_to_s(sand_bought_ticks),
	}


func _restock_ticks() -> int:
	return maxi(1, DB.balance.s_to_ticks(float(DB.balance.get_value("counter.restock_s", 0.0))))


static func _no(why: StringName) -> Dictionary:
	return {"ok": false, "why": why}
