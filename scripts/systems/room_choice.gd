# „Co dalej?” – wybor drzwi do nastepnej sali (28.12.2026): przystanek `choice` na trasie, faza PhaseSystem.CHOICE,
# pole PhaseSystem.choice. Miejsce na pietrze ustala FloorGen; drzwi losuja sie przy wejsciu (strumien `choice`).
# Przystanek stoi przed mala sala i ZASTEPUJE ja wybranym pokojem:
#   battle – ta sama sala z innym szablonem fali (FloorGen.retemplate);
#   shop, event – bez walki: sala wypada z planu, a przystanek staje przed nastepnym wpisem.
# Na trasie to wciaz jeden wezel z drzwiami, w ktorym rozgrywa sie wybrany pokoj (FloorRoute.nodes, pole room).
# Wpis planu dostaje pole `choice` = id pokoju.
# Drzwi „?” (kind mystery; autor 29.12.2026, phase.route.choice.mystery): zastepuja jedne ze zwyklych drzwi. Pokoj
#   losuje sie DOPIERO przy wejsciu (osobny strumien `mystery`), wiec przed wyborem nie ma go nigdzie w stanie. Pula:
#   wszystkie pokoje, ktore maja teraz sens, i mini-boss (takze tuz po innym albo tuz przed innym mini-bossem); nigdy
#   boss glowny; do tego spotkania (EncounterSystem), ktorych na zwyklych drzwiach nie ma, i zle eventy (Route.BAD),
#   ktorych nie ma nigdzie indziej: jedna waga BAD_GROUP na wszystkie, dzielona miedzy mozliwe teraz wedlug
#   encounters.bad.weights – udzial zlych nie zalezy od tego, ile ich moze sie trafic. Po wejsciu: zdarzenie
#   room_mystery_revealed, pole revealed, wpis planu z mystery = true; dalej to
#   zwykly pokoj tego rodzaju.
# Pokoj „?” na trasie (przystanek mystery; autor 30.12.2026, mystery.route, miejsca: FloorGen): to samo bez drzwi i bez
#   decyzji – enter_mystery przy wejsciu, ta sama pula, strumien i zdarzenie (index -1, source route).
# Na pietrze jest najwyzej mystery.max_per_floor pokojow „?”, z trasy i zza drzwi razem (Route.mysteries_left); moze
#   nie byc zadnego.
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
## Drzwi „?”: id i rodzaj naraz.
const MYSTERY := Route.MYSTERY
const MYSTERY_STREAM := Route.MYSTERY_STREAM
## Pozycja mystery.weights: wszystkie zle eventy razem.
const BAD_GROUP := "bad"
const BAD_WEIGHTS := Route.ENCOUNTER_PATH + "bad.weights"
## Zdarzenie room_mystery_revealed, pole source: drzwi na „Co dalej?” albo przystanek trasy.
const FROM_DOOR := "door"
const FROM_ROUTE := "route"
## Pole choice wpisu, gdy nie bylo z czego wybierac.
const NONE := "none"

## Drzwi: {index, id, kind, template, firm, count, name_key, desc_key}. Po wyborze zostaja do nastepnego przystanku
## albo pietra; na wybor czekaja tylko przy picked == -1.
var options: Array[Dictionary] = []
var picked: int = -1
## Pokoj, ktory byl za wybranymi drzwiami „?” albo na przystanku „?” (pola jak drzwi); {} = jeszcze nieznany albo
## zwykle drzwi.
var revealed: Dictionary = {}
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
	revealed = {}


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
	_hide_doors(Route.mysteries_left(p.plan))
	return true


## Czesc drzwi staje sie „?”; w samouczku nigdy. Zawsze zostaja jakies zwykle (max_doors < doors_min).
func _hide_doors(room_left: int) -> void:
	if Run.tutorial.active:
		return
	var left := mini(int(_value("mystery.max_doors")), room_left)
	for o in options:
		if left > 0 and Rng.roll(MYSTERY_STREAM, float(_value("mystery.chance"))):
			left -= 1
			o.merge({"id": MYSTERY, "kind": MYSTERY, "template": "", "count": 0, "firm": "",
				"name_key": str(_value("mystery.name_key")), "desc_key": str(_value("mystery.desc_key"))}, true)


