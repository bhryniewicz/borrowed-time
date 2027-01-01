# Trasa pietra (25.12.2026; pole PhaseSystem.route): wezly wyprowadzone z planu fal + przystanki Sklepu
# (phase.route.shop_before). Sama trasa nic nie zmienia w walkach; do zapisu ida tylko klucz i numer wezla (zdarzenia).
#   wezel: {index (od 0), kind: battle|mini_boss|shop|event|choice|mystery|crystal|gift|wager|regroup|boss,
#   state: done|current|next|locked, wave (od 1; shop i event – fala, przed ktora stoja; takze spotkania),
#   count (stwory bez bossa; przystanki 0),
#   firm (event: firma tego pietra – FloorFirm, znana od wejscia; inne ""), door (event: ta sama
#   firma, gdy gracz wszedl w drzwi; "" = jeszcze nie albo ominal; inne ""),
#   template (szablon sali z FloorGen; inne ""), room (choice: pokoj, ktory gracz tu wybral –
#   battle|shop|event; "" = jeszcze nie; mystery = za drzwiami „?”; inne ""), mystery (true = widok zawsze rysuje „?”),
#   inside (co jest w pokoju „?”: battle|mini_boss|shop|event|crystal|gift|wager|regroup|contracts albo zly event –
#   dla logiki i dziennika; "" = gracz jeszcze nie wszedl)}.
# Uklad: losowy (FloorGen – pole stops wpisu planu) albo staly (shop_before, event.before).
# current = wezel, ktory trwa albo na ktory czekamy (przygotowania, przerwa); next = jeden nastepny; dalsze locked.
# Na REWARD, OFFER, CLEARED i po wygranej current nie ma: oczyszczony wezel jest done. Czy na next mozna teraz przejsc:
# snapshot run.phase.can_advance (PlayWait).
# Przystanek: faza PhaseSystem.SHOP przed wpisem planu, bez odliczania (zegar pietra leci, jak w przygotowaniach);
# konczy ja akcja leave_shop. Przystanek EVENT (oferta obcej korporacji, SideDealSystem; phase.route.event): zegar
# stoi, koncza go side_deal_accept i side_deal_decline. Oba przed tym samym wpisem: najpierw event, potem shop.
# Przystanek CHOICE (kind choice, „Co dalej?”, RoomChoice; tylko z pola stops, zawsze ostatni przed swoja sala) to
# jeden wezel razem z pokojem za drzwiami: po wyborze ten sam wezel (index, kind choice) zostaje current, az gracz
# skonczy pokoj, a pole room (przy walce tez count i template) mowi, co sie w nim rozgrywa. Dlugosc trasy sie nie
# zmienia (autor 29.12.2026).
# Przystanek MYSTERY (kind mystery, pokoj „?” na trasie; tylko z pola stops): tez jeden wezel z pokojem, ale bez
# wyboru – pokoj losuje sie przy wejsciu (RoomChoice.enter_mystery). kind i room sa mystery przed wejsciem, w srodku
# i po nim (autor 30.12.2026: znak „?” nigdy sie nie zmienia); tak samo room po wejsciu w drzwi „?” na choice.
# Spotkania CRYSTAL, GIFT, WAGER, REGROUP (EncounterSystem, phase.route.encounters; z pola stops albo z pokoju „?”):
# przystanek bez walki przed mala sala, zegar stoi, konczy je akcja leave_encounter. Zle eventy (BAD) i Dzial umow
# (CONTRACTS) sa takimi samymi spotkaniami, ale tylko w pokoju „?”: wezel trasy nigdy nie ma ich
# rodzaju, najwyzej pole inside.
extends RefCounted

const FloorFirm := preload("res://scripts/systems/floor_firm.gd")

const BATTLE := "battle"
const MINI_BOSS := "mini_boss"
const SHOP := "shop"
const EVENT := "event"
const CHOICE := "choice"
const MYSTERY := "mystery"
## Strumien Rng przystankow choice: miejsce na trasie (FloorGen) i drzwi (RoomChoice).
const CHOICE_STREAM: StringName = &"choice"
## Strumien pokoi „?”: miejsca na trasie (FloorGen) i zawartosc (RoomChoice).
const MYSTERY_STREAM: StringName = &"mystery"
const CRYSTAL := "crystal"
const GIFT := "gift"
const WAGER := "wager"
const REGROUP := "regroup"
const SABOTEUR := "saboteur"
const CAPSULE_ESCAPE := "capsule_escape"
const BROKEN_DRUM := "broken_drum"
const CLOCKMAKER := "clockmaker"
const CONTRACTS := "contracts"
## Spotkania, ktore moga stac jawnie na trasie.
const OPEN: Array[String] = [CRYSTAL, GIFT, WAGER, REGROUP]
## Zle eventy: tylko w pokoju „?” (autor 30.12.2026).
const BAD: Array[String] = [SABOTEUR, CAPSULE_ESCAPE, BROKEN_DRUM, CLOCKMAKER]
## Wszystkie spotkania (EncounterSystem). Dzial umow (CONTRACTS, autor 30.12.2026) tez jest tylko pod „?”, ale nie jest
## zlym eventem: ma wlasna wage w mystery.weights.
const ENCOUNTERS: Array[String] = OPEN + BAD + [CONTRACTS]
const ENCOUNTER_PATH := "phase.route.encounters."
## Strumien spotkan: miejsca na trasie (FloorGen) i tresc (EncounterSystem).
const ENCOUNTER_STREAM: StringName = &"encounter"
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


