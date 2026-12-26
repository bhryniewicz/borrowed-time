# Oferta obcej korporacji = przystanek `event` na trasie pietra (26.12.2026; koncepcja: pokoj eventowy). PhaseSystem
# wola open() przed wejsciem w faze EVENT. Najpierw drzwi (balance side_deals.doors): po jednych na firme, czasem
# otwarte sa tylko jedne; choose_event_door {door} losuje druki tej firmy (powrotu nie ma). Potem gracz podpisuje
# najwyzej jeden druk (side_deal_accept {id}) albo odmawia za darmo (side_deal_decline, takze przy drzwiach).
# Efekty druku ida przez EffectSystem ze zrodlem deal:<id>.
# Podejrzenie = suma ryzyka aktywnych umow (sufit side_deals.risk_cap_pct); mnozy wage symbolu kontrolera na automacie
# (visit_mult, ReelSystem.symbol_weights). Kazda wizyta kontrolera (ControllerVisit) wola on_controller(): uniewaznia
# jedna umowe – uniewaznialna o najwiekszym ryzyku, przy remisie najnowsza (at_risk, pokazana graczowi wczesniej).
# Znika wtedy zysk i haczyk, oplata nie wraca. Dane: data/side_deals/deals.json, balance.json side_deals.
# Instancja: Run.side_deals, snapshot run.side_deals.
extends RefCounted

const KIND: StringName = &"side_deal"
const SCREEN: StringName = &"side_deal"
const SOURCE: StringName = &"side_deal"
const SOURCE_PREFIX := "deal:"
const STREAM: StringName = &"side_deal"
const ACTION_ACCEPT: StringName = &"side_deal_accept"
const ACTION_DECLINE: StringName = &"side_deal_decline"
const ACTION_DOOR: StringName = &"choose_event_door"
const WHY_CLOSED: StringName = &"door_closed"
const WHY_EMPTY: StringName = &"door_empty"
const STAGE_DOOR := "door"
const STAGE_OFFER := "offer"
const WHY_NO_CURRENCY: StringName = &"no_currency"
const REQ_DAMAGED := "damaged_machine"
const REQ_SLOT := "floor_slot"
const REQUIRES: Array[String] = [REQ_DAMAGED, REQ_SLOT]
const PCT := 100.0

## Biezaca oferta (puste = nie ma): id drukow, firmy i pietro.
var offered: Array[String] = []
var firms: Array[String] = []
## Drzwi czekajace na wybor: {firm, open, why}; [] = nie ma (po wyborze i poza przystankiem).
var doors: Array[Dictionary] = []
var depth: int = 0
## Aktywne umowy po kolei: {id, firm, risk_pct, annullable, depth}.
var signed: Array[Dictionary] = []
## Umowy uniewaznione przez kontrolera (nie wracaja do losowania).
var voided: Array[String] = []


func runs_in_pause() -> bool:
	return false


func dispose() -> void:
	pass


func tick(_ticks: int = 1) -> void:
	pass


# --- dane ------------------------------------------------------------------------------------------------------

static func offer_def(id: String) -> Dictionary:
	for o: Dictionary in DB.side_deals.get("offers", []):
		if str(o["id"]) == id:
			return o
	return {}


static func firm_def(id: String) -> Dictionary:
	for f: Dictionary in DB.side_deals.get("firms", []):
		if str(f["id"]) == id:
			return f
	return {}


static func risk_of(firm: String) -> float:
	return _num("risk_pct.%s" % firm)


static func _num(key: String) -> float:
	return float(DB.balance.get_value("side_deals.%s" % key, 0.0))


# --- oferta ----------------------------------------------------------------------------------------------------

## Losuje drzwi, a przy doors.enabled = false od razu druki. false = nie ma czego zaproponowac
## (przystanek jest wtedy pomijany).
func open(floor_depth: int) -> bool:
	var pools := {}
	for f: Dictionary in DB.side_deals.get("firms", []):
		var list := _pool(str(f["id"]))
		if not list.is_empty():
			pools[str(f["id"])] = list
	offered = []
	firms = []
	doors = []
	depth = floor_depth
	if pools.is_empty():
		return false
	var names := pools.keys()
	if bool(DB.balance.get_value("side_deals.doors.enabled", false)):
		_roll_doors(names)
		return true
	var per_firm := int(_num("shown_both_each"))
	if Rng.roll(STREAM, _num("both_chance")) and names.size() > 1:
		firms.assign(names)
	else:
		firms.append(str(names[Rng.randi_range(STREAM, 0, names.size() - 1)]))
		per_firm = int(_num("shown_single"))
	for f in firms:
		_draw(pools[f], per_firm)
	return true


