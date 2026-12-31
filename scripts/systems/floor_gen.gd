# Losowa trasa pietra (26.12.2026): zamiast stalego planu z data/floors.json losuje liczbe sal, miejsce mini-bossa,
# sklad fal (szablony) i przystanki (Sklep, oferta na boku). Bez rozgalezien – gracz idzie po prostu do przodu.
# Wszystkie pietra zycia losuja sie naraz na jego starcie (PhaseSystem.start_life -> floor_plans), strumieniem Rng
# `route`: ten sam seed = ta sama trasa bez wzgledu na gre. Liczby: balance.json phase.route.gen (tablice per pietro,
# glebiej = ostatni wiersz), stwory i ataki: plan pietra z floors.json (suma malych fal = budzet).
# Dziala, gdy phase.route.random i floors.json "generator" sa true; inaczej make_run() = [] i obowiazuje staly plan.
# Wpis = wpis planu PhaseSystem + template, stops (przystanki przed wpisem), spawn_batch?, spawn_every_s?, elite?,
# elite_weight?.
extends RefCounted

const Route := preload("res://scripts/systems/floor_route.gd")
const FloorFirm := preload("res://scripts/systems/floor_firm.gd")
const Pool := preload("res://scripts/systems/creature_pool.gd")
const STREAM: StringName = &"route"
const STANDARD := "standard"
## Hordy na pietrze: mini-boss w srodku i final.
const HORDES := 2
## Najmniej malych sal na pietrze i dlugosc zakresu [min, max].
const MIN_BATTLES := 2
const RANGE_SIZE := 2
## Pola szablonu przepisywane do wpisu.
const SPAWN_FIELDS: Array[String] = ["spawn_batch", "spawn_every_s"]
## Tablice per pietro w phase.route.gen.
const FLOOR_TABLES: Array[String] = ["battles", "shop.count"]


static func enabled() -> bool:
	return bool(DB.floors.get("generator", false)) and bool(DB.balance.get_value("phase.route.random", false))


## Plany pieter 1..depths; [] = generator wylaczony. Kazde pietro -> floor_generated.
static func make_run(depths: int) -> Array:
	var out: Array = []
	if not enabled():
		return out
	for d in range(1, depths + 1):
		var plan := make_floor(d)
		out.append(plan)
		EventBus.emit(&"floor_generated", _summary(d, plan))
	return out


static func make_floor(depth: int) -> Array:
	var base := PhaseSystem.plan_of(depth)
	var small := base.filter(func(e: Dictionary) -> bool: return e["kind"] == PhaseSystem.KIND_WAVE)
	var hordes := base.filter(func(e: Dictionary) -> bool: return e["kind"] == PhaseSystem.KIND_HORDE)
	var span: Array = _row("battles", depth)
	var plan := _rooms(small, Rng.randi_range(STREAM, int(span[0]), int(span[1])), depth)
	var waves := plan.size() + HORDES
	var last_mini := waves - HORDES - int(_num("mini_gap_end"))
	var mini_at := Rng.randi_range(STREAM, mini(floori(waves * _num("mini_pos_min")), last_mini), last_mini)
	plan.insert(mini_at, _horde(hordes[0]))
	plan.append(_horde(hordes.back()))
	var shops := _shops(plan.size(), mini_at, depth)
	if FloorFirm.stands_on(depth):
		plan[_event(mini_at, shops)]["stops"].append(Route.EVENT)
	for i in shops:
		plan[i]["stops"].append(Route.SHOP)
	_put_choices(plan)
	_put_mysteries(plan)
	_put_encounters(plan)
	return plan


# --- fale ------------------------------------------------------------------------------------------------------

## Male fale: liczebnosc rosnie jak w planie pietra, suma = budzet planu × budget_roll, potem szablon.
static func _rooms(small: Array, n: int, depth: int) -> Array:
	var picked: Array = []
	var budget := 0.0
	var raw := 0.0
	for e: Dictionary in small:
		budget += float(e["count"])
	for k in n:
		var e: Dictionary = small[roundi(k / maxf(1.0, n - 1.0) * (small.size() - 1))]
		picked.append(e)
		raw += float(e["count"])
	var span: Array = DB.balance.get_value("phase.route.gen.budget_roll", [])
	var fit := budget / raw * lerpf(float(span[0]), float(span[1]), Rng.randf(STREAM))
	var out: Array = []
	var before := ""
	for k in n:
		var id := STANDARD if depth == 1 and k == 0 else _pick_template(before)
		before = id
		out.append(_room(picked[k], id, float(picked[k]["count"]) * fit, depth))
	return out


