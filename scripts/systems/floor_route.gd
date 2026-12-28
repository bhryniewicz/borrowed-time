# Trasa pietra (25.12.2026; pole PhaseSystem.route): wezly wyprowadzone z planu fal + przystanki Sklepu
# (phase.route.shop_before). Sama trasa nic nie zmienia w walkach; do zapisu ida tylko klucz i numer wezla (zdarzenia).
#   wezel: {index (od 0), kind: battle|mini_boss|shop|event|boss, state: done|current|next|locked, wave (od 1; shop
#   i event – fala, przed ktora stoja), count (stwory bez bossa; shop i event 0), firm (event: firma tego pietra –
#   FloorFirm, znana od wejscia; inne ""), door (event: ta sama firma, gdy gracz wszedl w drzwi; "" = jeszcze nie albo
#   ominal; inne ""), template (battle: szablon sali z FloorGen; inne "")}.
# Uklad: losowy (FloorGen – pole stops wpisu planu) albo staly (shop_before, event.before).
# current = wezel, ktory trwa albo na ktory czekamy (przygotowania, przerwa); next = jeden nastepny; dalsze locked.
# Na REWARD, OFFER i po wygranej current nie ma: oczyszczony wezel jest done.
# Przystanek: faza PhaseSystem.SHOP przed wpisem planu, bez odliczania (zegar pietra leci, jak w przygotowaniach);
# konczy ja akcja leave_shop. Przystanek EVENT (oferta obcej korporacji, SideDealSystem; phase.route.event): zegar
# stoi, koncza go side_deal_accept i side_deal_decline. Oba przed tym samym wpisem: najpierw event, potem shop.
# Przystanek CHOICE (kind choice, „Co dalej?”, RoomChoice; tylko z pola stops): sala za nim nie ma wezla, dopoki gracz
# nie wybierze drzwi (wpis bez pola choice), a na samym wyborze zaden wezel nie jest next.
extends RefCounted

const FloorFirm := preload("res://scripts/systems/floor_firm.gd")

const BATTLE := "battle"
const MINI_BOSS := "mini_boss"
const SHOP := "shop"
const EVENT := "event"
const CHOICE := "choice"
## Strumien Rng przystankow choice: miejsce na trasie (FloorGen) i drzwi (RoomChoice).
const CHOICE_STREAM: StringName = &"choice"
const BOSS := "boss"
const DONE := "done"
const CURRENT := "current"
const NEXT := "next"
const LOCKED := "locked"
## Miejsca przystanku w phase.route.shop_before (albo numer fali: 2 = przed druga).
const BEFORE_LAST := "last"
const BEFORE_HORDE := "every_horde"
const WHY_ON_ROUTE: StringName = &"shop_on_route"
## Rodzaj wpisu planu (PhaseSystem.Readout.entries) -> rodzaj wezla.
const KINDS := {"wave": BATTLE, "mini": MINI_BOSS, "main": BOSS}

## Ostatnio ogloszona trasa i wezel (-1 = zaden).
var key: String = ""
var at: int = -1


## Czy przed wpisem `idx` (od 0) stoi Sklep. Pierwszy wpis pietra nigdy – tam sa przygotowania.
static func shop_before(plan: Array, idx: int, depth: int) -> bool:
	if not on_floor("phase.route.shop_every_floors", depth) or idx <= 0 or idx >= plan.size():
		return false
	return _stands_before(plan, idx, DB.balance.get_value("phase.route.shop_before", []))


## Czy przed wpisem `idx` stoi oferta obcej korporacji.
static func event_before(plan: Array, idx: int, depth: int) -> bool:
	if not FloorFirm.stands_on(depth) or idx <= 0 or idx >= plan.size():
		return false
	return _stands_before(plan, idx, DB.balance.get_value("phase.route.event.before", []))


## „Co ktore pietro” z balansu: 1 = kazde, 0 = nigdzie.
static func on_floor(path: String, depth: int) -> bool:
	var every := int(DB.balance.get_value(path, 0))
	return every > 0 and depth % every == 0


static func _stands_before(plan: Array, idx: int, places: Array) -> bool:
	for where: Variant in places:
		if where is String:
			if where == BEFORE_LAST and idx == plan.size() - 1:
				return true
			if where == BEFORE_HORDE and str((plan[idx] as Dictionary).get("kind", "")) == PhaseSystem.KIND_HORDE:
				return true
		elif int(where) == idx + 1:
			return true
	return false