func _draw(pool: Array, n: int) -> void:
	for _i in mini(n, pool.size()):
		offered.append(str(pool.pop_at(Rng.randi_range(STREAM, 0, pool.size() - 1))))


## Drzwi kazdej firmy; z szansa doors.single_chance otwarte tylko jedne. `ready` – firmy, ktore maja druki.
func _roll_doors(ready: Array) -> void:
	var only := ""
	if Rng.roll(STREAM, _num("doors.single_chance")):
		only = str(ready[Rng.randi_range(STREAM, 0, ready.size() - 1)])
	for f: Dictionary in DB.side_deals["firms"]:
		var id := str(f["id"])
		var why: StringName = &""
		if not ready.has(id):
			why = WHY_EMPTY
		elif only != "" and id != only:
			why = WHY_CLOSED
		doors.append({"firm": id, "open": why == &"", "why": String(why)})


## Wejscie w wybrane drzwi: druki tylko tej firmy. `wave` – fala, przed ktora stoi przystanek.
func choose_door(firm: String, wave: int) -> Dictionary:
	doors = []
	firms.assign([firm])
	_draw(_pool(firm), int(_num("shown_single")))
	EventBus.emit(&"event_door_chosen", {"depth": depth, "door": firm, "wave": wave})
	return {"door": firm, "offers": offered.duplicate()}


## Druki firmy, ktore maja teraz sens: niepodpisane w tym zyciu i wykonalne.
func _pool(firm: String) -> Array:
	var out: Array = []
	for o: Dictionary in DB.side_deals.get("offers", []):
		var id := str(o["id"])
		if str(o["firm"]) == firm and not is_signed(id) and not voided.has(id) and _feasible(str(o.get("requires", ""))):
			out.append(id)
	return out


static func _feasible(what: String) -> bool:
	match what:
		REQ_DAMAGED:
			return Run.machines.instances.any(func(m: MachineSystem.MachineInst) -> bool:
				return MachineHealth.points(m) < m.hp_max)
		REQ_SLOT:
			return Run.slots_total < Run.floor_sys.max_slots()
	return true


## Po wejsciu w faze EVENT: phase_changed -> event_doors_offered (bez drzwi: side_deal_offered) -> screen_opened.
func announce() -> void:
	if doors.is_empty():
		announce_offer()
	else:
		EventBus.emit(&"event_doors_offered", {"depth": depth, "doors": doors.duplicate(true), "suspicion": suspicion()})
	EventBus.emit(&"screen_opened", {"id": String(SCREEN), "machine": ""})


func announce_offer() -> void:
	EventBus.emit(&"side_deal_offered", {"depth": depth, "firms": firms.duplicate(), "offers": offered.duplicate(),
		"suspicion": suspicion()})


func is_open() -> bool:
	return not offered.is_empty() or not doors.is_empty()


func is_signed(id: String) -> bool:
	return signed.any(func(s: Dictionary) -> bool: return s["id"] == id)


# --- akcje -----------------------------------------------------------------------------------------------------

func actions() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not is_open():
		return out
	for d in doors:
		var door := _action(ACTION_DOOR, {"door": d["firm"]}, {}, StringName(str(d["why"])))
		door["preview"] = door_json(d)
		out.append(door)
	for id in offered:
		var o := offer_def(id)
		var why := _why(o)
		var a := _action(ACTION_ACCEPT, {"id": id}, _cost(o), why)
		a["preview"] = offer_json(id)
		out.append(a)
	out.append(_action(ACTION_DECLINE, {}, {}, &""))
	return out


## Podpis: oplata, ryzyko, potem efekty.
func accept(id: String) -> Dictionary:
	var o := offer_def(id)
	var firm := str(o["firm"])
	var cost := _cost(o)
	for cur: String in cost:
		Run.spend(StringName(cur), int(cost[cur]), SOURCE)
	var before := suspicion()
	signed.append({"id": id, "firm": firm, "risk_pct": risk_of(firm), "annullable": bool(o["annullable"]),
		"depth": depth})
	EventBus.emit(&"side_deal_accepted", {"id": id, "firm": firm, "depth": depth, "cost": cost,
		"risk_pct": risk_of(firm), "annullable": bool(o["annullable"])})
	for e: Dictionary in o["effects"]:
		Run.effects.apply_effect(e, source_of(id))
	_announce_suspicion(before, "accepted", id)
	_close()
	return {"id": id, "firm": firm, "suspicion": suspicion()}


