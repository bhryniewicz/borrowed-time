# Uklad sali (27.12.2026): gniazda na pulapki, wejscia i obchod, po ktorym chodza stwory. Dane: data/rooms.json
# (DB.rooms), px swiata Piwnicy; predkosci i zasieg: balance.json phase.paths. Same funkcje statyczne.
# Uklad pietra: jeden z puli layouts, losowany przy wejsciu na pietro (draw, strumien layout, nigdy dwa razy z rzedu ten
# sam) i trzymany w Run.phase.layout do jego konca; phase.paths.layout = id wymusza jeden. Sprawdzanie danych:
# room_layout_rules.gd.
# Droga stwora = lamana wejscia, potem obchod w kolko (konca nie ma – po okrazeniu idzie dalej). dist < 0 = stoi jeszcze
# za wejsciem. Gniazdo = indeks w floor.cells. Bez phase.paths.enabled obowiazuje dawna siatka i pierscienie.
extends RefCounted

const Moves := preload("res://scripts/systems/floor_moves.gd")
const Reach := preload("res://scripts/systems/reach_effects.gd")
const STREAM: StringName = &"layout"
## Stan stwora na drodze (pole state).
const STATE_ENTER := "enter"
const STATE_WALK := "walk"
const STATE_ATTACK := "attack"
const STATE_HELD := "held"

## Pamiec biezacego ukladu (inne DB.rooms albo inne id = od nowa): sam uklad, punkty gniazd i lamane:
## id wejscia -> {entry, loop} (kazde: points, at, len).
static var _rooms: Dictionary = {}
static var _id: String = ""
static var _layout: Dictionary = {}
static var _feet: Array[Vector2] = []
static var _routes: Dictionary = {}


static func on() -> bool:
	return not DB.rooms.is_empty() and bool(DB.balance.get_value("phase.paths.enabled", false))


## Sala pietra wg jego nazwy; nieznana nazwa = pierwsza sala.
static func room_id(depth: int) -> String:
	var rooms: Dictionary = DB.rooms.get("rooms", {})
	var id := str((DB.rooms.get("by_floor_name", {}) as Dictionary).get(Moves.name_key(depth), ""))
	return id if rooms.has(id) else str(rooms.keys()[0])


static func layouts() -> Array:
	return DB.rooms.get("layouts", [])


## Uklad biezacego pietra; nieznany (albo zapis sprzed puli) = pierwszy z puli.
static func layout() -> Dictionary:
	var id := Run.phase.layout if Run.phase != null else ""
	if id != _id or not is_same(_rooms, DB.rooms):
		_remember(id)
	return _layout


## Id ukladu dla nowego pietra; `before` = uklad poprzedniego pietra ("" = pierwsze). Bez drog "".
static func draw(before: String) -> String:
	if not on():
		return ""
	var fixed := str(DB.balance.get_value("phase.paths.layout", ""))
	if fixed != "":
		return fixed
	var ids := layouts().map(func(l: Dictionary) -> String: return str(l["id"]))
	ids.erase(before)
	return str(ids[Rng.randi_range(STREAM, 0, ids.size() - 1)])


static func nests() -> Array:
	return layout().get("nests", [])


## Punkty obchodu [[x, y]…].
static func loop() -> Array:
	return layout().get("loop", [])


static func path_ids(depth: int) -> Array:
	return (_looks(depth).keys()).map(func(id: String) -> StringName: return StringName(id))


static func entry_len(path_id: StringName) -> float:
	return float(_route(path_id)["entry"]["len"])


static func loop_len() -> float:
	var ids: Array = (layout()["entries"] as Dictionary).keys()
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
	layout()
	return _feet[cell]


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
	var strikes := v.walk_left <= 0.0 and Reach.is_hostile(v) and field.machine_of(v) != null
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
		var e: Dictionary = layout()["entries"][id]
		paths.append({"path_id": id, "look": str(looks[id]), "points": (e["points"] as Array).duplicate(true),
			"join": int(e["join"]), "entry_len": entry_len(StringName(id)), "loop_len": loop_len()})
	return {"id": room_id(depth), "layout": str(layout()["id"]), "loop": loop().duplicate(true), "paths": paths}


# --- wewnetrzne ------------------------------------------------------------------------------------------------

static func _looks(depth: int) -> Dictionary:
	return DB.rooms["rooms"][room_id(depth)]["paths"]


static func _remember(id: String) -> void:
	var pool := layouts()
	var found := pool.filter(func(l: Dictionary) -> bool: return str(l["id"]) == id)
	_rooms = DB.rooms
	_id = id
	_layout = (pool if found.is_empty() else found)[0] if not pool.is_empty() else {}
	_routes = {}
	_feet = []
	for n: Dictionary in _layout.get("nests", []):
		_feet.append(Vector2(float(n["x"]), float(n["y"])))


static func _route(path_id: StringName) -> Dictionary:
	var now := layout()
	if not _routes.has(path_id):
		var e: Dictionary = now["entries"][String(path_id)]
		var round_trip: Array = []
		var ring: Array = now["loop"]
		for i in ring.size() + 1:
			round_trip.append(ring[(int(e["join"]) + i) % ring.size()])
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
