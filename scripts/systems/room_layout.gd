# Uklad sali (27.12.2026): gniazda na pulapki, wejscia i obchod, po ktorym chodza stwory. Dane: data/rooms.json
# (DB.rooms), px swiata Piwnicy; predkosci i zasieg: balance.json phase.paths. Same funkcje statyczne.
# Droga stwora = lamana wejscia, potem obchod w kolko (konca nie ma – po okrazeniu idzie dalej). dist < 0 = stoi jeszcze
# za wejsciem. Gniazdo = indeks w floor.cells. Bez phase.paths.enabled obowiazuje dawna siatka i pierscienie.
extends RefCounted

const Moves := preload("res://scripts/systems/floor_moves.gd")
const LOOKS: Array[String] = ["door", "breach", "edge"]
const KINDS: Array[String] = ["wave", "mini", "main"]
const MIN_PATHS := 3
## Stan stwora na drodze (pole state).
const STATE_ENTER := "enter"
const STATE_WALK := "walk"
const STATE_ATTACK := "attack"
const STATE_HELD := "held"

## Lamane policzone z _source (inny slownik DB.rooms = licz od nowa): id wejscia -> {entry, loop} (kazde: points, at,
## len).
static var _routes: Dictionary = {}
static var _source: Dictionary = {}


static func on() -> bool:
	return not DB.rooms.is_empty() and bool(DB.balance.get_value("phase.paths.enabled", false))


## Sala pietra wg jego nazwy; nieznana nazwa = pierwsza sala.
static func room_id(depth: int) -> String:
	var rooms: Dictionary = DB.rooms.get("rooms", {})
	var id := str((DB.rooms.get("by_floor_name", {}) as Dictionary).get(Moves.name_key(depth), ""))
	return id if rooms.has(id) else str(rooms.keys()[0])


static func nests() -> Array:
	return DB.rooms.get("nests", [])


static func path_ids(depth: int) -> Array:
	return (_looks(depth).keys()).map(func(id: String) -> StringName: return StringName(id))


static func entry_len(path_id: StringName) -> float:
	return float(_route(path_id)["entry"]["len"])


static func loop_len() -> float:
	var ids: Array = (DB.rooms.get("entries", {}) as Dictionary).keys()
	return float(_route(StringName(str(ids[0])))["loop"]["len"])


static func point_at(path_id: StringName, dist: float) -> Vector2:
	var r := _route(path_id)
	var entry := float(r["entry"]["len"])
	if dist <= entry:
		return _along(r["entry"], maxf(0.0, dist))
	return _along(r["loop"], fposmod(dist - entry, float(r["loop"]["len"])))


static func pos(v: VictimSystem.VictimInst) -> Vector2:
	return point_at(v.path_id, v.dist)


static func nest_pos(cell: int) -> Vector2:
	return _vec([nests()[cell]["x"], nests()[cell]["y"]])


## Okrazenia zaliczone po wejsciu na obchod.
static func lap(path_id: StringName, dist: float) -> int:
	return maxi(0, floori((dist - entry_len(path_id)) / loop_len()))


## Czesc calej lamanej (wejscie + jedno okrazenie) 0–1; na nastepnym okrazeniu wraca na poczatek obchodu.
static func progress(path_id: StringName, dist: float) -> float:
	var entry := entry_len(path_id)
	return (clampf(dist, 0.0, entry) + (fposmod(dist - entry, loop_len()) if dist > entry else 0.0)) / (entry + loop_len())


## Tempo marszu bez spowolnien (px/s).
static func speed_of(v: VictimSystem.VictimInst) -> float:
	if v.boss != &"":
		return _num("boss_speed_px_s.%s" % v.boss)
	return _num("speed_px_s") * float(DB.balance.get_value("phase.paths.speed_mult.%s" % v.weight_id, 1.0))


static func state_of(v: VictimSystem.VictimInst) -> String:
	var field := Run.traps.field
	if v.dist < 0.0:
		return STATE_ENTER
	if v.is_held() or field.walk_pace(v, 1.0 - TrapSystem.slow()) <= 0.0:
		return STATE_HELD
	var strikes := v.attack > 0.0 and v.walk_left <= 0.0 and field.machine_of(v) != null
	return STATE_ATTACK if strikes else STATE_WALK


## Miejsce stwora w zdarzeniach: {path_id, x, y}; bez drog {}.
static func where(v: VictimSystem.VictimInst) -> Dictionary:
	if v.path_id == &"":
		return {}
	var p := pos(v)
	return {"path_id": String(v.path_id), "x": p.x, "y": p.y}


## Pola stwora w snapshocie; bez drog {}.
static func victim_json(v: VictimSystem.VictimInst) -> Dictionary:
	if v.path_id == &"":
		return {}
	return where(v).merged({"dist": v.dist, "progress": progress(v.path_id, v.dist), "lap": lap(v.path_id, v.dist),
		"speed": v.speed, "state": state_of(v)})


## run.room: obchod i wejscia sali pietra.
static func to_json(depth: int) -> Dictionary:
	if not on():
		return {}
	var paths: Array = []
	var looks := _looks(depth)
	for id: String in looks:
		var e: Dictionary = DB.rooms["entries"][id]
		paths.append({"path_id": id, "look": str(looks[id]), "points": (e["points"] as Array).duplicate(true),
			"join": int(e["join"]), "entry_len": entry_len(StringName(id)), "loop_len": loop_len()})
	return {"id": room_id(depth), "loop": (DB.rooms["loop"] as Array).duplicate(true), "paths": paths}


# --- wewnetrzne ------------------------------------------------------------------------------------------------

static func _looks(depth: int) -> Dictionary:
	return DB.rooms["rooms"][room_id(depth)]["paths"]