static func _room(base: Dictionary, id: String, count: float, depth: int) -> Dictionary:
	var t: Dictionary = templates()[id]
	var e := base.duplicate(true)
	e["count"] = maxi(int(_num("min_count")), roundi(count * float(t["count_mult"])))
	e["template"] = id
	e["stops"] = []
	for field in SPAWN_FIELDS:
		if t.has(field):
			e[field] = t[field]
	if t.has("elite_share"):
		e["elite"] = roundi(int(e["count"]) * float(t["elite_share"]))
		e["elite_weight"] = Pool.elite(depth, str(t["elite_weight"]))
	return e


## Ta sama sala z innym szablonem (drzwi `choice`): liczba stworow liczona od nowa, przystanki i ataki zostaja.
static func retemplate(entry: Dictionary, id: String, depth: int) -> Dictionary:
	var base := entry.duplicate(true)
	for field: String in SPAWN_FIELDS + ["elite", "elite_weight"]:
		base.erase(field)
	var was: Dictionary = templates().get(str(entry.get("template", "")), {})
	var e := _room(base, id, float(entry["count"]) / float(was.get("count_mult", 1.0)), depth)
	e["stops"] = base.get("stops", [])
	return e


## Mini-boss w miejscu malej sali (drzwi „?”): horda taka jak w srodku tego pietra, przystanki sali zostaja. Nigdy boss
## glowny.
static func mini_room(entry: Dictionary, depth: int) -> Dictionary:
	var hordes := PhaseSystem.plan_of(depth).filter(func(e: Dictionary) -> bool:
		return e["kind"] == PhaseSystem.KIND_HORDE)
	var e := _horde(hordes[0])
	e.merge({"boss": String(PhaseSystem.BOSS_MINI), "stops": (entry.get("stops", []) as Array).duplicate()}, true)
	return e


## Szablon z wag; ten sam dwa razy z rzedu tylko standard.
static func _pick_template(before: String) -> String:
	var ids: Array = templates().keys().filter(func(id: String) -> bool: return id == STANDARD or id != before)
	return str(Rng.pick_weighted(STREAM, ids, ids.map(func(id: String) -> float: return float(templates()[id]["weight"]))))


static func templates() -> Dictionary:
	return DB.balance.get_value("phase.route.gen.templates", {})


static func _horde(base: Dictionary) -> Dictionary:
	return base.merged({"template": "", "stops": []})


# --- przystanki ------------------------------------------------------------------------------------------------

## Indeksy wpisow (od 0), przed ktorymi stoi Sklep.
static func _shops(size: int, mini_at: int, depth: int) -> Array[int]:
	var out: Array[int] = []
	if not Route.on_floor("phase.route.shop_every_floors", depth):
		return out
	var w: Dictionary = DB.balance.get_value("phase.route.gen.shop.weights", {})
	for _i in _roll_count("shop.count", depth):
		var free := _free(range(int(_num("shop.first_wave")) - 1, size), out, int(_num("shop.gap")))
		if free.is_empty():
			break
		out.append(int(Rng.pick_weighted(STREAM, free, free.map(func(i: int) -> float:
			return float(w["last"] if i == size - 1 else (w["mini"] if i == mini_at else w["other"]))))))
	return out


## Indeks wpisu, przed ktorym stoi jedyna firma pietra: do mini-bossa wlacznie, w miare mozliwosci nie tam, gdzie Sklep.
static func _event(mini_at: int, shops: Array[int]) -> int:
	var span := range(mini(int(_num("event.first_wave")) - 1, mini_at), mini_at + 1)
	var free := span.filter(func(at: int) -> bool: return not shops.has(at))
	if free.is_empty():
		free = span
	return int(free[Rng.randi_range(STREAM, 0, free.size() - 1)])