func decline() -> Dictionary:
	EventBus.emit(&"side_deal_declined", {"depth": depth, "firms": firms.duplicate(), "offers": offered.duplicate(),
		"stage": STAGE_OFFER if doors.is_empty() else STAGE_DOOR})
	_close()
	return {}


func _close() -> void:
	offered = []
	firms = []
	doors = []
	EventBus.emit(&"screen_closed", {"id": String(SCREEN)})


static func source_of(id: String) -> StringName:
	return StringName(SOURCE_PREFIX + id)


static func _cost(o: Dictionary) -> Dictionary:
	return {str(o["currency"]): int(o["cost"])} if o.has("currency") else {}


static func _why(o: Dictionary) -> StringName:
	var cost := _cost(o)
	for cur: String in cost:
		if Run.currency_value(StringName(cur)) < int(cost[cur]):
			return WHY_NO_CURRENCY
	return &""


static func _action(id: StringName, params: Dictionary, cost: Dictionary, why: StringName) -> Dictionary:
	return {"id": id, "kind": KIND, "params": params, "cost": cost, "enabled": why == &"", "why_disabled": why,
		"label_key": "ACTION_%s" % String(id).to_upper()}


# --- podejrzenie i kontroler -------------------------------------------------------------------------------------

## Suma ryzyka aktywnych umow w procentach (z sufitem); `extra` – ryzyko umowy, ktorej jeszcze nie ma.
func suspicion(extra: float = 0.0) -> float:
	var sum := extra
	for s in signed:
		sum += float(s["risk_pct"])
	return minf(sum, _num("risk_cap_pct"))


## Mnoznik wagi symbolu kontrolera (ReelSystem.symbol_weights).
func visit_mult() -> float:
	return 1.0 + suspicion() / PCT


## Szansa (0–1), ze zwykle zakrecenie pokaze kontrolera, gdy bezpieczniki pozwalaja mu wejsc; `risk` w procentach.
static func controller_chance(risk: float) -> float:
	var visit := 0.0
	var rest := 0.0
	for s: Dictionary in DB.balance.get_value("reels.symbols", []):
		if bool(s.get("visit", false)):
			visit += float(s.get("weight", 0.0)) * (1.0 + risk / PCT)
		else:
			rest += float(s.get("weight", 0.0))
	if visit <= 0.0:
		return 0.0
	return 1.0 - pow(rest / (visit + rest), ReelSystem.cols() * ReelSystem.rows())


## Umowa, ktora przepadnie przy najblizszej kontroli ("" = zadna); `extra` – druk, ktorego jeszcze nie podpisano.
func at_risk(extra: Dictionary = {}) -> String:
	var best := ""
	var risk := -1.0
	var list: Array = signed.duplicate()
	if not extra.is_empty():
		list.append(extra)
	for s: Dictionary in list:
		if bool(s["annullable"]) and float(s["risk_pct"]) >= risk:
			best = str(s["id"])
			risk = float(s["risk_pct"])
	return best


## Wizyta kontrolera: uniewaznia umowe at_risk(). Zwraca jej id ("" = nie bylo czego uniewaznic).
func on_controller() -> String:
	var id := at_risk()
	if id == "":
		return ""
	var before := suspicion()
	var gone: Dictionary = signed.filter(func(s: Dictionary) -> bool: return s["id"] == id)[0]
	signed.erase(gone)
	voided.append(id)
	Run.effects.remove_source(source_of(id))
	EventBus.emit(&"side_deal_voided", {"id": id, "firm": gone["firm"], "risk_pct": gone["risk_pct"],
		"depth": Run.phase.depth})
	_announce_suspicion(before, "voided", id)
	return id


func _announce_suspicion(before: float, reason: String, id: String) -> void:
	if is_equal_approx(before, suspicion()):
		return
	EventBus.emit(&"suspicion_changed", {"suspicion": suspicion(), "before": before, "reason": reason, "id": id,
		"controller_chance": controller_chance(suspicion())})


# --- odczyt ----------------------------------------------------------------------------------------------------

func offer_json(id: String) -> Dictionary:
	var o := offer_def(id)
	var cost := _cost(o)
	var why := _why(o)
	var risk := risk_of(str(o["firm"]))
	return {
		"id": id, "firm": str(o["firm"]), "name_key": str(o["name_key"]), "gain_key": str(o["gain_key"]),
		"price_key": str(o["price_key"]), "gain_args": TextFmt.args(o["gain_args"], o),
		"price_args": TextFmt.args(o["price_args"], o), "cost": cost, "enabled": why == &"",
		"why_disabled": String(why), "annullable": bool(o["annullable"]), "risk_pct": risk,
		"suspicion_after": suspicion(risk), "chance_before": controller_chance(suspicion()),
		"chance_after": controller_chance(suspicion(risk)),
		"at_risk_after": str(offer_def(at_risk({"id": id, "risk_pct": risk, "annullable": bool(o["annullable"])}))
			.get("name_key", "")),
	}


