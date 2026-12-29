# „Co dalej?” – wybor drzwi do nastepnej sali (28.12.2026): przystanek `choice` na trasie, faza PhaseSystem.CHOICE,
# pole PhaseSystem.choice. Miejsce na pietrze ustala FloorGen; drzwi losuja sie przy wejsciu (strumien `choice`).
# Przystanek stoi przed mala sala i ZASTEPUJE ja wybranym pokojem:
#   battle – ta sama sala z innym szablonem fali (FloorGen.retemplate);
#   shop, event – bez walki: sala wypada z planu, a przystanek staje przed nastepnym wpisem.
# Na trasie to wciaz jeden wezel z drzwiami, w ktorym rozgrywa sie wybrany pokoj (FloorRoute.nodes, pole room).
# Wpis planu dostaje pole `choice` = id drzwi.
# Zegar stoi (nakladka i pauza phase_choice). Bez ekranu wyboru: auto_pick_on_screen (patrz auto()).
# Liczby: balance.json phase.route.choice.
extends RefCounted

const Route := preload("res://scripts/systems/floor_route.gd")
const FloorFirm := preload("res://scripts/systems/floor_firm.gd")
const PATH := "phase.route.choice."
const STREAM := Route.CHOICE_STREAM
const ACTION_PICK: StringName = &"choice_pick"
## Najwiecej drzwi na ekranie (autor 28.12.2026).
const MAX_DOORS := 3
const MIN_DOORS := 2
const KINDS: Array[String] = [Route.BATTLE, Route.SHOP, Route.EVENT]
## Pole choice wpisu, gdy nie bylo z czego wybierac.
const NONE := "none"

## Drzwi: {index, id, kind, template, firm, count, name_key, desc_key}. Po wyborze zostaja do nastepnego przystanku
## albo pietra; na wybor czekaja tylko przy picked == -1.
var options: Array[Dictionary] = []
var picked: int = -1
## Sale tego zycia, w ktorych miejsce wszedl Sklep albo oferta (PhaseSystem.waves_in_run).
var rooms_skipped: int = 0


static func _value(key: String, default: Variant = 0) -> Variant:
	return DB.balance.get_value(PATH + key, default)


## Ekranu wyboru jeszcze nie ma: w grze z ekranem logika sama bierze pierwsze drzwi. Boty i testy wybieraja same.
static func auto() -> bool:
	return GameAPI.clock_ui and bool(_value("auto_pick_on_screen", false))


func enter_floor() -> void:
	options = []
	picked = -1


## Losuje drzwi przed biezacym wpisem planu; false = za malo mozliwosci (przystanek jest pomijany).
func open(p: PhaseSystem) -> bool:
	enter_floor()
	var pool := _doors(p)
	var least := int(_value("doors_min"))
	if pool.size() < least:
		p.plan[p.wave_idx]["choice"] = NONE
		return false
	for i in mini(Rng.randi_range(STREAM, least, int(_value("doors_max"))), pool.size()):
		var id := str(Rng.pick_weighted(STREAM, pool, pool.map(func(k: String) -> float:
			return float(_value("pool.%s.weight" % k)))))
		pool.erase(id)
		options.append(_door(p, id, i))
	return true


func announce(p: PhaseSystem) -> void:
	EventBus.emit(&"choice_offered", {"depth": p.depth, "wave": p.wave_idx + 1, "options": options.duplicate(true)})


## Drzwi, ktore maja teraz sens. Sklepu i oferty nie ma, gdy stoja juz przed nastepnym wpisem albo stoi tam nastepne
## „Co dalej?” (jeden wpis pamieta jeden wybor).
static func _doors(p: PhaseSystem) -> Array:
	if p.is_last_entry() or p.entry_kind() != PhaseSystem.KIND_WAVE:
		return []
	var after := Route.stops_before(p.plan, p.wave_idx + 1, p.depth)
	var free := not after.has(Route.CHOICE)
	var usable := {
		Route.BATTLE: true,
		Route.SHOP: free and Route.on_floor("phase.route.shop_every_floors", p.depth) and not after.has(Route.SHOP),
		Route.EVENT: free and FloorFirm.stands_on(p.depth) and not after.has(Route.EVENT)
			and Run.side_deals.has_papers(str(p.floor_firm.get("firm", ""))),
	}
	return (_value("pool", {}) as Dictionary).keys().filter(func(id: String) -> bool:
		return bool(usable[str(_value("pool.%s.kind" % id))]))


