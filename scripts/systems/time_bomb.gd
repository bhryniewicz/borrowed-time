# Tykacz: stwor z budzikiem na plecach (VictimDef.reach_effect steal_time). Kradnie czas dopiero przy Maszynie
# (reach_effects.gd) i sam nie odchodzi: chodzi po sali, az zginie (autor 27.12.2026). Smierc zabiera kill_time_s z
# zegara pietra (dzis 0 = nic) -> time_bomb_exploded. Boss nigdy nie niesie bomby.
extends RefCounted

const RoomLayout := preload("res://scripts/systems/room_layout.gd")
const Reach := preload("res://scripts/systems/reach_effects.gd")
## sand_removed.source i sand_changed.reason przy smierci.
const SOURCE: StringName = &"time_bomb"


static func def_of(v: VictimSystem.VictimInst) -> VictimDef:
	return DB.victim(v.weight_id) as VictimDef


static func has_bomb(v: VictimSystem.VictimInst) -> bool:
	var def := def_of(v)
	return v.boss == &"" and def != null and def.steals_time()


## Po enemy_killed.
static func on_killed(v: VictimSystem.VictimInst, ring: int, cause: StringName) -> void:
	if not has_bomb(v):
		return
	var taken := Hourglass.remove_sand(DB.balance.s_to_ticks(def_of(v).kill_time_s), SOURCE)
	EventBus.emit(&"time_bomb_exploded", {"victim": v.id, "ring": ring, "weight": String(v.weight_id),
		"cause": String(cause), "lost_s": DB.balance.ticks_to_s(taken), "sand_s": Hourglass.sand_s(),
		"depth": Run.phase.depth}.merged(RoomLayout.where(v)))


## Pole bomb stwora w snapshot ({} = bez bomby).
static func json(v: VictimSystem.VictimInst) -> Dictionary:
	if not has_bomb(v):
		return {}
	return {"kill_time_s": def_of(v).kill_time_s,
		"steal_s": float(DB.balance.get_value("phase.reach.%s.steal_s" % Reach.STEAL, 0.0)),
		"every_s": float(DB.balance.get_value("phase.reach.%s.every_s" % Reach.STEAL, 0.0))}