static func _route(path_id: StringName) -> Dictionary:
	if not is_same(_source, DB.rooms):
		_source = DB.rooms
		_routes = {}
	if not _routes.has(path_id):
		var e: Dictionary = DB.rooms["entries"][String(path_id)]
		var round_trip: Array = []
		var loop: Array = DB.rooms["loop"]
		for i in loop.size() + 1:
			round_trip.append(loop[(int(e["join"]) + i) % loop.size()])
		_routes[path_id] = {"entry": _line(e["points"]), "loop": _line(round_trip)}
	return _routes[path_id]


## Lamana z dlugoscia do kazdego punktu.
static func _line(raw: Array) -> Dictionary:
	var points: Array[Vector2] = []
	var at: Array[float] = []
	var total := 0.0
	for p: Array in raw:
		var here := _vec(p)
		if not points.is_empty():
			total += points.back().distance_to(here)
		points.append(here)
		at.append(total)
	return {"points": points, "at": at, "len": total}


static func _along(line: Dictionary, dist: float) -> Vector2:
	var points: Array[Vector2] = line["points"]
	var at: Array[float] = line["at"]
	for i in range(1, points.size()):
		if dist <= at[i]:
			return points[i - 1].lerp(points[i], (dist - at[i - 1]) / maxf(at[i] - at[i - 1], ResolveSystem.EPS))
	return points.back()


static func _vec(p: Array) -> Vector2:
	return Vector2(float(p[0]), float(p[1]))


static func _num(key: String) -> float:
	return float(DB.balance.get_value("phase.paths.%s" % key, 0.0))


# --- walidacja (DB.validate) -----------------------------------------------------------------------------------

static func validate() -> Array[String]:
	var out: Array[String] = []
	for k: String in ["nests", "loop", "entries", "rooms", "by_floor_name"]:
		if DB.rooms.get(k, []).is_empty():
			out.append("rooms.json: brak %s" % k)
	if not out.is_empty():
		return out
	out.append_array(_layout_errors())
	out.append_array(_nest_errors())
	out.append_array(_balance_errors())
	return out


static func _layout_errors() -> Array[String]:
	var out: Array[String] = []
	var loop: Array = DB.rooms["loop"]
	for id: String in DB.rooms["entries"]:
		var e: Dictionary = DB.rooms["entries"][id]
		var join := int(e.get("join", -1))
		var points: Array = e.get("points", [])
		if join < 0 or join >= loop.size() or points.size() <= 1 or _vec(points.back()) != _vec(loop[join]):
			out.append("rooms.json entries.%s: join w zakresie loop, ostatni punkt = loop[join]" % id)
	for id: String in DB.rooms["rooms"]:
		var paths: Dictionary = DB.rooms["rooms"][id].get("paths", {})
		if paths.size() < MIN_PATHS:
			out.append("rooms.json rooms.%s: co najmniej %d wejscia" % [id, MIN_PATHS])
		for p: String in paths:
			if not (DB.rooms["entries"] as Dictionary).has(p) or not LOOKS.has(str(paths[p])):
				out.append("rooms.json rooms.%s.%s: nieznane wejscie albo wyglad spoza %s" % [id, p, LOOKS])
	for key: String in DB.floors.get("name_keys", []):
		if not (DB.rooms["rooms"] as Dictionary).has(str(DB.rooms["by_floor_name"].get(key, ""))):
			out.append("rooms.json by_floor_name: pietro '%s' bez sali" % key)
	return out


static func _nest_errors() -> Array[String]:
	var out: Array[String] = []
	var loop: Array = DB.rooms["loop"]
	var seen := {}
	for i in nests().size():
		var id := str(nests()[i].get("id", ""))
		if id == "" or seen.has(id):
			out.append("rooms.json nests[%d]: id puste albo powtorzone ('%s')" % [i, id])
		seen[id] = true
		var best := INF
		for k in loop.size():
			var near := Geometry2D.get_closest_point_to_segment(nest_pos(i), _vec(loop[k]), _vec(loop[(k + 1) % loop.size()]))
			best = minf(best, near.distance_to(nest_pos(i)))
		if best > _num("near_px"):
			out.append("rooms.json nests.%s: %d px od obchodu, wiecej niz near_px" % [id, roundi(best)])
	return out


static func _balance_errors() -> Array[String]:
	var out: Array[String] = []
	var where := "balance.json phase.paths"
	for k: String in ["speed_px_s", "boss_speed_px_s.mini", "boss_speed_px_s.main", "gap_px", "near_px", "splash_px",
			"chain_px"]:
		if _num(k) <= 0.0:
			out.append("%s.%s musi byc > 0" % [where, k])
	var mults: Dictionary = DB.balance.get_value("phase.paths.speed_mult", {})
	for id: String in mults:
		if DB.victim(StringName(id)) == null or float(mults[id]) <= 0.0:
			out.append("%s.speed_mult.%s: znany stwor i mnoznik > 0" % [where, id])
	var active: Dictionary = DB.balance.get_value("phase.paths.active", {})
	for kind in KINDS:
		var row: Dictionary = active.get(kind, {})
		if row.is_empty() or active.size() != KINDS.size():
			out.append("%s.active: dokladnie %s, kazde niepuste" % [where, KINDS])
		for n: String in row:
			if int(n) < 1 or int(n) > MIN_PATHS or float(row[n]) <= 0.0:
				out.append("%s.active.%s: 1–%d wejsc, waga > 0" % [where, kind, MIN_PATHS])
	if _num("first_wave_paths") < 1.0 or _num("home_share") < 0.0 or _num("home_share") > 1.0:
		out.append("%s: first_wave_paths >= 1, home_share 0–1" % where)
	return out
