# Sprawdzanie data/rooms.json i phase.paths (DB.validate): kazdy uklad z puli pasuje do kazdej sali.
extends RefCounted

const RoomLayout := preload("res://scripts/systems/room_layout.gd")
const LOOKS: Array[String] = ["door", "breach", "edge"]
const KINDS: Array[String] = ["wave", "mini", "main"]
const MIN_PATHS := 3
const MIN_LAYOUTS := 5
## Bryla Maszyny nad srodkiem podstawy (px swiata) – zadna droga jej nie przecina, zadne dwie na siebie nie nachodza.
const BODY := Vector2(110, 138)


static func validate() -> Array[String]:
	var out: Array[String] = []
	for k: String in ["layouts", "rooms", "by_floor_name"]:
		if DB.rooms.get(k, []).is_empty():
			out.append("rooms.json: brak %s" % k)
	if not out.is_empty():
		return out
	out.append_array(_pool_errors())
	for l: Dictionary in RoomLayout.layouts():
		out.append_array(_road_errors(l))
		out.append_array(_nest_errors(l))
	out.append_array(_room_errors())
	out.append_array(_balance_errors())
	return out


## Cala pula: dosc ukladow, rozne id, tyle samo gniazd i te same poczatki wejsc.
static func _pool_errors() -> Array[String]:
	var out: Array[String] = []
	var pool := RoomLayout.layouts()
	var ids: Array = []
	if pool.size() < MIN_LAYOUTS:
		out.append("rooms.json layouts: co najmniej %d ukladow" % MIN_LAYOUTS)
	for l: Dictionary in pool:
		var id := str(l.get("id", ""))
		if id == "" or ids.has(id):
			out.append("rooms.json layouts: id puste albo powtorzone ('%s')" % id)
		ids.append(id)
		if (l["nests"] as Array).size() != (pool[0]["nests"] as Array).size():
			out.append("rooms.json %s.nests: kazdy uklad ma tyle samo gniazd" % id)
		if _starts(l) != _starts(pool[0]):
			out.append("rooms.json %s.entries: te same wejscia i ich poczatki w kazdym ukladzie" % id)
	var fixed := str(DB.balance.get_value("phase.paths.layout", ""))
	if fixed != "" and not ids.has(fixed):
		out.append("balance.json phase.paths.layout: nieznany uklad '%s'" % fixed)
	return out


static func _starts(l: Dictionary) -> Dictionary:
	var out := {}
	for id: String in l["entries"]:
		out[id] = _vec(l["entries"][id]["points"][0])
	return out


static func _road_errors(l: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var loop: Array = l["loop"]
	for id: String in l["entries"]:
		var e: Dictionary = l["entries"][id]
		var join := int(e.get("join", -1))
		var points: Array = e.get("points", [])
		if join < 0 or join >= loop.size() or points.size() <= 1 or _vec(points.back()) != _vec(loop[join]):
			out.append("rooms.json %s.entries.%s: join w zakresie loop, ostatni punkt = loop[join]" % [l["id"], id])
	return out


static func _nest_errors(l: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var ring := _segments((l["loop"] as Array) + [l["loop"][0]])
	var roads := ring.duplicate()
	for e: Dictionary in l["entries"].values():
		roads.append_array(_segments(e["points"]))
	var seen := {}
	var bodies: Array[Rect2] = []
	for n: Dictionary in l["nests"]:
		var id := str(n.get("id", ""))
		var where := "rooms.json %s.nests.%s" % [l["id"], id]
		if id == "" or seen.has(id):
			out.append("%s: id puste albo powtorzone" % where)
		seen[id] = true
		var at := Vector2(float(n["x"]), float(n["y"]))
		var body := Rect2(at - Vector2(BODY.x * 0.5, BODY.y), BODY)
		var far := _distance(at, ring)
		if far > _num("near_px"):
			out.append("%s: %d px od obchodu, wiecej niz near_px" % [where, roundi(far)])
		if roads.any(func(s: Array) -> bool: return _crosses(body, s[0], s[1])):
			out.append("%s: droga przechodzi przez Maszyne" % where)
		if bodies.any(func(b: Rect2) -> bool: return b.intersects(body)):
			out.append("%s: nachodzi na inne gniazdo" % where)
		bodies.append(body)
	return out


static func _room_errors() -> Array[String]:
	var out: Array[String] = []
	var entries: Dictionary = RoomLayout.layouts()[0]["entries"]
	for id: String in DB.rooms["rooms"]:
		var paths: Dictionary = DB.rooms["rooms"][id].get("paths", {})
		if paths.size() < MIN_PATHS:
			out.append("rooms.json rooms.%s: co najmniej %d wejscia" % [id, MIN_PATHS])
		for p: String in paths:
			if not entries.has(p) or not LOOKS.has(str(paths[p])):
				out.append("rooms.json rooms.%s.%s: nieznane wejscie albo wyglad spoza %s" % [id, p, LOOKS])
	for key: String in DB.floors.get("name_keys", []):
		if not (DB.rooms["rooms"] as Dictionary).has(str(DB.rooms["by_floor_name"].get(key, ""))):
			out.append("rooms.json by_floor_name: pietro '%s' bez sali" % key)
	return out


static func _balance_errors() -> Array[String]:
	var out: Array[String] = []
	var where := "balance.json phase.paths"
	for k: String in ["speed_px_s", "boss_speed_px_s.mini", "boss_speed_px_s.main", "gap_px", "near_px", "splash_px",
			"chain_px", "reach_add_px"]:
		if _num(k) <= 0.0:
			out.append("%s.%s musi byc > 0" % [where, k])
	for effect in TrapSystem.NEIGHBOR_EFFECTS:
		if _num("range_px.%s" % effect) <= 0.0:
			out.append("%s.range_px.%s: pulapka wspierajaca musi miec zasieg > 0" % [where, effect])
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


# --- geometria -------------------------------------------------------------------------------------------------

static func _segments(line: Array) -> Array:
	var out: Array = []
	for i in range(1, line.size()):
		out.append([_vec(line[i - 1]), _vec(line[i])])
	return out


static func _distance(at: Vector2, segments: Array) -> float:
	var out := INF
	for s: Array in segments:
		out = minf(out, at.distance_to(Geometry2D.get_closest_point_to_segment(at, s[0], s[1])))
	return out


static func _crosses(body: Rect2, a: Vector2, b: Vector2) -> bool:
	var corners := [body.position, Vector2(body.end.x, body.position.y), body.end, Vector2(body.position.x, body.end.y)]
	if body.has_point(a) or body.has_point(b):
		return true
	return range(corners.size()).any(func(i: int) -> bool:
		return Geometry2D.segment_intersects_segment(a, b, corners[i], corners[(i + 1) % corners.size()]) != null)


static func _vec(p: Array) -> Vector2:
	return Vector2(float(p[0]), float(p[1]))


static func _num(key: String) -> float:
	return float(DB.balance.get_value("phase.paths.%s" % key, 0.0))