## Drzwi dla UI: stan, ile drukow za nimi, ryzyko i szansa kontroli po jednym podpisie, klucze tekstow firmy.
func door_json(d: Dictionary) -> Dictionary:
	var firm := str(d["firm"])
	var risk := risk_of(firm)
	var out := firm_def(firm).duplicate()
	out.erase("id")
	out.merge(d)
	out.merge({"deals": mini(_pool(firm).size(), int(_num("shown_single"))), "risk_pct": risk,
		"suspicion_after": suspicion(risk), "chance_before": controller_chance(suspicion()),
		"chance_after": controller_chance(suspicion(risk))})
	return out


## Snapshot run.side_deals. offer {} i doors [] = nic nie czeka na decyzje; doors [...] = najpierw wybor drzwi.
func to_json() -> Dictionary:
	var offer := {}
	if not offered.is_empty():
		offer = {"depth": depth, "firms": firms.map(firm_def), "deals": offered.map(offer_json)}
	var list: Array = []
	for s in signed:
		list.append(s.merged({"name_key": str(offer_def(str(s["id"])).get("name_key", ""))}))
	return {
		"doors": doors.map(door_json), "offer": offer, "signed": list, "voided": voided.duplicate(), "suspicion": suspicion(),
		"suspicion_cap": _num("risk_cap_pct"), "controller_chance": controller_chance(suspicion()),
		"controller_allowed": Run.years_sys.visit.allowed(), "at_risk": at_risk(),
	}


## Bledy data/side_deals/deals.json i balance.json side_deals (DB.validate).
static func validate(keys: Dictionary, effect_errors: Callable) -> Array[String]:
	var out: Array[String] = []
	var list: Array = DB.side_deals.get("offers", [])
	if list.is_empty() or (DB.side_deals.get("firms", []) as Array).is_empty():
		return ["side_deals/deals.json: brak firms albo offers"]
	for f: Dictionary in DB.side_deals["firms"]:
		if risk_of(str(f["id"])) <= 0.0:
			out.append("balance.json side_deals.risk_pct: brak firmy '%s' (> 0)" % f["id"])
		for k: String in ["name_key", "short_key", "slogan_key", "rep_key"]:
			if not keys.has(str(f.get(k, ""))):
				out.append("side_deals firma '%s': klucz '%s' nie istnieje w strings.csv" % [f["id"], f.get(k, "")])
	var seen := {}
	for o: Dictionary in list:
		var where := "side_deals '%s'" % o.get("id", "")
		if seen.has(o.get("id", "")) or firm_def(str(o.get("firm", ""))).is_empty():
			out.append("%s: zdublowane id albo nieznana firma" % where)
		seen[o.get("id", "")] = true
		for k: String in ["name_key", "gain_key", "price_key"]:
			if not keys.has(str(o.get(k, ""))):
				out.append("%s: klucz '%s' nie istnieje w strings.csv" % [where, o.get(k, "")])
		if o.has("currency") and (not BattleReelSystem.CURRENCIES.has(str(o["currency"])) or int(o.get("cost", 0)) <= 0):
			out.append("%s: currency blood|souls|scrap i cost > 0" % where)
		if o.has("requires") and not REQUIRES.has(str(o["requires"])):
			out.append("%s: requires spoza %s" % [where, REQUIRES])
		if (o.get("effects", []) as Array).is_empty():
			out.append("%s: brak effects" % where)
		for e: Dictionary in o.get("effects", []):
			for msg: String in effect_errors.call(e):
				out.append("%s: %s" % [where, msg])
			if EffectSystem.is_dead(e) or not EffectSystem.is_implemented(StringName(str(e.get("type", "")))):
				out.append("%s: efekt '%s' nie dziala w obecnej grze" % [where, e.get("type", "")])
	var both := _num("both_chance")
	if both < 0.0 or both > 1.0 or _num("shown_single") < 1.0 or _num("shown_both_each") < 1.0:
		out.append("balance.json side_deals: both_chance 0–1, shown_single i shown_both_each >= 1")
	if _num("doors.single_chance") < 0.0 or _num("doors.single_chance") > 1.0:
		out.append("balance.json side_deals.doors.single_chance: 0–1")
	if _num("risk_cap_pct") <= 0.0:
		out.append("balance.json side_deals.risk_cap_pct musi byc > 0")
	return out
