# Sklad fali i jej wejscia, losowane przed fala, zeby zapowiedz byla dokladna (27.12.2026). Wpis planu PhaseSystem
# dostaje: paths [wylosowane czynne wejscia], spawns [{weight, path_id}] w kolejnosci wychodzenia, boss_path ("" = bez
# bossa). Rodzaje: strumien victims (jak dotad), wejscia: strumien paths. Liczby: balance.json phase.paths.
# Rodzaj ma w fali wejscie domowe i idzie nim z szansa home_share, inaczej losowym z czynnych.
extends RefCounted

const RoomLayout := preload("res://scripts/systems/room_layout.gd")
const STREAM: StringName = &"paths"
const STATE_NEXT := "next"
const STATE_NOW := "now"


## Losuje sklad i wejscia wpisu, jesli jeszcze ich nie ma (albo zmienila sie liczba stworow) -> wave_planned.
static func ensure(entry: Dictionary, kind: String, first: bool) -> void:
	if not RoomLayout.on():
		return
	var count := int(entry.get("count", 0))
	if entry.has("spawns") and (entry["spawns"] as Array).size() == count:
		return
	var paths := _draw_paths(kind, first)
	var homes := {}
	var spawns: Array = []
	for weight in _draw_weights(entry, count):
		if not homes.has(weight):
			homes[weight] = pick(paths)
		var home := Rng.roll(STREAM, float(DB.balance.get_value("phase.paths.home_share", 0.0)))
		spawns.append({"weight": String(weight), "path_id": homes[weight] if home else pick(paths)})
	entry["paths"] = paths
	entry["spawns"] = spawns
	entry["boss_path"] = "" if kind == PhaseSystem.KIND_WAVE else pick(paths)
	var plan := _json(entry, kind, spawns, String(entry["boss_path"]))
	EventBus.emit(&"wave_planned", plan.merged({"depth": Run.phase.depth}))


static func pick(paths: Array) -> String:
	return str(paths[Rng.randi_range(STREAM, 0, paths.size() - 1)])


## Wejscia z zapowiedzi tego wpisu (tylko te, ktorymi ktos idzie); wpis bez skladu = wszystkie wejscia sali.
static func used(entry: Dictionary) -> Array:
	var out: Array = []
	for s: Dictionary in entry.get("spawns", []):
		if not out.has(s["path_id"]):
			out.append(s["path_id"])
	var boss := str(entry.get("boss_path", ""))
	if boss != "" and not out.has(boss):
		out.append(boss)
	return out if not out.is_empty() else RoomLayout.path_ids(Run.phase.depth)


## Stwor staje przed wejsciem, za ostatnim, ktory jeszcze go nie opuscil (co najmniej gap_px). Wraca z aresztu – idzie
## dalej stamtad, skad zniknal.
static func enter(v: VictimSystem.VictimInst, path_id: StringName) -> void:
	if not RoomLayout.on() or v.path_id != &"":
		return
	v.path_id = path_id if path_id != &"" else StringName(pick(used(Run.phase.entry())))
	v.speed = RoomLayout.speed_of(v)
	for o: VictimSystem.VictimInst in Run.chute.waiting():
		if o != v and o.path_id == v.path_id:
			v.dist = minf(v.dist, o.dist - float(DB.balance.get_value("phase.paths.gap_px", 0.0)))


## run.phase.incoming: cala nastepna fala (next) albo ci, ktorzy w tej fali jeszcze nie weszli (now). wanted = stwory
## z listow gonczych: w next dojda ponad count (rodzaj i wejscie dopiero przy starcie), w now sa juz wliczone.
static func incoming_json() -> Dictionary:
	var p := Run.phase
	if not RoomLayout.on() or p.won or p.entry().is_empty():
		return {}
	var e := p.entry()
	if p.is_fighting():
		var left: Array = Run.chute.spawns.duplicate()
		_mark_summons(left)
		var boss := String(p.boss_path) if p.boss_out != null else ""
		for v: VictimSystem.VictimInst in Run.chute.waiting():
			if v.path_id != &"" and v.dist < 0.0:
				if v.boss == &"":
					left.append({"weight": String(v.weight_id), "path_id": String(v.path_id), "wanted": v.wanted})
				else:
					boss = String(v.path_id)
		return _json(e, p.entry_kind(), left, boss).merged({"state": STATE_NOW})
	if not PhaseSystem.PLANNED.has(p.phase) or not e.has("spawns"):
		return {}
	var spawns: Array = e["spawns"].duplicate()
	_mark_summons(spawns)
	return _json(e, p.entry_kind(), spawns, str(e["boss_path"])).merged(
		{"state": STATE_NEXT, "wanted": p.wanted.waiting}, true)


# --- wewnetrzne ------------------------------------------------------------------------------------------------

## Czynne wejscia fali: ile – z wag phase.paths.active, ktore – losowo z wejsc sali.
static func _draw_paths(kind: String, first: bool) -> Array:
	var ids := RoomLayout.path_ids(Run.phase.depth).map(func(id: StringName) -> String: return String(id))
	var row: Dictionary = DB.balance.get_value("phase.paths.active.%s" % kind, {})
	var n := int(DB.balance.get_value("phase.paths.first_wave_paths", 1)) if first \
		else int(str(Rng.pick_weighted(STREAM, row.keys(), row.values())))
	Rng.shuffle(STREAM, ids)
	return ids.slice(0, clampi(n, 1, ids.size()))


## Rodzaje po kolei: perki wave_lead_*, sala elite, reszta z puli pietra.
static func _draw_weights(entry: Dictionary, count: int) -> Array[StringName]:
	var out: Array[StringName] = []
	for id in Run.chute.wave_lead():
		if DB.victim(id) != null:
			out.append(id)
	var elite := StringName(str(entry.get("elite_weight", "")))
	if DB.victim(elite) != null:
		for _i in int(entry.get("elite", 0)):
			out.append(elite)
	while out.size() < count:
		out.append(Run.victims.roll_weight())
	return out.slice(0, count)


## Przyzwania z kart podmieniaja rodzaj najblizszych stworow (wejscie zostaje).
static func _mark_summons(spawns: Array) -> void:
	var k := 0
	for i in spawns.size():
		if k >= Run.chute.summons.size():
			return
		if bool(spawns[i].get("wanted", false)):
			continue
		spawns[i] = {"weight": String(Run.chute.summons[k]["weight"]), "path_id": spawns[i]["path_id"]}
		k += 1


static func _json(entry: Dictionary, kind: String, spawns: Array, boss_path: String) -> Dictionary:
	var paths: Array = []
	for id: String in entry.get("paths", []):
		var kinds: Array = []
		var here := spawns.filter(func(s: Dictionary) -> bool: return str(s["path_id"]) == id)
		for def: VictimDef in DB.all(&"victims"):
			var n := here.filter(func(s: Dictionary) -> bool: return str(s["weight"]) == String(def.id)).size()
			if n > 0:
				kinds.append({"weight": String(def.id), "count": n})
		if not here.is_empty() or boss_path == id:
			paths.append({"path_id": id, "count": here.size(), "kinds": kinds})
	return {"wave": Run.phase.wave_idx + 1, "kind": kind, "count": spawns.size(), "paths": paths,
		"wanted": spawns.filter(func(s: Dictionary) -> bool: return bool(s.get("wanted", false))).size(),
		"boss": {"kind": kind, "path_id": boss_path} if boss_path != "" else {}}
