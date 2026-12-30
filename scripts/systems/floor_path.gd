# Sciezka pieter pod pietrem base (autor 30.12.2026; pole PhaseSystem.paths): kazde glebsze pietro ma rodzaj –
# hell | nimbus | sulphur | wander (zwykle). Dno (Depth.deep) stawia bossa swojego rodzaju (data/bosses.json, pula
# final, pole floor_path), pietra po drodze – losowego, z wagami `bosses` rodzaju (BossPool).
# Rodzaj losuje sie przy zejsciu strumieniem `floor_path`; szanse (options) gracz widzi wczesniej –
# run.phase.ahead.paths i offer.paths. Wynikaja z tego, co juz wybral i przeszedl:
#   waga = weight + per_floor × pietra tego rodzaju za nami + per_deal × umowy z firma `firm` (takze uniewaznione).
# final_needs_floor: na dnie tylko, gdy gracz byl juz na pietrze tego rodzaju (bez piekla po drodze nie ma Lucyfera).
# Liczby: balance.json phase.floor_paths (kolejnosc wpisow = kolejnosc na liscie).
extends RefCounted

const Depth := preload("res://scripts/systems/run_depth.gd")
const BossPool := preload("res://scripts/systems/boss_pool.gd")
const PATH := "phase.floor_paths.kinds"
const STREAM: StringName = &"floor_path"
const PCT := 100
const NUMBERS: Array[String] = ["weight", "per_floor", "per_deal"]

## Rodzaje przebytych pieter pod base, od gory; ostatni = biezace pietro.
var walked: Array[String] = []


static func kinds() -> Dictionary:
	return DB.balance.get_value(PATH, {})


## Rodzaj zwyklych pieter.
static func plain() -> String:
	return str(DB.balance.get_value("phase.floor_paths.plain", ""))


static func name_key(id: String) -> String:
	return str((kinds().get(id, {}) as Dictionary).get("name_key", ""))


## Rodzaj biezacego pietra; "" = pietra do base wlacznie.
func current() -> String:
	return "" if walked.is_empty() else walked.back()


func _weight(id: String, to: int) -> float:
	var k: Dictionary = kinds()[id]
	var been := walked.count(id)
	if to >= Depth.deep() and bool(k.get("final_needs_floor", false)) and been == 0:
		return 0.0
	var firm := str(k.get("firm", ""))
	var deals := 0 if firm == "" else Run.side_deals.signed_with(firm)
	return float(k["weight"]) + float(k["per_floor"]) * been + float(k["per_deal"]) * deals


## Mozliwe rodzaje pietra `to` przy dzisiejszych wyborach: [{id, name_key, chance (0–1), pct (calkowite, suma 100),
## boss (id bossa dna; na innych pietrach "", bo losowy), boss_name}]; [] = pietro nie ma rodzaju.
func options(to: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if to <= Depth.base() or to > Depth.deep():
		return out
	var total := 0.0
	for id: String in kinds():
		var w := _weight(id, to)
		if w <= 0.0:
			continue
		total += w
		var boss := BossPool.final_of(id) if to == Depth.deep() else ""
		out.append({"id": id, "name_key": name_key(id), "chance": w, "boss": boss,
			"boss_name": "" if boss == "" else str(BossPool.info(boss)["name_key"])})
	for o in out:
		o["chance"] = float(o["chance"]) / total
	_add_percents(out)
	return out


## Calkowite procenty o sumie 100: reszta idzie do najwiekszych ulamkow.
static func _add_percents(list: Array[Dictionary]) -> void:
	var left := PCT
	for o in list:
		o["pct"] = floori(float(o["chance"]) * PCT)
		left -= int(o["pct"])
	var order := range(list.size())
	order.sort_custom(func(a: int, b: int) -> bool:
		var fa := float(list[a]["chance"]) * PCT - int(list[a]["pct"])
		var fb := float(list[b]["chance"]) * PCT - int(list[b]["pct"])
		return a < b if is_equal_approx(fa, fb) else fa > fb)
	for i: int in order.slice(0, left):
		list[i]["pct"] += 1


## Zejscie na pietro `to`: losuje jego rodzaj; "" = pietro bez rodzaju.
func walk(to: int) -> String:
	var list := options(to)
	if list.is_empty():
		return ""
	var id := str(Rng.pick_weighted(STREAM, list.map(func(o: Dictionary) -> String: return o["id"]),
		list.map(func(o: Dictionary) -> float: return o["chance"])))
	walked.append(id)
	return id


## Zycie zapisane przed sciezkami: glebsze pietra za nami byly zwykle.
func fill(depth: int) -> void:
	while walked.size() < depth - Depth.base():
		walked.push_front(plain())


## Bledy phase.floor_paths (DB.validate).
static func validate(string_keys: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var where := "balance.json " + PATH
	var firms: Array = (DB.side_deals.get("firms", []) as Array).map(func(f: Dictionary) -> String: return str(f["id"]))
	for id: String in kinds():
		var k: Dictionary = kinds()[id]
		for key in NUMBERS:
			if float(k.get(key, -1.0)) < 0.0:
				out.append("%s.%s.%s musi byc >= 0" % [where, id, key])
		if not string_keys.has(name_key(id)):
			out.append("%s.%s: brak tekstu '%s' w strings.csv" % [where, id, name_key(id)])
		if str(k.get("firm", "")) != "" and not firms.has(str(k["firm"])):
			out.append("%s.%s: nieznana firma '%s'" % [where, id, k["firm"]])
		if BossPool.final_of(id) == "":
			out.append("bosses.json: brak bossa z puli final dla floor_path '%s'" % id)
		var bosses: Dictionary = k.get("bosses", {})
		for boss: String in bosses:
			if not BossPool.ids(BossPool.POOL_RANDOM).has(boss) or float(bosses[boss]) <= 0.0:
				out.append("%s.%s.bosses.%s: boss z puli random, waga > 0" % [where, id, boss])
	var free: Dictionary = kinds().get(plain(), {})
	if float(free.get("weight", 0.0)) <= 0.0 or bool(free.get("final_needs_floor", false)):
		out.append("balance.json phase.floor_paths.plain: rodzaj z waga > 0, bez final_needs_floor")
	return out
