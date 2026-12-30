# Kto stoi na koncu pietra (28.12.2026; pole PhaseSystem.bosses). Lista: data/bosses.json (DB.bosses). Pietro
# phase.floors.base ma zawsze bossa z puli main (lore, znaki postaci), dno glebi – bossa z puli final swojego rodzaju
# pietra (FloorPath, pole floor_path; autor 30.12.2026), kazde inne – losowego z puli random, bez powtorzen w przebiegu;
# po wyczerpaniu puli od nowa. Losuje przy wejsciu na pietro strumieniem `bosses`, z wagami rodzaju pietra
# (phase.floor_paths.kinds.<rodzaj>.bosses, reszta puli 1). Bossowie glowni (main i final) maja pole achievement.
# Czas i atak zaleza od rodzaju (mini | main) i pietra; zycie tez, tylko losowy rodzaju mini ma phase.boss.random_hp.
extends RefCounted

const STREAM: StringName = &"bosses"
const POOL_MAIN := "main"
const POOL_RANDOM := "random"
const POOL_MINI := "mini"
const POOL_FINAL := "final"
const POOLS: Array[String] = [POOL_MAIN, POOL_FINAL, POOL_RANDOM, POOL_MINI]
const FIELDS: Array[String] = ["id", "name_key", "intro_key", "splash", "figure", "pool"]
## Pola tylko bossow glownych (inni ""): osiagniecie i rodzaj dna.
const EXTRA: Array[String] = ["achievement", "floor_path"]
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


## Boss dna dla rodzaju pietra; "" = nie ma.
static func final_of(path: String) -> String:
	for id in ids(POOL_FINAL):
		if info(id)["floor_path"] == path:
			return id
	return ""


## Boss glowny, liczony do osiagniec.
static func is_main(id: String) -> bool:
	return [POOL_MAIN, POOL_FINAL].has(info(id)["pool"])


## Id umiejetnosci bossa (boss_abilities/<id>.gd): pole ability albo wlasne id.
static func ability_of(id: String) -> String:
	for b: Dictionary in DB.bosses:
		if str(b.get("id", "")) == id:
			return str(b.get("ability", id))
	return id


## Tozsamosc dla UI: {id, name_key, intro_key, splash, figure, pool, achievement, floor_path}; nieznane id = puste pola.
static func info(id: String) -> Dictionary:
	var out := {}
	for f in FIELDS + EXTRA:
		out[f] = ""
	for b: Dictionary in DB.bosses:
		if str(b.get("id", "")) == id:
			for f in FIELDS + EXTRA:
				out[f] = str(b.get(f, ""))
	return out


## `path` – rodzaj pietra (FloorPath, "" = bez rodzaju), `last` – to dno glebi.
func enter_floor(to: int, main_floor: int, path: String = "", last: bool = false) -> void:
	depth = to
	if to == main_floor:
		floor_id = ids(POOL_MAIN)[0]
	elif last and final_of(path) != "":
		floor_id = final_of(path)
	else:
		floor_id = _draw(path)


func floor_info() -> Dictionary:
	return info(floor_id)


func _draw(path: String) -> String:
	var all := ids(POOL_RANDOM)
	var left := all.filter(func(id: String) -> bool: return not used.has(id))
	if left.is_empty():
		used.clear()
		left = all
	var likes: Dictionary = DB.balance.get_value("phase.floor_paths.kinds.%s.bosses" % path, {}) if path != "" else {}
	var id := str(Rng.pick_weighted(STREAM, left, left.map(func(b: String) -> float: return float(likes.get(b, 1.0)))))
	used.append(id)
	return id


static func validate(string_keys: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var seen: Array[String] = []
	var goals: Array[String] = []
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
			out.append("bosses.json '%s': pool = main | final | random | mini" % id)
		var goal := str((b as Dictionary).get("achievement", ""))
		if is_main(id) != (goal != "") or (goal != "" and goals.has(goal)):
			out.append("bosses.json '%s': achievement maja tylko main i final, kazdy inne" % id)
		goals.append(goal)
		if not seen.has(ability_of(id)) and not DB.bosses.any(func(o: Variant) -> bool:
				return o is Dictionary and str((o as Dictionary).get("id", "")) == ability_of(id)):
			out.append("bosses.json '%s': ability '%s' – nie ma takiego bossa" % [id, ability_of(id)])
		for f: String in ["name_key", "intro_key"]:
			var key := str((b as Dictionary).get(f, ""))
			if key != "" and not string_keys.has(key):
				out.append("bosses.json '%s': brak tekstu %s w strings.csv" % [id, key])
	if ids(POOL_MAIN).size() != 1 or ids(POOL_MINI) != ([POOL_MINI] as Array[String]):
		out.append("bosses.json: dokladnie jeden boss main i jeden wpis mini (id mini)")
	if ids(POOL_RANDOM).is_empty():
		out.append("bosses.json: pusta pula random")
	return out