## Drzwi do wyboru (phase.route.choice; RoomChoice): przed mala sala bez innych przystankow, nigdy przed pierwsza ani
## przed boss-sala, w miare mozliwosci od first_wave. Osobny strumien – reszta trasy sie od nich nie zmienia.
static func _put_choices(plan: Array) -> void:
	var rules: Dictionary = DB.balance.get_value("phase.route.choice", {})
	if not bool(rules.get("enabled", false)):
		return
	var rooms := range(1, plan.size()).filter(func(i: int) -> bool:
		return plan[i]["kind"] == PhaseSystem.KIND_WAVE and (plan[i]["stops"] as Array).is_empty())
	var taken: Array[int] = []
	for _i in int(rules["per_floor"]):
		var free := _free(rooms, taken, int(rules["gap"]))
		var later := free.filter(func(i: int) -> bool: return i + 1 >= int(rules["first_wave"]))
		if not later.is_empty():
			free = later
		if free.is_empty():
			break
		taken.append(int(free[Rng.randi_range(Route.CHOICE_STREAM, 0, free.size() - 1)]))
	for i in taken:
		plan[i]["stops"].append(Route.CHOICE)


## Pokoje „?” na trasie (phase.route.choice.mystery.route; RoomChoice): kazda mala sala bez innych przystankow, poza
## pierwsza na pietrze, z szansa chance zamienia sie w „?”, w odstepie gap od siebie i od drzwi do wyboru. Tu powstaje
## samo miejsce; co jest w srodku, losuje sie przy wejsciu. W szkoleniu nie ma ich na calym zleceniu.
static func _put_mysteries(plan: Array) -> void:
	if Run.tutorial.active:
		return
	var rules: Dictionary = DB.balance.get_value("phase.route.choice.mystery.route", {})
	var left := mini(int(rules.get("max_per_floor", 0)), Route.mysteries_left(plan))
	var taken: Array[int] = []
	taken.assign(range(plan.size()).filter(func(i: int) -> bool: return plan[i]["stops"].has(Route.CHOICE)))
	for i in range(1, plan.size()):
		if left <= 0:
			return
		var small: bool = plan[i]["kind"] == PhaseSystem.KIND_WAVE and (plan[i]["stops"] as Array).is_empty()
		if small and not _free([i], taken, int(rules["gap"])).is_empty() \
				and Rng.roll(Route.MYSTERY_STREAM, float(rules["chance"])):
			plan[i]["stops"].append(Route.MYSTERY)
			taken.append(i)
			left -= 1


## Spotkania (phase.route.encounters; EncounterSystem): do max_per_floor razy z szansa chance przed losowa mala sala bez
## innych przystankow, nigdy przed pierwsza; rodzaj z wag. Osobny strumien, na koncu – reszta trasy sie nie zmienia.
static func _put_encounters(plan: Array) -> void:
	var rules: Dictionary = DB.balance.get_value("phase.route.encounters", {})
	if Run.tutorial.active or not bool(rules.get("enabled", false)):
		return
	for _i in int(rules["max_per_floor"]):
		var rooms := range(1, plan.size()).filter(func(i: int) -> bool:
			return plan[i]["kind"] == PhaseSystem.KIND_WAVE and (plan[i]["stops"] as Array).is_empty())
		var kinds := Route.OPEN.filter(func(k: String) -> bool: return Route.encounters_left(k, plan))
		if not Rng.roll(Route.ENCOUNTER_STREAM, float(rules["chance"])) or rooms.is_empty():
			continue
		var kind: Variant = Rng.pick_weighted(Route.ENCOUNTER_STREAM, kinds, kinds.map(func(k: String) -> float:
			return float(rules["weights"][k])))
		if kind != null:
			plan[rooms[Rng.randi_range(Route.ENCOUNTER_STREAM, 0, rooms.size() - 1)]]["stops"].append(kind)


static func _free(span: Array, taken: Array[int], gap: int) -> Array:
	return span.filter(func(i: int) -> bool:
		return taken.all(func(t: int) -> bool: return absi(i - t) >= gap))


## Liczba przystankow z wag dla 0, 1, 2…
static func _roll_count(table: String, depth: int) -> int:
	var weights := _row(table, depth)
	return int(Rng.pick_weighted(STREAM, range(weights.size()), weights))


# --- pomocnicze ------------------------------------------------------------------------------------------------

