# Wyscig szczurow (zaklecie rat_race automatu bitewnego) · ROBOCZE. Efekt enemies_brawl_timed {value, every_s,
# duration_s}: przez duration_s zwykle stwory na sali (takze te, ktore wejda w trakcie) nie ida i nie ruszaja Maszyn
# (field.pace -> holds), a co every_s kazdy zadaje value (razy pietro i stan ofiary) najblizszemu koledze. Sam jeden
# tylko stoi. Boss nie bierze udzialu: idzie dalej i nie obrywa.
# Zdarzenia: hall_brawl_started, hall_brawl_hit, hall_brawl_ended; ubytek zycia to trap_hit z effect = spell:<id>.
# Stan = pole BattleReelSystem.brawl.
extends "res://scripts/systems/hall_timed.gd"

const EFFECT: StringName = &"enemies_brawl_timed"
const RoomLayout := preload("res://scripts/systems/room_layout.gd")


## false = poza walka albo nikogo zwyklego na sali.
func start(effect: Dictionary, from: StringName) -> bool:
	if not BattleReelSystem.active() or _crowd().is_empty():
		return false
	var extended := _extend(effect, from)
	EventBus.emit(&"hall_brawl_started", {"duration_s": DB.balance.ticks_to_s(left_ticks), "damage": value,
		"every_s": DB.balance.ticks_to_s(every_ticks), "victims": TrapSystem.ids(_crowd()), "extended": extended,
		"source": source})
	return true


## Stwor bije sie z kolegami, wiec nie idzie i nie rusza Maszyn.
func holds(v: VictimSystem.VictimInst) -> bool:
	return active() and v.boss == &"" and v.dist >= 0.0


## Snapshot battle_reels.brawl.
func to_json() -> Dictionary:
	return {"active": active(), "left_s": DB.balance.ticks_to_s(left_ticks), "damage": value if active() else 0.0,
		"source": source}


## Ciosy padaja naraz: pary sa ustalone, zanim ktokolwiek oberwie.
func _beat() -> void:
	var list := _crowd()
	var pairs: Array = []
	for v: VictimSystem.VictimInst in list:
		var other := _nearest(v, list)
		if other != null:
			pairs.append([v, other])
	if pairs.is_empty():
		return
	EventBus.emit(&"hall_brawl_hit", {"pairs": pairs.map(func(p: Array) -> Array: return TrapSystem.ids(p)),
		"source": source})
	var amount := value * TrapSystem.depth_mult()
	var effect := StringName(source)
	for p: Array in pairs:
		Run.traps.hurt(p[1], amount, null, effect)


func _ended(reason: String, from: String) -> void:
	EventBus.emit(&"hall_brawl_ended", {"reason": reason, "source": from})


static func _crowd() -> Array:
	return Run.chute.waiting().filter(func(v: VictimSystem.VictimInst) -> bool:
		return v.boss == &"" and v.dist >= 0.0)


## Najblizszy inny stwor (remis: wczesniejszy na liscie); bez drog – nastepny w kolejnosci pierscieni.
static func _nearest(v: VictimSystem.VictimInst, list: Array) -> VictimSystem.VictimInst:
	if list.size() <= 1:
		return null
	if v.path_id == &"":
		return list[(list.find(v) + 1) % list.size()]
	var best: VictimSystem.VictimInst = null
	var best_px := INF
	for o: VictimSystem.VictimInst in list:
		var px := RoomLayout.pos(v).distance_to(RoomLayout.pos(o))
		if o != v and px < best_px:
			best = o
			best_px = px
	return best