static func _door(p: PhaseSystem, id: String, index: int) -> Dictionary:
	var d: Dictionary = _value("pool." + id, {})
	var kind := str(d["kind"])
	var template := str(d.get("template", ""))
	var count := 0
	if kind == Route.BATTLE:
		count = int(PhaseSystem.FloorGen.retemplate(p.entry(), template, p.depth)["count"])
	return {"index": index, "id": id, "kind": kind, "template": template, "count": count,
		"firm": str(p.floor_firm.get("firm", "")) if kind == Route.EVENT else "",
		"name_key": str(d["name_key"]), "desc_key": str(d["desc_key"])}


func actions() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for o in options:
		out.append({"id": ACTION_PICK, "kind": PhaseSystem.KIND, "params": {"index": o["index"]}, "cost": {},
			"enabled": true, "why_disabled": &"", "label_key": "ACTION_CHOICE_PICK", "preview": o.duplicate()})
	return out


## Przystanek zamienia sie w wybrany pokoj; wejscie do niego robi PhaseSystem.
func pick(p: PhaseSystem, index: int) -> Dictionary:
	picked = index
	var o := options[index]
	var wave := p.wave_idx + 1
	if o["kind"] == Route.BATTLE:
		p.plan[p.wave_idx] = PhaseSystem.FloorGen.retemplate(p.entry(), str(o["template"]), p.depth)
	else:
		_replace_room(p, str(o["kind"]))
	p.plan[p.wave_idx]["choice"] = o["id"]
	EventBus.emit(&"choice_picked", o.merged({"depth": p.depth, "wave": wave, "waves": p.plan.size(),
		"offered": options.map(func(d: Dictionary) -> String: return d["id"])}))
	return {"index": index, "id": o["id"], "kind": o["kind"]}


## Sala wypada z planu; jej przystanki (do wyboru wlacznie) i `stop` ida przed nastepny wpis.
func _replace_room(p: PhaseSystem, stop: String) -> void:
	var stops := Route.stops_before(p.plan, p.wave_idx, p.depth)
	stops = stops.slice(0, stops.find(Route.CHOICE) + 1)
	stops.append(stop)
	stops.append_array(Route.stops_before(p.plan, p.wave_idx + 1, p.depth))
	p.plan.remove_at(p.wave_idx)
	p.plan[p.wave_idx]["stops"] = stops
	rooms_skipped += 1


## Snapshot run.phase.choice.
func to_json() -> Dictionary:
	return {"open": Run.phase.phase == PhaseSystem.CHOICE, "options": options.duplicate(true), "picked": picked}


## Bledy phase.route.choice (PhaseSystem.Checks).
static func validate() -> Array[String]:
	var out: Array[String] = []
	var where := "balance.json " + PATH
	if int(_value("doors_min")) < MIN_DOORS or int(_value("doors_max")) < int(_value("doors_min")) \
			or int(_value("doors_max")) > MAX_DOORS:
		out.append("%sdoors_min/doors_max: %d <= min <= max <= %d" % [where, MIN_DOORS, MAX_DOORS])
	if int(_value("per_floor", -1)) < 0 or int(_value("first_wave")) < MIN_DOORS or int(_value("gap")) < 1:
		out.append(where + "per_floor >= 0, first_wave >= 2, gap >= 1")
	var pool: Dictionary = _value("pool", {})
	var battles := 0
	for id: String in pool:
		var d: Dictionary = pool[id]
		if not KINDS.has(str(d.get("kind", ""))) or float(d.get("weight", 0.0)) <= 0.0 \
				or not d.has("name_key") or not d.has("desc_key"):
			out.append("%spool.%s: kind %s, weight > 0, name_key, desc_key" % [where, id, KINDS])
		if str(d.get("kind", "")) == Route.BATTLE:
			battles += 1
			if not PhaseSystem.FloorGen.templates().has(str(d.get("template", ""))):
				out.append("%spool.%s: nieznany szablon sali" % [where, id])
	if battles < int(_value("doors_min")):
		out.append(where + "pool: co najmniej doors_min drzwi rodzaju battle (reszty czasem nie ma)")
	return out
