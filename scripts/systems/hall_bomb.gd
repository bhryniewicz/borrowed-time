# Bomba zegarowa (zaklecie time_bomb automatu bitewnego) · ROBOCZE. Efekt enemies_bomb_delayed {value, fuse_s, every_s,
# radius_px, outside}: bomba laduje tam, gdzie za fuse_s bedzie najwiecej stworow (ida dalej, wiec liczy sie ich miejsce
# w chwili wybuchu), tyka co every_s i po fuse_s wybucha: value (razy pietro i stan stwora) kazdemu do radius_px,
# a reszcie sali value × outside (0 = nic). Bossa zostawia z 1 punktem. Bez drog (phase.paths.enabled) cala sala jest
# w zasiegu. Kazde rzucenie to osobna bomba, silniejsze = tyle bomb naraz. Lont stoi w pauzie; koniec walki zabiera
# bombe bez wybuchu (BattleReelSystem.sync).
# To nie Tykacz (stwor z zegarem, time_bomb.gd, zdarzenie time_bomb_exploded).
# Zdarzenia: hall_bomb_placed, hall_bomb_ticked, hall_bomb_exploded, hall_bomb_removed; ubytek zycia to trap_hit
# z effect = spell:<id>. Stan = pole BattleReelSystem.bomb (zapis zycia: SaveCodec).
extends RefCounted

const RoomLayout := preload("res://scripts/systems/room_layout.gd")
const EFFECT: StringName = &"enemies_bomb_delayed"
const END_WAVE := "wave_end"

## [{id, left (ticki do wybuchu), every (ticki), x, y, value, outside, radius, source}].
var bombs: Array = []
var last_id: int = 0


func active() -> bool:
	return not bombs.is_empty()


## Czas do wybuchu ostatniej bomby ze zrodla `from` (0 = zadna nie tyka).
func left_of(from: StringName) -> int:
	var out := 0
	for b: Dictionary in bombs:
		if b["source"] == String(from):
			out = maxi(out, int(b["left"]))
	return out


## false = poza walka albo pusta sala.
func start(effect: Dictionary, from: StringName) -> bool:
	var list := _crowd()
	if not BattleReelSystem.active() or list.is_empty():
		return false
	var fuse := float(effect["fuse_s"])
	var at := _aim(list, fuse, float(effect["radius_px"]))
	last_id += 1
	var b := {"id": last_id, "left": maxi(1, DB.balance.s_to_ticks(fuse)),
		"every": maxi(1, DB.balance.s_to_ticks(float(effect["every_s"]))), "x": at.x, "y": at.y,
		"value": float(effect["value"]), "outside": float(effect["outside"]), "radius": float(effect["radius_px"]),
		"source": String(from)}
	bombs.append(b)
	EventBus.emit(&"hall_bomb_placed", _json(b).merged({"every_s": DB.balance.ticks_to_s(int(b["every"]))}))
	return true


func tick() -> void:
	for b: Dictionary in bombs.duplicate():
		if not bombs.has(b):  # wybuch poprzedniej skonczyl walke
			return
		b["left"] = int(b["left"]) - 1
		if int(b["left"]) <= 0:
			_explode(b)
		elif int(b["left"]) % int(b["every"]) == 0:
			EventBus.emit(&"hall_bomb_ticked", {"id": b["id"], "left_s": DB.balance.ticks_to_s(int(b["left"])),
				"x": b["x"], "y": b["y"], "source": b["source"]})


func stop() -> void:
	var gone := bombs
	bombs = []
	for b: Dictionary in gone:
		EventBus.emit(&"hall_bomb_removed", {"id": b["id"], "reason": END_WAVE, "source": b["source"]})


## Snapshot battle_reels.bomb.
func to_json() -> Dictionary:
	return {"active": active(), "bombs": bombs.map(_json)}


## Trafieni sa ustaleni, zanim ktokolwiek oberwie.
func _explode(b: Dictionary) -> void:
	bombs.erase(b)
	var at := Vector2(float(b["x"]), float(b["y"]))
	var near := _crowd().filter(func(v: VictimSystem.VictimInst) -> bool:
		return v.path_id == &"" or RoomLayout.pos(v).distance_to(at) <= float(b["radius"]))
	var far: Array = []
	if float(b["outside"]) > 0.0:
		far = _crowd().filter(func(v: VictimSystem.VictimInst) -> bool: return not near.has(v))
	EventBus.emit(&"hall_bomb_exploded", {"id": b["id"], "x": b["x"], "y": b["y"], "radius_px": b["radius"],
		"victims": TrapSystem.ids(near), "outside": TrapSystem.ids(far), "source": b["source"]})
	var amount := float(b["value"]) * TrapSystem.depth_mult()
	for v: VictimSystem.VictimInst in near:
		Run.traps.hurt(v, amount, null, StringName(str(b["source"])))
	for v: VictimSystem.VictimInst in far:
		Run.traps.hurt(v, amount * float(b["outside"]), null, StringName(str(b["source"])))


static func _json(b: Dictionary) -> Dictionary:
	return {"id": b["id"], "left_s": DB.balance.ticks_to_s(int(b["left"])), "x": b["x"], "y": b["y"],
		"radius_px": b["radius"], "damage": b["value"], "outside_pct": b["outside"], "source": b["source"]}


static func _crowd() -> Array:
	return Run.chute.waiting().filter(func(v: VictimSystem.VictimInst) -> bool: return v.dist >= 0.0)


## Miejsce stwora za `ahead_s`, wokol ktorego do `radius` bedzie najwiecej innych (remis: wczesniejszy na liscie).
static func _aim(list: Array, ahead_s: float, radius: float) -> Vector2:
	var spots: Array[Vector2] = []
	for v: VictimSystem.VictimInst in list:
		if v.path_id != &"":
			var pace := 0.0 if v.is_held() else Run.traps.field.walk_pace(v, 1.0 - TrapSystem.slow())
			spots.append(RoomLayout.point_at(v.path_id, v.dist + v.speed * pace * ahead_s))
	var best := Vector2.ZERO
	var most := 0
	for at in spots:
		var n := spots.filter(func(o: Vector2) -> bool: return o.distance_to(at) <= radius).size()
		if n > most:
			best = at
			most = n
	return best


## Bledy danych (DB.validate).
static func validate(effect: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for key: String in ["value", "fuse_s", "every_s", "radius_px"]:
		if float(effect.get(key, 0.0)) <= 0.0:
			out.append("%s: %s > 0" % [EFFECT, key])
	var part := float(effect.get("outside", -1.0))
	if part < 0.0 or part > 1.0:
		out.append("%s: outside od 0 do 1" % EFFECT)
	return out