## Przystanki przed wpisem `idx`, po kolei. Wpis z FloorGen niesie je w polu stops.
static func stops_before(plan: Array, idx: int, depth: int) -> Array[String]:
	var out: Array[String] = []
	if idx < plan.size() and (plan[idx] as Dictionary).has("stops"):
		out.assign((plan[idx]["stops"] as Array).filter(func(s: String) -> bool:
			return s != EVENT or FloorFirm.stands_on(depth)))
		return out
	if event_before(plan, idx, depth):
		out.append(EVENT)
	if shop_before(plan, idx, depth):
		out.append(SHOP)
	return out


## `entries` = PhaseSystem.Readout.entries(); `stop` – przystanek przed biezacym wpisem, na ktorym gracz
## teraz stoi (SHOP, EVENT, CHOICE albo ""); `firm` – firma pietra.
static func nodes(plan: Array, entries: Array[Dictionary], depth: int, stop: String, firm: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i in entries.size():
		var e := entries[i]
		var now: bool = e["state"] == PhaseSystem.ENTRY_CURRENT
		var state: String = {PhaseSystem.ENTRY_DONE: DONE, PhaseSystem.ENTRY_CURRENT: CURRENT}.get(e["state"], LOCKED)
		var reached := false
		var stops := stops_before(plan, i, depth)
		for kind: String in stops:
			if kind == EVENT and firm == "":  # firma przebiegu nie ma juz drukow
				continue
			var stop_state := state
			if now:
				reached = reached or kind == stop
				stop_state = CURRENT if kind == stop else (LOCKED if reached else DONE)
			out.append({"index": out.size(), "kind": kind, "state": stop_state, "wave": e["wave"], "count": 0,
				"firm": firm if kind == EVENT else "", "door": str(plan[i].get("door", "")) if kind == EVENT else "",
				"template": ""})
		if stops.has(CHOICE) and not (plan[i] as Dictionary).has("choice"):
			continue
		if now and stop != "":
			state = LOCKED
		out.append({"index": out.size(), "kind": KINDS[e["kind"]], "state": state, "wave": e["wave"],
			"count": e["count"], "firm": "", "door": "", "template": str(plan[i].get("template", ""))})
	for n in out:
		if stop == CHOICE:
			break
		if n["state"] == LOCKED:
			n["state"] = NEXT
			break
	return out


## Oglasza zmiane trasy: route_changed, a gdy zmienil sie biezacy wezel – potem route_node_entered.
func sync(list: Array[Dictionary], depth: int) -> void:
	var now := -1
	var sig := str(depth)
	for n in list:
		sig += "|%s:%s%s" % [n["kind"], n["state"], n["door"]]
		if n["state"] == CURRENT:
			now = n["index"]
	if sig == key:
		return
	var new_floor := key.get_slice("|", 0) != str(depth)
	key = sig
	var entered := now >= 0 and (now != at or new_floor)
	at = now
	EventBus.emit(&"route_changed", {"depth": depth, "current": now, "nodes": list.size(), "route": list})
	if entered:
		var node := list[now]
		EventBus.emit(&"route_node_entered", {"depth": depth, "index": now, "nodes": list.size(), "kind": node["kind"],
			"wave": node["wave"], "count": node["count"]})


static func only_on_route() -> bool:
	return bool(DB.balance.get_value("phase.route.shop_only_on_route", false))


static func validate() -> Array[String]:
	var out: Array[String] = []
	if int(DB.balance.get_value("phase.route.shop_every_floors", -1)) < 0:
		out.append("balance.json phase.route.shop_every_floors musi byc >= 0 (0 = bez Sklepu na trasie)")
	var firms: Variant = DB.balance.get_value("phase.route.event.before", [])
	if firms is Array and ((firms as Array).size() != 1 or (firms as Array).has(BEFORE_HORDE)):
		out.append("balance.json phase.route.event.before: dokladnie jedno miejsce (last albo numer fali)")
	for path: String in ["shop_before", "event.before"]:
		out.append_array(_validate_places("phase.route." + path))
	return out


static func _validate_places(path: String) -> Array[String]:
	var out: Array[String] = []
	var list: Variant = DB.balance.get_value(path, null)
	if not list is Array:
		return ["balance.json %s: brak listy" % path]
	for where: Variant in list:
		var ok: bool = [BEFORE_LAST, BEFORE_HORDE].has(where) if where is String \
			else (where is float or where is int) and int(where) > 1
		if not ok:
			out.append("balance.json %s: '%s' – last | every_horde | numer fali od 2" % [path, str(where)])
	return out
