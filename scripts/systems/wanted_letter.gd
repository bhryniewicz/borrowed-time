# List gonczy (decyzja autora 30.12.2026; symbol `wanted` automatu przygotowawczego, linia 3×): w najblizszej fali albo
# hordzie idzie dodatkowo elitarny stwor – rodzaj sal „elite” tego pietra (CreaturePool.elite), zycie × hp_mult, a po
# zabiciu lup = jego wycena × loot_mult (pula fali WaveLoot, zrodlo wanted, wiec wchodzi po fali).
# Listy czekaja do max_waiting; nadmiarowy placi od razu `over`. Start wpisu planu zuzywa wszystkie: kazdy to jeden
# stwor na poczatku Run.chute.spawns ({weight, path_id, wanted: true}). Liczby: balance.json reels.wanted (ROBOCZE).
# Zdarzenia: wanted_posted (list wpadl), wanted_arrived (stwor wszedl na sale), enemy_killed.wanted_pay.
# Stan = pole PhaseSystem.wanted (zapis zycia: SaveCodec); snapshot run.phase.wanted.
extends RefCounted

const Pool := preload("res://scripts/systems/creature_pool.gd")
const SOURCE: StringName = &"wanted"

## Listy czekajace na najblizsza fale.
var waiting: int = 0


static func _num(key: String) -> float:
	return float(DB.balance.get_value("reels.wanted.%s" % key, 0.0))


static func hp_mult() -> float:
	return _num("hp_mult")


## n nowych listow -> reels_spun.wanted {added, waiting, over (listy ponad limit), over_pay {waluta: ile}}; {} = n 0.
func add(n: int) -> Dictionary:
	if n <= 0:
		return {}
	var added := clampi(int(_num("max_waiting")) - waiting, 0, n)
	waiting += added
	var over := n - added
	var pay := {}
	if over > 0:
		pay[str(DB.balance.get_value("reels.wanted.over.currency", ""))] = over * int(_num("over.amount"))
	return {"added": added, "waiting": waiting, "over": over, "over_pay": pay}


func announce(letters: Dictionary) -> void:
	if not letters.is_empty():
		EventBus.emit(&"wanted_posted", letters.duplicate(true))


## Start wpisu planu: listy zamieniaja sie w wpisy Run.chute.spawns. Zwraca, ile stworow doszlo.
func enter() -> int:
	var n := waiting
	waiting = 0
	var paths: Array = Run.phase.entry().get("paths", [])
	for _i in n:
		Run.chute.spawns.push_front({"weight": String(_kind()), "wanted": true,
			"path_id": PhaseSystem.WavePaths.pick(paths) if not paths.is_empty() else ""})
	return n


static func _kind() -> StringName:
	var id := StringName(Pool.elite(Run.phase.depth, ""))
	return id if DB.victim(id) != null else Run.victims.roll_weight(false)


static func make(weight: StringName) -> VictimSystem.VictimInst:
	var v := Run.victims.roll_victim_as(weight)
	v.wanted = true
	return v


## Lup za zabicie {waluta: ile}; {} = to nie stwor z listu.
static func pay(v: VictimSystem.VictimInst) -> Dictionary:
	var out := {}
	if not v.wanted:
		return out
	for row: Array in [[&"blood", v.blood], [&"souls", v.souls]]:
		var n := roundi(int(row[1]) * _num("loot_mult"))
		if n > 0:
			out[String(row[0])] = n
			Run.phase.loot.add(row[0], n, SOURCE)
	return out


func to_json() -> Dictionary:
	return {"waiting": waiting, "max": int(_num("max_waiting")), "hp_mult": hp_mult(), "loot_mult": _num("loot_mult")}


## Bledy reels.wanted (DB.validate).
static func validate() -> Array[String]:
	var out: Array[String] = []
	for k: String in ["max_waiting", "hp_mult", "loot_mult", "over.amount"]:
		if _num(k) < 1.0:
			out.append("balance.json reels.wanted.%s musi byc >= 1" % k)
	if not BattleReelSystem.CURRENCIES.has(str(DB.balance.get_value("reels.wanted.over.currency", ""))):
		out.append("balance.json reels.wanted.over.currency: nieznana waluta")
	return out
