# Stwory wezwane przez bossa (ctx spawn_creature, creature, remove_creature): po id, takze zanim wejda. Czekajacy to
# wpis Run.chute.spawns z polami id i hp. Bez stanu.
extends RefCounted

const RoomLayout := preload("res://scripts/systems/room_layout.gd")
## Czeka w kolejce na wolny pierscien / na sali / w areszcie pulapki / nie ma go (zabity albo zabrany).
const WAITING := "waiting"
const OUT := "out"
const JAILED := "jailed"
const GONE := "gone"


## Pierwszy wpis kolejki dostaje id i zycie; zwraca id.
static func name_first(hp: float) -> int:
	var id := Run.victims.next_id
	Run.victims.next_id += 1
	(Run.chute.spawns[0] as Dictionary).merge({"id": id, "hp": hp}, true)
	return id


## {id, state: waiting|out|jailed|gone, hp, hp_max, path_id, x, y}; zycie i miejsce tylko w out i jailed, path_id tez
## w waiting; pietro bez drog: bez path_id, x i y.
static func info(id: int) -> Dictionary:
	var v := Run.chute.victim_at_ring(id)
	var state := OUT
	if v == null:
		v = _in_jail(id).get("victim", null)
		state = JAILED
	if v != null:
		return {"id": id, "state": state, "hp": TrapSystem.points(v), "hp_max": v.hp_max}.merged(RoomLayout.where(v))
	var row := _in_queue(id)
	if row.is_empty():
		return {"id": id, "state": GONE, "hp": 0, "hp_max": 0}
	return {"id": id, "state": WAITING, "hp": 0, "hp_max": 0, "path_id": str(row["path_id"])}


static func remove(id: int) -> bool:
	var row := _in_queue(id)
	if not row.is_empty():
		Run.chute.spawns.erase(row)
		Run.phase.queue -= 1
		return true
	var v := Run.chute.take(id)
	var cell := _in_jail(id)
	if v == null and not cell.is_empty():
		v = cell["victim"]
		Run.traps.field.jailed.erase(cell)
	if v == null:
		return false
	v.hp = 0.0
	return true


## Wszystkie stwory poza bossem, ktore juz weszly (z aresztem).
static func on_floor() -> Array:
	var out := Run.chute.waiting()
	for j: Dictionary in Run.traps.field.jailed:
		out.append(j["victim"])
	return out.filter(func(v: VictimSystem.VictimInst) -> bool: return v.boss == &"")


## Id stworow (bez bossa i bez aresztu), ktorych stopy sa najwyzej px od `at`; pietro bez drog: [].
static func near(at: Vector2, px: float) -> Array:
	return _near(at, px).map(func(v: VictimSystem.VictimInst) -> int: return v.id)


## Ranne stwory z near() odzyskuja pct (0–1) pelnego zycia; id uleczonych.
static func heal(at: Vector2, px: float, pct: float) -> Array:
	var out: Array = []
	for v: VictimSystem.VictimInst in _near(at, px):
		if v.hp < v.hp_max:
			v.hp = minf(v.hp_max, v.hp + v.hp_max * pct)
			out.append(v.id)
	return out


static func _near(at: Vector2, px: float) -> Array:
	return Run.chute.waiting().filter(func(v: VictimSystem.VictimInst) -> bool:
		return v.boss == &"" and v.hp > 0.0 and v.path_id != &"" and at.is_finite() \
			and RoomLayout.pos(v).distance_to(at) <= px)


static func _in_jail(id: int) -> Dictionary:
	for j: Dictionary in Run.traps.field.jailed:
		if (j["victim"] as VictimSystem.VictimInst).id == id:
			return j
	return {}


static func _in_queue(id: int) -> Dictionary:
	for s: Dictionary in Run.chute.spawns:
		if s.has("id") and int(s["id"]) == id:
			return s
	return {}
