# Kto stoi na koncu pietra (28.12.2026; pole PhaseSystem.bosses). Lista: data/bosses.json (DB.bosses). Pietro
# phase.floors.base ma zawsze bossa z puli main (lore, znaki postaci), kazde inne – takze glebia – losowego z puli
# random, bez powtorzen w przebiegu; po wyczerpaniu puli od nowa. Losuje przy wejsciu na pietro strumieniem `bosses`.
# Czas i atak zaleza od rodzaju (mini | main) i pietra; zycie tez, tylko losowy rodzaju mini ma phase.boss.random_hp.
extends RefCounted

const STREAM: StringName = &"bosses"
const POOL_MAIN := "main"
const POOL_RANDOM := "random"
const POOL_MINI := "mini"
const POOLS: Array[String] = [POOL_MAIN, POOL_RANDOM, POOL_MINI]
const FIELDS: Array[String] = ["id", "name_key", "intro_key", "splash", "figure", "pool"]
## Nazwa bossa, ktorego jeszcze nie wylosowano (cel glebi, karta postaci).
const UNKNOWN_KEY := "UI_BOSS_RANDOM_NAME"

## Boss konca pietra `depth` i losowi, ktorzy juz byli w tym przebiegu.
var floor_id: String = ""
var depth: int = 0
var used: Array[String] = []


static func ids(pool: String) -> Array[String]:
	var out: Array[String] = []
	for b: Dictionary in DB.bosses:
		if str(b.get("pool", "")) == pool:
			out.append(str(b["id"]))
	return out


## Tozsamosc dla UI: {id, name_key, intro_key, splash, figure, pool}; nieznane id = puste pola.
static func info(id: String) -> Dictionary:
	var out := {}
	for f in FIELDS:
		out[f] = ""
	for b: Dictionary in DB.bosses:
		if str(b.get("id", "")) == id:
			for f in FIELDS:
				out[f] = str(b.get(f, ""))
	return out


func enter_floor(to: int, main_floor: int) -> void:
	depth = to
	floor_id = ids(POOL_MAIN)[0] if to == main_floor else _draw()


func floor_info() -> Dictionary:
	return info(floor_id)


func _draw() -> String:
	var all := ids(POOL_RANDOM)
	var left := all.filter(func(id: String) -> bool: return not used.has(id))
	if left.is_empty():
		used.clear()
		left = all
	var id: String = left[Rng.randi_range(STREAM, 0, left.size() - 1)]
	used.append(id)
	return id


static func validate(string_keys: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var seen: Array[String] = []
	for b: Variant in DB.bosses:
		if not b is Dictionary:
			out.append("bosses.json: wpis nie jest obiektem")
			continue
		var id := str((b as Dictionary).get("id", ""))
		for f in FIELDS:
			if str((b as Dictionary).get(f, "")) == "":
				out.append("bosses.json '%s': brak pola %s" % [id, f])
		if seen.has(id):
			out.append("bosses.json: id '%s' sie powtarza" % id)
		seen.append(id)
		if not POOLS.has(str((b as Dictionary).get("pool", ""))):
			out.append("bosses.json '%s': pool = main | random | mini" % id)
		for f: String in ["name_key", "intro_key"]:
			var key := str((b as Dictionary).get(f, ""))
			if key != "" and not string_keys.has(key):
				out.append("bosses.json '%s': brak tekstu %s w strings.csv" % [id, key])
	if ids(POOL_MAIN).size() != 1 or ids(POOL_MINI) != ([POOL_MINI] as Array[String]):
		out.append("bosses.json: dokladnie jeden boss main i jeden wpis mini (id mini)")
	if ids(POOL_RANDOM).is_empty():
		out.append("bosses.json: pusta pula random")
	return out
