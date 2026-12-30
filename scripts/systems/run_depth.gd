# Dlugosc przebiegu (autor 27.12.2026): phase.floors.base pieter ma kazdy przebieg, a na ostatnim z nich stoi boss
# glowny. Pierwsze pokonanie go DANA POSTACIA otwiera jej na stale glebie do phase.floors.deep, gdzie czeka mocniejszy
# (phase.boss.deep_hp_mult). JEDYNE miejsce, ktore czyta phase.floors. Stan przebiegu: PhaseSystem.depths_total,
# deep_open, main_bosses. Wszystko, co trwale, wynika z pieczatek Meta.boss_stamps {postac: {pietro: ile razy}}:
# glebia (is_open), poziom ukonczenia klasy (done_level) i wyzsze poziomy trudnosci (all_beaten – DifficultySystem).
# Wpis lore: tekst LORE_BOSS_<pietro>.
extends RefCounted

const Moves := preload("res://scripts/systems/floor_moves.gd")
const BossPool := preload("res://scripts/systems/boss_pool.gd")
const Difficulty := preload("res://scripts/systems/difficulty_system.gd")
const LORE_KEY_FMT := "LORE_BOSS_%d"


## Pietra kazdego przebiegu.
static func base() -> int:
	return maxi(1, int(DB.balance.get_value("phase.floors.base", 1)))


## Dno przebiegu z odblokowana glebia.
static func deep() -> int:
	return maxi(base(), int(DB.balance.get_value("phase.floors.deep", 1)))


## Pietra z bossem glownym, od gory.
static func boss_floors() -> Array[int]:
	var out: Array[int] = [base()]
	if deep() > base():
		out.append(deep())
	return out


## Ile razy postac `who` pokonala bossa pietra `at`.
static func beaten(who: StringName, at: int) -> int:
	var by: Dictionary = Meta.boss_stamps.get(String(who), {})
	return int(by.get(str(at), 0))


## Glebia otwarta dla tej postaci.
static func is_open(who: StringName) -> bool:
	return deep() > base() and beaten(who, base()) > 0


## Poziom ukonczenia klasy: ilu roznych bossow glownych padlo (0 – boss_floors().size()).
static func done_level(who: StringName) -> int:
	return boss_floors().filter(func(at: int) -> bool: return beaten(who, at) > 0).size()


static func all_beaten(who: StringName) -> bool:
	return done_level(who) >= boss_floors().size()


## Bossowie glowni dla karty postaci: [{depth, name (pietro), boss_name, times}].
static func bosses_json(who: StringName) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for at in boss_floors():
		var g := goal(at)
		out.append({"depth": at, "name": g["name"], "boss_name": g["boss_name"], "times": beaten(who, at)})
	return out


## Mnoznik zycia bossa glownego na pietrze `depth`.
static func boss_hp_mult(depth: int) -> float:
	return float(DB.balance.get_value("phase.boss.deep_hp_mult", 1.0)) if depth > base() else 1.0


## Czas bossa glownego dla zegara pietra `left_s` (0 = brak wlasnego czasu). Pelne sekundy za zapas tylko, gdy
## boss_surplus jest w phase.time_sources.
static func boss_time_s(left_s: float) -> float:
	var limit := float(DB.balance.get_value("phase.boss.limit_s.main", 0.0))
	var per := float(DB.balance.get_value("phase.boss.surplus_s_per_time_s", 0.0))
	if limit <= 0.0 or per <= 0.0 or not PhaseSystem.time_allowed(PhaseSystem.SOURCE_BOSS_SURPLUS):
		return limit
	return maxf(limit, minf(limit + floorf(left_s / per), float(DB.balance.get_value("phase.boss.limit_max_s", 0.0))))


## Pietro z bossem glownym, do ktorego prowadzi pietro `depth`. Kto stoi na dnie, zalezy od rodzaju pietra
## (FloorPath) – nazwy jeszcze nie ma.
static func goal(depth: int) -> Dictionary:
	var at := base() if depth <= base() else deep()
	var name := str(BossPool.info(BossPool.POOL_MAIN)["name_key"]) if at == base() else BossPool.UNKNOWN_KEY
	return {"depth": at, "name": Moves.name_key(at), "boss": String(PhaseSystem.BOSS_MAIN),
		"boss_name": name}


## Co czeka pod pietrem `depth`: {depth, name (klucz tekstu), boss (mini|main), locked (glebia zamknieta), goal};
## {} = to juz dno.
static func ahead(depth: int, deep_open: bool) -> Dictionary:
	var to := depth + 1
	if to > deep():
		return {}
	var at := goal(to)
	return {"depth": to, "name": Moves.name_key(to), "locked": to > base() and not deep_open, "goal": at,
		"boss": String(PhaseSystem.BOSS_MAIN if to == int(at["depth"]) else PhaseSystem.BOSS_MINI)}


static func to_json(deep_open: bool) -> Dictionary:
	return {"base": base(), "deep": deep(), "deep_open": deep_open}


## Rozliczenie zycia (LevelSystem.settle): pokonani bossowie glowni -> Meta.main_bosses_beaten (osiagniecia),
## pieczatki za bossow glownych tej postaci ->
## summary.unlocked_floors {from, to, lore_key, character} ({} = nic nowego; depth_unlocked) i
## summary.unlocked_difficulties [id] (poziomy trudnosci otwarte dla niej wlasnie teraz).
## summary.floors_news = pierwsze takie odblokowanie w calej grze (Meta.floors_announced): punkt na raporcie
## i telefon z Kadr.
static func settle(summary: Dictionary, main_bosses: Array[int]) -> void:
	var who := Run.character
	var was_open := is_open(who)
	var locked := Difficulty.locked_ids(who)
	summary["unlocked_floors"] = {}
	summary["floors_news"] = false
	for b: Dictionary in Run.phase.beaten_bosses if Run.phase != null else []:
		if BossPool.is_main(str(b["id"])):
			Meta.main_bosses_beaten[str(b["id"])] = int(Meta.main_bosses_beaten.get(str(b["id"]), 0)) + 1
	var by: Dictionary = Meta.boss_stamps.get(String(who), {})
	for at in main_bosses:
		by[str(at)] = int(by.get(str(at), 0)) + 1
		Meta.boss_stamps[String(who)] = by
	var still := Difficulty.locked_ids(who)
	summary["unlocked_difficulties"] = locked.filter(func(id: String) -> bool: return not still.has(id))
	if was_open or not is_open(who):
		return
	summary["unlocked_floors"] = {"from": base() + 1, "to": deep(), "lore_key": LORE_KEY_FMT % base(),
		"character": String(who)}
	summary["floors_news"] = not Meta.floors_announced
	Meta.floors_announced = true
	EventBus.emit(&"depth_unlocked", (summary["unlocked_floors"] as Dictionary).merged({"boss_floor": base()}))


## Bledy phase.floors (PhaseSystem.Checks).
static func validate() -> Array[String]:
	var out: Array[String] = []
	var from := int(DB.balance.get_value("phase.floors.base", 0))
	var to := int(DB.balance.get_value("phase.floors.deep", 0))
	if from < 1 or to < from:
		out.append("balance.json phase.floors: 1 <= base <= deep")
	for key: String in ["plans", "name_keys"]:
		if (DB.floors.get(key, []) as Array).size() < to:
			out.append("floors.json %s: mniej wpisow niz phase.floors.deep (%d)" % [key, to])
	return out