func announce(p: PhaseSystem) -> void:
	EventBus.emit(&"choice_offered", {"depth": p.depth, "wave": p.wave_idx + 1, "options": options.duplicate(true)})


## Drzwi, ktore maja teraz sens. Sklepu i oferty nie ma, gdy stoja juz przed nastepnym wpisem albo stoi tam nastepne
## „Co dalej?” albo „?” (jeden wpis pamieta jeden pokoj).
static func _doors(p: PhaseSystem) -> Array:
	if p.is_last_entry() or p.entry_kind() != PhaseSystem.KIND_WAVE:
		return []
	var usable := _usable(p)
	return (_value("pool", {}) as Dictionary).keys().filter(func(id: String) -> bool:
		return bool(usable[str(_value("pool.%s.kind" % id))]))


## Rodzaj pokoju -> czy ma teraz sens przed biezacym wpisem.
static func _usable(p: PhaseSystem) -> Dictionary:
	var after := Route.stops_before(p.plan, p.wave_idx + 1, p.depth)
	var free := Route.swap_at(after) < 0
	return {
		Route.BATTLE: true,
		Route.SHOP: free and Route.on_floor("phase.route.shop_every_floors", p.depth) and not after.has(Route.SHOP),
		Route.EVENT: free and FloorFirm.stands_on(p.depth) and not after.has(Route.EVENT)
			and Run.side_deals.has_papers(str(p.floor_firm.get("firm", ""))),
	}


## Co moze byc teraz za drzwiami „?”: id z pool, Route.MINI_BOSS albo spotkanie -> waga.
static func mystery_pool(p: PhaseSystem) -> Dictionary:
	var ids := _doors(p) + [Route.MINI_BOSS]
	if p.entry_kind() == PhaseSystem.KIND_WAVE and Route.swap_at(Route.stops_before(p.plan, p.wave_idx + 1, p.depth)) < 0:
		ids += Route.ENCOUNTERS.filter(func(k: String) -> bool: return PhaseSystem.Encounter.can_open(k, p.plan))
	var weights: Dictionary = _value("mystery.weights", {})
	var out := {}
	for id: String in weights:
		if id == BAD_GROUP:
			out.merge(_bad_pool(ids, float(weights[id])))
		elif ids.has(id) and float(weights[id]) > 0.0:
			out[id] = float(weights[id])
	return out


## Zle eventy z listy `ids` -> waga; razem `total`.
static func _bad_pool(ids: Array, total: float) -> Dictionary:
	var shares: Dictionary = DB.balance.get_value(BAD_WEIGHTS, {})
	var able := shares.keys().filter(func(id: String) -> bool: return ids.has(id) and float(shares[id]) > 0.0)
	var sum := 0.0
	for id: String in able:
		sum += float(shares[id])
	var out := {}
	for id: String in able:
		if total > 0.0:
			out[id] = total * float(shares[id]) / sum
	return out


static func _door(p: PhaseSystem, id: String, index: int) -> Dictionary:
	var mini := id == Route.MINI_BOSS
	var meets := Route.ENCOUNTERS.has(id)
	var d: Dictionary = DB.balance.get_value(Route.ENCOUNTER_PATH + id, {}) if meets \
		else _value("mystery.mini_boss" if mini else "pool." + id, {})
	var kind := id if mini or meets else str(d["kind"])
	var template := str(d.get("template", ""))
	var count := int(PhaseSystem.FloorGen.mini_room(p.entry(), p.depth)["count"]) if mini else 0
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
	if o["kind"] == MYSTERY:
		revealed = _roll_mystery(p, index)
	_place(p, o if revealed.is_empty() else revealed)
	EventBus.emit(&"choice_picked", o.merged({"depth": p.depth, "wave": wave, "waves": p.plan.size(),
		"offered": options.map(func(d: Dictionary) -> String: return d["id"])}))
	if not revealed.is_empty():
		_tell(p, wave, FROM_DOOR)
	return {"index": index, "id": o["id"], "kind": o["kind"]}


## Gracz wchodzi na przystanek „?” na trasie: pokoj losuje sie teraz i od razu zajmuje miejsce sali.
func enter_mystery(p: PhaseSystem) -> void:
	enter_floor()
	var wave := p.wave_idx + 1
	revealed = _roll_mystery(p, -1)
	_place(p, revealed)
	_tell(p, wave, FROM_ROUTE)


