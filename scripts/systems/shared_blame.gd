# Wspolna wina (zaklecie shared_blame automatu bitewnego) · ROBOCZE. Efekt trap_damage_shared_timed {value, every_s,
# duration_s}: przez duration_s kazda strata zycia od pulapki albo jej umiejetnosci liczy sie tez reszcie sali: value
# tej straty dzieli sie po rowno miedzy pozostale stwory (takze bossa i te poza zasiegiem pulapek). Rachunki zbieraja
# sie i schodza co every_s; to juz obrazenia zaklecia, wiec sie dalej nie dziela, a bossa zostawiaja z 1 punktem.
# Bez podzialu na pietra (strata juz jest z tego pietra). Po czasie schodzi ostatnia porcja.
# Zdarzenia: shared_blame_started, shared_blame_paid, shared_blame_ended; ubytek zycia to trap_hit z effect =
# spell:<id>.
# Stan = pole BattleReelSystem.blame.
extends "res://scripts/systems/hall_timed.gd"

const EFFECT: StringName = &"trap_damage_shared_timed"

## id stwora -> obrazenia do najblizszej porcji.
var owed: Dictionary = {}


## false = poza walka albo pusta sala.
func start(effect: Dictionary, from: StringName) -> bool:
	if not BattleReelSystem.active() or _crowd().is_empty():
		return false
	var extended := _extend(effect, from)
	EventBus.emit(&"shared_blame_started", {"duration_s": DB.balance.ticks_to_s(left_ticks), "share": value,
		"victims": TrapSystem.ids(_crowd()), "extended": extended, "source": source})
	return true


## TrapSystem: pulapka zabrala stworowi `lost` punktow.
func on_hit(v: VictimSystem.VictimInst, lost: int) -> void:
	if not active() or lost <= 0:
		return
	var others := _crowd().filter(func(o: VictimSystem.VictimInst) -> bool: return o != v)
	for o: VictimSystem.VictimInst in others:
		owed[o.id] = float(owed.get(o.id, 0.0)) + lost * value / others.size()


## Snapshot battle_reels.blame.
func to_json() -> Dictionary:
	return {"active": active(), "left_s": DB.balance.ticks_to_s(left_ticks), "share": value if active() else 0.0,
		"source": source}


func _beat() -> void:
	_pay(source)


func _ended(reason: String, from: String) -> void:
	if reason == END_EXPIRED:
		_pay(from)
	owed.clear()
	EventBus.emit(&"shared_blame_ended", {"reason": reason, "source": from})


func _pay(from: String) -> void:
	var bill := owed
	owed = {}
	var list := _crowd().filter(func(v: VictimSystem.VictimInst) -> bool:
		return bill.has(v.id) and (v.boss == &"" or v.hp > 1.0))  # boss na ostatnim punkcie czeka na pulapke
	if list.is_empty():
		return
	EventBus.emit(&"shared_blame_paid", {"victims": TrapSystem.ids(list), "source": from})
	for v: VictimSystem.VictimInst in list:
		Run.traps.hurt(v, float(bill[v.id]), null, StringName(from))


static func _crowd() -> Array:
	return Run.chute.waiting().filter(func(v: VictimSystem.VictimInst) -> bool: return v.dist >= 0.0)
