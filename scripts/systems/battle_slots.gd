# Sloty zaklec automatu bitewnego (autor 29.12.2026): battle_reels.slots.total miejsc, z nich slots.open dostepnych od
# poczatku, reszta zablokowana. Kazde zrodlo efektu battle_slot_unlock (towar Sklepu albo perk) otwiera nastepny slot
# do konca zlecenia; utrata zrodla znow go zamyka. Stan: EffectSystem.battle_slots, zmiana -> battle_slots_changed.
# Zaklecia (BattleReelSystem.meter_ids) zajmuja sloty po kolei; otwarty slot bez zaklecia jest pusty.
extends RefCounted

const EFFECT: StringName = &"battle_slot_unlock"
const WHY_LOCKED: StringName = &"spell_slot_locked"


static func total() -> int:
	return int(_cfg("total"))


## Ile slotow jest dostepnych (z danych i z efektow).
static func open_count() -> int:
	return mini(total(), int(_cfg("open")) + _unlocks())


## Snapshot battle_reels.slots: [{index (od 0), spell_id (null = pusty), locked, why ("" = dostepny)}].
static func to_json() -> Array:
	var ids := BattleReelSystem.meter_ids()
	var opened := open_count()
	return range(total()).map(func(i: int) -> Dictionary:
		var locked := i >= opened
		return {"index": i, "spell_id": ids[i] if i < ids.size() and not locked else null, "locked": locked,
			"why": String(WHY_LOCKED) if locked else ""})


## Bledy battle_reels.slots (DB.validate).
static func validate() -> Array[String]:
	var out: Array[String] = []
	if int(_cfg("open")) < 1 or total() < int(_cfg("open")):
		out.append("balance.json battle_reels.slots: 1 <= open <= total")
	if BattleReelSystem.meter_ids().size() > int(_cfg("open")):
		out.append("balance.json battle_reels.symbols: wiecej zaklec z waga > 0 niz slots.open")
	return out


## Jedno zrodlo = jeden slot, nawet gdy nalozylo efekt dwa razy.
static func _unlocks() -> int:
	var seen := {}
	if Run.effects != null:
		for s: Dictionary in Run.effects.battle_slots:
			seen[StringName(str(s["source"]))] = true
	return seen.size()


static func _cfg(key: String) -> Variant:
	return DB.balance.get_value("battle_reels.slots.%s" % key, 0)