static func _row(table: String, depth: int) -> Array:
	var rows: Array = DB.balance.get_value("phase.route.gen.%s" % table, [])
	return rows[clampi(depth, 1, rows.size()) - 1]


static func _num(key: String) -> float:
	return float(DB.balance.get_value("phase.route.gen.%s" % key, 0.0))


## Payload floor_generated.
static func _summary(depth: int, plan: Array) -> Dictionary:
	var with := func(stop: String) -> Array:
		return range(plan.size()).filter(func(i: int) -> bool: return plan[i]["stops"].has(stop)) \
			.map(func(i: int) -> int: return i + 1)
	var rooms := plan.filter(func(e: Dictionary) -> bool: return e["kind"] == PhaseSystem.KIND_WAVE)
	var hordes := range(plan.size()).filter(func(i: int) -> bool: return plan[i]["kind"] == PhaseSystem.KIND_HORDE)
	return {"depth": depth, "waves": plan.size(), "battles": rooms.size(), "mini": int(hordes[0]) + 1,
		"shops": with.call(Route.SHOP), "events": with.call(Route.EVENT), "choices": with.call(Route.CHOICE),
		"mysteries": with.call(Route.MYSTERY),
		"encounters": Route.OPEN.reduce(func(out: Dictionary, k: String) -> Dictionary:
			return out.merged({k: with.call(k)}), {}),
		"templates": plan.map(func(e: Dictionary) -> String: return e["template"]),
		"counts": plan.map(func(e: Dictionary) -> int: return int(e["count"]))}


## Bledy phase.route.gen i planow, z ktorych korzysta generator (DB.validate).
static func validate() -> Array[String]:
	var out: Array[String] = []
	if not bool(DB.floors.get("generator", false)):
		return out
	var where := "balance.json phase.route.gen"
	for table in FLOOR_TABLES:
		var rows: Variant = DB.balance.get_value("phase.route.gen.%s" % table, null)
		if not rows is Array or (rows as Array).is_empty():
			out.append("%s.%s: brak wierszy per pietro" % [where, table])
			continue
		for row: Array in rows:
			if table == "battles" and (row.size() != RANGE_SIZE or int(row[0]) < MIN_BATTLES or int(row[1]) < int(row[0])):
				out.append("%s.battles: [min, max], 2 <= min <= max" % where)
			elif table != "battles" and (row.min() < 0.0 or row.max() <= 0.0):
				out.append("%s.%s: wagi >= 0, co najmniej jedna > 0" % [where, table])
	var span: Array = DB.balance.get_value("phase.route.gen.budget_roll", [])
	if span.size() != RANGE_SIZE or float(span[0]) <= 0.0 or float(span[1]) < float(span[0]):
		out.append("%s.budget_roll: [min, max], 0 < min <= max" % where)
	for key: String in ["min_count", "mini_gap_end", "shop.first_wave", "shop.gap", "event.first_wave"]:
		if _num(key) < 1.0:
			out.append("%s.%s musi byc >= 1" % [where, key])
	for key: String in ["last", "mini", "other"]:
		if _num("shop.weights." + key) <= 0.0:
			out.append("%s.shop.weights.%s musi byc > 0" % [where, key])
	if not templates().has(STANDARD):
		out.append("%s.templates: brak '%s'" % [where, STANDARD])
	for id: String in templates():
		var t: Dictionary = templates()[id]
		if float(t.get("weight", 0.0)) <= 0.0 or float(t.get("count_mult", 0.0)) <= 0.0 \
				or SPAWN_FIELDS.any(func(f: String) -> bool: return t.has(f) and float(t[f]) <= 0.0):
			out.append("%s.templates.%s: weight, count_mult i spawn_* > 0" % [where, id])
		if t.has("elite_share") and DB.victim(StringName(str(t.get("elite_weight", "")))) == null:
			out.append("%s.templates.%s: elite_weight – nieznany stwor" % [where, id])
	for i in (DB.floors.get("plans", []) as Array).size():
		var kinds: Array = DB.floors["plans"][i].map(func(e: Dictionary) -> String: return str(e.get("kind", "")))
		if kinds.count(PhaseSystem.KIND_WAVE) < 1 or kinds.count(PhaseSystem.KIND_HORDE) < HORDES:
			out.append("floors.json pietro %d: generator potrzebuje malej fali i dwoch hord" % (i + 1))
	return out