## Miejsce przystanku, ktory zamienia sie w pokoj (choice albo mystery; przed wpisem najwyzej jeden); -1 = nie ma.
static func swap_at(stops: Array[String]) -> int:
	return maxi(stops.find(CHOICE), stops.find(MYSTERY))


## Ile pokojow „?” moze jeszcze dojsc na pietrze o tym planie (choice.mystery.max_per_floor; licza sie te na trasie i te
## zza drzwi, w ktore gracz juz wszedl).
static func mysteries_left(plan: Array) -> int:
	var here := plan.filter(func(e: Dictionary) -> bool:
		return bool(e.get("mystery", false)) or (e.get("stops", []) as Array).has(MYSTERY)).size()
	return maxi(0, int(DB.balance.get_value("phase.route.choice.mystery.max_per_floor", 0)) - here)


## Czy na pietrze o tym planie moze stanac jeszcze jedno spotkanie tego rodzaju (licza sie takze te z pokojow „?”).
static func encounters_left(kind: String, plan: Array) -> bool:
	var here := plan.filter(func(e: Dictionary) -> bool: return (e.get("stops", []) as Array).has(kind)).size()
	return bool(DB.balance.get_value(ENCOUNTER_PATH + "enabled", false)) \
		and here < int(DB.balance.get_value(ENCOUNTER_PATH + "max_same_per_floor", 0))


## Pokoj, w ktory zamienil sie przystanek choice albo mystery przed tym wpisem: battle|mini_boss|shop|event albo
## spotkanie; "" = gracz jeszcze nie wszedl.
static func room_of(e: Dictionary) -> String:
	var id := str(e.get("choice", ""))
	if id == MINI_BOSS or ENCOUNTERS.has(id):
		return id
	return "" if id == "" else str(DB.balance.get_value("phase.route.choice.pool.%s.kind" % id, BATTLE))


## `entries` = PhaseSystem.Readout.entries(); `stop` – przystanek przed biezacym wpisem, na ktorym gracz
## teraz stoi (SHOP, EVENT, CHOICE, spotkanie albo ""); `firm` – firma pietra.
static func nodes(plan: Array, entries: Array[Dictionary], depth: int, stop: String, firm: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i in entries.size():
		var e := entries[i]
		var now: bool = e["state"] == PhaseSystem.ENTRY_CURRENT
		var state: String = {PhaseSystem.ENTRY_DONE: DONE, PhaseSystem.ENTRY_CURRENT: CURRENT}.get(e["state"], LOCKED)
		var stops := stops_before(plan, i, depth)
		var swap := swap_at(stops)
		var room := room_of(plan[i]) if swap >= 0 else ""
		var own := _swapped(stops[swap], room, plan[i]) if swap >= 0 else {}
		var here := stops.find(stop) if now else -1
		for k in stops.size():
			var kind := stops[k]
			if (kind == EVENT and firm == "") or (k == swap and room != ""):
				continue  # firma nie ma juz drukow albo wezel rysuje pokoj, ktory w niego wszedl
			var doors := swap >= 0 and k == swap + 1 and kind == room
			var stop_state := state
			if here >= 0:
				stop_state = CURRENT if k == here or (doors and k - 1 == here) else (LOCKED if k > here else DONE)
			elif now:
				stop_state = DONE
			var stand := _node(out.size(), kind, stop_state, e["wave"])
			if doors or k == swap:
				stand.merge(own, true)
			elif kind == EVENT:
				stand.merge({"firm": firm, "door": str(plan[i].get("door", ""))}, true)
			out.append(stand)
		if swap >= 0 and room == "":
			continue
		var in_doors := room == BATTLE or room == MINI_BOSS
		if here >= 0 and not (in_doors and stop == CHOICE):
			state = LOCKED
		var node := _node(out.size(), str(KINDS[e["kind"]]), state, e["wave"])
		node.merge({"count": e["count"], "template": str(plan[i].get("template", ""))}, true)
		if in_doors:
			node.merge(own, true)
		out.append(node)
	for n in out:
		if n["state"] == LOCKED:
			n["state"] = NEXT
			break
	return out


## Pola wezla choice albo mystery; za „?” pokoj zna tylko pole inside.
static func _swapped(kind: String, room: String, e: Dictionary) -> Dictionary:
	var blind := kind == MYSTERY or bool(e.get("mystery", false))
	return {"kind": kind, "room": MYSTERY if blind else room, "mystery": blind, "inside": room if blind else ""}


static func _node(index: int, kind: String, state: String, wave: int) -> Dictionary:
	return {"index": index, "kind": kind, "state": state, "wave": wave, "count": 0, "firm": "", "door": "",
		"template": "", "room": "", "mystery": false, "inside": ""}


## Oglasza zmiane trasy: route_changed, a gdy zmienil sie biezacy wezel – potem route_node_entered.
func sync(list: Array[Dictionary], depth: int) -> void:
	var now := -1
	var sig := str(depth)
	for n in list:
		sig += "|%s:%s%s%s%s" % [n["kind"], n["state"], n["door"], n["room"], n["inside"]]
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


## {index, kind} nastepnego wezla ({} = nie ma).
static func next_of(list: Array[Dictionary]) -> Dictionary:
	for n in list:
		if n["state"] == NEXT:
			return {"index": n["index"], "kind": n["kind"]}
	return {}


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
