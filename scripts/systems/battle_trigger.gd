# Wyzwalanie zaklec automatu bitewnego (autor 27.12.2026). Domyslnie (auto) komora, ktora zbierze prog, rzuca zaklecie
# sama w tym samym kreceniu. Gdy gracz ma WSZYSTKIE czesci battle_reels.manual.parts (efekt battle_manual_part {part}
# z towaru Sklepu albo perka; ta sama czesc z dwoch zrodel liczy sie raz), tryb = manual: pelna komora zostaje gotowa
# (ready) i czeka na akcje battle_cast {spell}. Sila rzutu ustala sie w chwili zapelnienia i nie przekracza limitu
# ladunkow (bazowo 1), nadwyzka ponad prog przepada (battle_reels.storage); kolejne symbole gotowego
# zaklecia przepadaja. Gotowe komory zyja tak dlugo jak ladunki (BattleReelSystem.reset_meters).
# Utrata czesci = powrot do auto: gotowe rzucaja sie same (w walce od razu, inaczej przy najblizszym kreceniu).
# Tryb linii nie ma komor, wiec jest zawsze auto.
# Czesci: EffectSystem.battle_parts; stan = pole BattleReelSystem.trigger (zapis: SaveCodec).
extends RefCounted

const EFFECT: StringName = &"battle_manual_part"
const ACTION: StringName = &"battle_cast"
const WHY_NOT_READY: StringName = &"not_ready"
const MODE_AUTO := "auto"
const MODE_MANUAL := "manual"
## Kto rzucil (spell_cast.trigger): komora sama albo gracz (battle_cast).
const BY_AUTO := "auto"
const BY_MANUAL := "manual"

## Gotowe komory: id zaklecia -> {count, overload}.
var ready: Dictionary = {}
## Czesci przy ostatnim announce().
var known: Array[String] = []


## Wymagane czesci (id), kolejnosc z danych.
static func parts() -> Array[String]:
	var out: Array[String] = []
	for p: Variant in DB.balance.get_value("battle_reels.manual.parts", []):
		out.append(str(p))
	return out


static func has_part(part: String) -> bool:
	return Run.effects.battle_parts.any(func(p: Dictionary) -> bool: return str(p["part"]) == part)


static func owned() -> Array[String]:
	return parts().filter(has_part)


static func manual() -> bool:
	return mode() == MODE_MANUAL


static func mode() -> String:
	return _mode_with(owned().size())


## Pelna komora czeka na gracza.
func hold(id: String, count: int, overload: bool) -> void:
	ready[id] = {"count": count, "overload": overload}


## Przycina gotowe rzuty do limitu ladunkow (jeden ladunek nie ma przeladowania).
func limit(most: int) -> void:
	for id: String in ready:
		ready[id]["count"] = mini(int(ready[id]["count"]), most)
		ready[id]["overload"] = bool(ready[id]["overload"]) and most > 1


func is_ready(id: String) -> bool:
	return ready.has(id)


## Zdejmuje gotowe zaklecia z podanych komor (w tej kolejnosci): [{id, count, lines [], overload}].
func take(ids: Array[String]) -> Array:
	var out: Array = []
	for id in ids:
		if ready.has(id):
			out.append({"id": id, "count": int(ready[id]["count"]), "lines": [],
				"overload": bool(ready[id]["overload"])})
			ready.erase(id)
	return out


## Zmienily sie posiadane czesci -> battle_trigger_changed. true = gotowe komory nie maja juz na co czekac.
func announce() -> bool:
	var now := owned()
	if now == known:
		return false
	var prev := _mode_with(known.size())
	known = now
	EventBus.emit(&"battle_trigger_changed", {"mode": mode(), "prev": prev, "parts": now.duplicate(),
		"have": now.size(), "need": parts().size()})
	return not manual() and not ready.is_empty()


## Snapshot battle_reels.trigger.
static func to_json() -> Dictionary:
	return {"mode": mode(), "parts": parts().map(func(id: String) -> Dictionary:
		return {"id": id, "have": has_part(id)})}


static func _mode_with(have: int) -> String:
	var need := parts().size()
	return MODE_MANUAL if need > 0 and have == need and BattleReelSystem.collects() else MODE_AUTO


## Bledy battle_reels.manual (DB.validate).
static func validate() -> Array[String]:
	var out: Array[String] = []
	var seen := {}
	for p in parts():
		if p == "" or seen.has(p):
			out.append("balance.json battle_reels.manual.parts: puste albo powtorzone id")
		seen[p] = true
	return out


## Bledy jednego efektu battle_manual_part.
static func validate_effect(effect: Dictionary) -> Array[String]:
	var part := str(effect.get("part", ""))
	if parts().has(part):
		return []
	return ["%s: czesc '%s' spoza battle_reels.manual.parts" % [EFFECT, part]]