static func _roll_mystery(p: PhaseSystem, index: int) -> Dictionary:
	var pool := mystery_pool(p)
	return _door(p, str(Rng.pick_weighted(MYSTERY_STREAM, pool.keys(), pool.values())), index)


func _tell(p: PhaseSystem, wave: int, source: String) -> void:
	EventBus.emit(&"room_mystery_revealed", revealed.merged({"depth": p.depth, "wave": wave, "waves": p.plan.size(),
		"source": source}))


## Pokoj wchodzi w miejsce sali biezacego wpisu.
func _place(p: PhaseSystem, room: Dictionary) -> void:
	match str(room["kind"]):
		Route.BATTLE:
			p.plan[p.wave_idx] = PhaseSystem.FloorGen.retemplate(p.entry(), str(room["template"]), p.depth)
		Route.MINI_BOSS:
			p.plan[p.wave_idx] = PhaseSystem.FloorGen.mini_room(p.entry(), p.depth)
		_:
			_replace_room(p, str(room["kind"]))
	p.plan[p.wave_idx]["choice"] = room["id"]
	if not revealed.is_empty():
		p.plan[p.wave_idx]["mystery"] = true


## Sala wypada z planu; jej przystanki (do wyboru wlacznie) i `stop` ida przed nastepny wpis.
func _replace_room(p: PhaseSystem, stop: String) -> void:
	var stops := Route.stops_before(p.plan, p.wave_idx, p.depth)
	stops = stops.slice(0, Route.swap_at(stops) + 1)
	stops.append(stop)
	stops.append_array(Route.stops_before(p.plan, p.wave_idx + 1, p.depth))
	p.plan.remove_at(p.wave_idx)
	p.plan[p.wave_idx]["stops"] = stops
	rooms_skipped += 1


## Snapshot run.phase.choice.
func to_json() -> Dictionary:
	return {"open": Run.phase.phase == PhaseSystem.CHOICE, "options": options.duplicate(true), "picked": picked,
		"revealed": revealed.duplicate()}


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
	out.append_array(_validate_mystery(where + "mystery", pool))
	return out


static func _validate_mystery(where: String, pool: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var chance := float(_value("mystery.chance", -1.0))
	if chance < 0.0 or chance > 1.0:
		out.append(where + ".chance: 0–1")
	if int(_value("mystery.max_doors", -1)) < 0 or int(_value("mystery.max_doors")) >= int(_value("doors_min")):
		out.append(where + ".max_doors: 0 <= max_doors < doors_min (zawsze sa tez zwykle drzwi)")
	if int(_value("mystery.max_per_floor", -1)) < 0:
		out.append(where + ".max_per_floor: >= 0")
	var on_route := float(_value("mystery.route.chance", -1.0))
	if on_route < 0.0 or on_route > 1.0 or int(_value("mystery.route.max_per_floor", -1)) < 0 \
			or int(_value("mystery.route.gap")) < 1:
		out.append(where + ".route: chance 0–1, max_per_floor >= 0, gap >= 1")
	for key: String in ["name_key", "desc_key", "mini_boss.name_key", "mini_boss.desc_key"]:
		if str(_value("mystery." + key, "")) == "":
			out.append("%s.%s: brak klucza tekstu" % [where, key])
	var weights: Dictionary = _value("mystery.weights", {})
	var battles := 0
	for id: String in weights:
		var extra := id == Route.MINI_BOSS or id == BAD_GROUP or Route.ENCOUNTERS.has(id)
		if not extra and not pool.has(id):
			out.append("%s.weights.%s: id z pool, %s, %s albo %s" % [where, id, Route.MINI_BOSS, BAD_GROUP,
				Route.ENCOUNTERS])
		elif float(weights[id]) < 0.0:
			out.append("%s.weights.%s: waga >= 0" % [where, id])
		elif not extra and str(pool[id].get("kind", "")) == Route.BATTLE:
			battles += int(float(weights[id]) > 0.0)
	if battles == 0:
		out.append(where + ".weights: co najmniej jedna sala walki z waga > 0")
	return out
