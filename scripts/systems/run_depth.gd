# Dlugosc przebiegu (autor 27.12.2026): phase.floors.base pieter ma kazdy przebieg, a na ostatnim z nich stoi boss
# glowny. Pierwsze pokonanie go otwiera na stale glebie do phase.floors.deep (Meta.deep_unlocked), gdzie czeka
# mocniejszy (phase.boss.deep_hp_mult). JEDYNE miejsce, ktore czyta phase.floors. Stan przebiegu:
# PhaseSystem.depths_total, deep_open, main_bosses. Pieczatki bossow: Meta.boss_stamps {pietro: ile razy}, wpis lore:
# tekst LORE_BOSS_<pietro>.
extends RefCounted

const Moves := preload("res://scripts/systems/floor_moves.gd")
const BossCard := preload("res://scripts/systems/boss_card.gd")
const LORE_KEY_FMT := "LORE_BOSS_%d"


## Pietra kazdego przebiegu.
static func base() -> int:
	return maxi(1, int(DB.balance.get_value("phase.floors.base", 1)))


## Dno przebiegu z odblokowana glebia.
static func deep() -> int:
	return maxi(base(), int(DB.balance.get_value("phase.floors.deep", 1)))


## Mnoznik zycia bossa glownego na pietrze `depth`.
static func boss_hp_mult(depth: int) -> float:
	return float(DB.balance.get_value("phase.boss.deep_hp_mult", 1.0)) if depth > base() else 1.0


## Pietro z bossem glownym, do ktorego prowadzi pietro `depth`.
static func goal(depth: int) -> Dictionary:
	var at := base() if depth <= base() else deep()
	return {"depth": at, "name": Moves.name_key(at), "boss": String(PhaseSystem.BOSS_MAIN),
		"boss_name": BossCard.NAME_KEY_FMT % String(PhaseSystem.BOSS_MAIN).to_upper()}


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


## Rozliczenie zycia (LevelSystem.settle): pieczatki za bossow glownych i pierwsze otwarcie glebi ->
## summary.unlocked_floors {from, to, lore_key} ({} = nic nowego), depth_unlocked.
static func settle(summary: Dictionary, main_bosses: Array[int]) -> void:
	summary["unlocked_floors"] = {}
	for at in main_bosses:
		Meta.boss_stamps[str(at)] = int(Meta.boss_stamps.get(str(at), 0)) + 1
	if main_bosses.is_empty() or Meta.deep_unlocked or deep() <= base():
		return
	Meta.deep_unlocked = true
	summary["unlocked_floors"] = {"from": base() + 1, "to": deep(), "lore_key": LORE_KEY_FMT % base()}
	EventBus.emit(&"depth_unlocked", (summary["unlocked_floors"] as Dictionary).merged({"boss_floor": base()}))


## Bledy phase.floors (PhaseSystem.validate).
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
