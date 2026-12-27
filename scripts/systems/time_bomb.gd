# Tykacz (26.12.2026): stwor z bomba zegarowa na plecach (VictimDef.kill_time_s > 0). Zabity zabiera kill_time_s z
# zegara pietra -> time_bomb_exploded; nie zabity przez leave_s od dojscia do pulapki odchodzi za darmo -> enemy_left
# (wolny pierscien, nie liczy sie jako zabity). Inne stwory nie odchodza: stoja do smierci.
# Decyzja: akcja spare_enemy {victim} przelacza przepuszczanie – pulapki i zaklecia omijaja takiego stwora, ale on
# dalej bije pulapke i zajmuje pierscien. Przytrzymany nie odlicza odejscia. Boss nigdy nie niesie bomby.
extends RefCounted

const RoomLayout := preload("res://scripts/systems/room_layout.gd")
const KIND: StringName = &"trap"
const ACTION_SPARE: StringName = &"spare_enemy"
## sand_removed.source i sand_changed.reason.
const SOURCE: StringName = &"time_bomb"


static func def_of(v: VictimSystem.VictimInst) -> VictimDef:
	return DB.victim(v.weight_id) as VictimDef


static func has_bomb(v: VictimSystem.VictimInst) -> bool:
	var def := def_of(v)
	return v.boss == &"" and def != null and def.kill_time_s > 0.0


## Ladowanie na pierscieniu (TrapSystem.arm).
static func arm(v: VictimSystem.VictimInst) -> void:
	if has_bomb(v):
		v.leave_left = DB.balance.s_to_ticks(def_of(v).leave_s)


## Jeden tick walki: kto wystal swoje, odchodzi.
static func tick() -> void:
	for v: VictimSystem.VictimInst in Run.chute.waiting():
		if not has_bomb(v) or v.walk_left > 0.0 or v.is_held():
			continue
		v.leave_left -= 1
		if v.leave_left <= 0:
			var ring := Run.chute.ring_of(v.id)
			Run.chute.take(v.id)
			EventBus.emit(&"enemy_left", {"victim": v.id, "ring": ring, "weight": String(v.weight_id),
				"spared": v.spared, "hp": TrapSystem.points(v), "hp_max": v.hp_max}.merged(RoomLayout.where(v)))


## Po enemy_killed.
static func on_killed(v: VictimSystem.VictimInst, ring: int, cause: StringName) -> void:
	if not has_bomb(v):
		return
	var taken := Hourglass.remove_sand(DB.balance.s_to_ticks(def_of(v).kill_time_s), SOURCE)
	EventBus.emit(&"time_bomb_exploded", {"victim": v.id, "ring": ring, "weight": String(v.weight_id),
		"cause": String(cause), "lost_s": DB.balance.ticks_to_s(taken), "sand_s": Hourglass.sand_s(),
		"depth": Run.phase.depth}.merged(RoomLayout.where(v)))


## spare_enemy na kazdego Tykacza na sali.
static func actions() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not Run.phase.is_fighting():
		return out
	for v: VictimSystem.VictimInst in Run.chute.waiting():
		if has_bomb(v):
			out.append({"id": ACTION_SPARE, "kind": KIND, "params": {"victim": v.id}, "cost": {}, "enabled": true,
				"why_disabled": &"", "label_key": "ACTION_SPARE_ENEMY", "preview": json(v)})
	return out


static func toggle(victim_id: int) -> Dictionary:
	var v := Run.chute.victim_at_ring(victim_id)
	v.spared = not v.spared
	EventBus.emit(&"enemy_spared", {"victim": v.id, "spared": v.spared, "leave_s": DB.balance.ticks_to_s(v.leave_left)})
	return {"victim": v.id, "spared": v.spared}


## Pole bomb stwora w snapshot ({} = bez bomby).
static func json(v: VictimSystem.VictimInst) -> Dictionary:
	if not has_bomb(v):
		return {}
	return {"kill_time_s": def_of(v).kill_time_s, "leave_s": DB.balance.ticks_to_s(v.leave_left), "spared": v.spared}
