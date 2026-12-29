# Dyspozytor efektów umiejętności pułapek (25.12.2026). Skrypt pułapki: scripts/ui/trap_abilities/<trap_id>.gd
# (dziedziczy po _base.gd), taśmy i czasy: data/trap_ability_fx/<trap_id>.json. Bez rejestru – liczy się nazwa pliku;
# brak skryptu = efekt ogólny z _base.gd. Wspólne dla wszystkich i rysowane tutaj: dymek z nazwą przy odpaleniu, pasek
# życia barier, znaki stanów nad stworami (znaki spowolnienia i osłabienia ma TrapFx).
# Zabici w chwili odpalenia stoją na pierścieniach (WallView.keep) do ctx.impact(). Warstwy: `under` pod pułapkami,
# `mid` nad nimi i nad stworami (od 27.12 idą między pułapkami), pod znakami i pociskami, ten
# węzeł nad wszystkim. Tylko czyta snapshot i zdarzenia.
extends Control

## Nigdy nie pada: czeka na nią skrypt, którego kontekst już skończono (ctx.wait).
@warning_ignore("unused_signal")
signal never

const CTX := preload("res://scripts/ui/trap_abilities/_ctx.gd")
const BASE := preload("res://scripts/ui/trap_abilities/_base.gd")
const FAMILY_COLOR := {
	&"mech": [Pal.STEEL, Pal.STEEL_DARK], &"tesla": [Pal.VOLT, Pal.VOLT_DARK],
	&"ecto": [Pal.GRACE, Pal.GRACE_DARK], &"seal": [Pal.ALARM, Pal.SCAB],
}
const EFFECT_PREFIX := "ability:"
const KEEP_MAX_S := 1.2  # tyle najdłużej zabity czeka na ctx.impact()
const AFTER_S := 2.0  # po walce resztki efektów jeszcze dogrywają
const NEW_S := 0.3  # świeży węzeł nie znika, zanim stan trafi do snapshotu
const SAY_S := 1.4
const SAY_RISE := 12.0
const SAY_UP := 30.0  # nad bryłą pułapki
const METER := Vector2(120, 12)
const U := 3.0
const MARK_PX := 2.0
const MARK_STEP := 30.0
const MARK_UP := 13.0
const MARK_UP_2 := 41.0  # rząd nad znakami TrapFx (osłabiony, spowolniony)
const FEET_BAND := 60.0
## Znaki stanów 11×11: # jasny, + ciemny.
const MARKS := {
	&"stun": [Pal.BONE, Pal.STEEL, [
		"...........", ".#..#..#...", "..#..#..#..", "...#..#..#.", "...#..#..#.", "..#..#..#..", ".#..#..#...",
		".#..#..#...", "..+..+..+..", "...+..+..+.", "..........."]],
	&"blind": [Pal.BONE, Pal.ALARM, [
		".........++", "........++.", "...###.++..", ".##...++##.", "#....++...#", "#...++#...#", ".##++...##.",
		"..++###....", ".++........", "++.........", "..........."]],
	&"burn": [Pal.ALARM, Pal.BONE, [
		".....#.....", "....##.....", "....###..#.", "..#.####.#.", ".##.######.", ".#########.", ".####+####.",
		".###+++###.", ".###+++###.", "..##+++##..", "...#####..."]],
	&"brittle": [Pal.STEEL, Pal.ALARM, [
		"#####+#####", "####++#####", "####+######", "#####++####", "######++###", ".####++###.", ".###++####.",
		"..##+####..", "..##++###..", "...##+##...", ".....#....."]],
}

var floor_view: FloorView
var wall: WallView
var trap_dir := "res://scripts/ui/trap_abilities/"  # testy podstawiają własne
var data_dir := "res://data/trap_ability_fx/"

var _under := Control.new()
var _mid := Control.new()
var _runs: Dictionary = {}  # id Maszyny → {ctx, fx}
var _kept: Dictionary = {}  # id Maszyny → {ids, t}
var _zones: Dictionary = {}  # id strefy → widok
var _follows: Array[Dictionary] = []  # {node, kind, id, opts, t}
var _says: Array[Dictionary] = []  # {node, t, y}
var _casting := -1  # pułapka, której skutki właśnie lecą (do końca klatki)
var _on := false
var _idle_t := 0.0
var _snap := {}


static func attach(world: Control, p_floor: FloorView, p_wall: WallView) -> Control:
	var h: Control = (load("res://scripts/ui/trap_abilities/_hub.gd") as GDScript).new()
	h.floor_view = p_floor
	h.wall = p_wall
	world.add_child(h)
	p_floor.add_child(h._mid)
	p_floor.add_child(h._under)
	p_floor.move_child(h._under, p_floor.decal_layer().get_index() + 1)
	return h


func _init() -> void:
	name = "TrapAbilityFx"
	_under.name = "TrapAbilityUnder"
	_mid.name = "TrapAbilityMid"
	for c: Control in [self, _under, _mid]:
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		c.size = TrapFx.AREA


func _ready() -> void:
	EventBus.trap_ability_cast.connect(_on_cast)
	EventBus.trap_ability_ended.connect(_on_ended)
	EventBus.zone_spawned.connect(_on_zone_spawned)
	EventBus.zone_hit.connect(_on_zone_hit)
	EventBus.zone_ended.connect(_on_zone_ended)
	EventBus.enemy_killed.connect(_on_killed)
	EventBus.trap_ability_ready.connect(_route.bind(&"trap_ability_ready", "machine"))
	EventBus.creature_status.connect(_route.bind(&"creature_status", "machine"))
	EventBus.creature_pushed.connect(_route.bind(&"creature_pushed", "machine"))
	EventBus.creature_jailed.connect(_route.bind(&"creature_jailed", "machine"))
	EventBus.creature_released.connect(_route.bind(&"creature_released", "machine"))
	EventBus.trap_buffed.connect(_route.bind(&"trap_buffed", "source"))
	EventBus.trap_hit.connect(func(p: Dictionary) -> void:
		if str(p.get("effect", "")).begins_with(EFFECT_PREFIX):
			_route(p, &"trap_hit", "machine"))
	EventBus.machine_repaired.connect(func(p: Dictionary) -> void:
		if str(p.get("by", "")) == "ability":
			_event(_casting, &"machine_repaired", p))
	for s: Signal in [EventBus.life_started, EventBus.life_ended, EventBus.run_loaded]:
		s.connect(func(_p: Dictionary) -> void: clear())


func _exit_tree() -> void:
	for id: int in _runs:
		_runs[id]["ctx"].dead = true


func clear() -> void:
	for id: int in _runs.keys():
		_drop(id)
	for id: int in _zones:
		if is_instance_valid(_zones[id]):
			(_zones[id] as Node).queue_free()
	_zones.clear()
	for s in _says:
		(s["node"] as Node).queue_free()
	_says.clear()
	_follows.clear()
	_snap = {}
	_on = false


# --- zdarzenia -------------------------------------------------------------------------------------------------

func _on_cast(p: Dictionary) -> void:
	var id := int(p["machine"])
	var run := _run(id)
	if run.is_empty():
		return
	var ctx: RefCounted = run["ctx"]
	_let_go(id)
	_casting = id
	ctx.still = Settings.reduce_motion
	ctx.payload = p
	ctx.duration_s = float(p.get("duration", 0.0))
	ctx.hit_done = false
	ctx.targets.clear()
	for vid: Variant in p.get("targets", []):
		_push_geom(ctx.targets, victim_geom(int(vid)))
	ctx.traps.clear()
	for mid: Variant in p.get("machines", []):
		_push_geom(ctx.traps, trap_geom(int(mid)))
	say(id, tr(str(DB.trap_ability(StringName(ctx.trap)).get("name_key", ""))), ctx.color)
	_play(run)


func _play(run: Dictionary) -> void:
	@warning_ignore("redundant_await")
	await run["fx"].play_cast(run["ctx"])
	if not run["ctx"].hit_done:
		run["ctx"].impact()


func _on_ended(p: Dictionary) -> void:
	var run: Dictionary = _runs.get(int(p["machine"]), {})
	if not run.is_empty():
		run["fx"].play_end(run["ctx"], str(p.get("reason", "")))


func _route(p: Dictionary, event: StringName, key: String) -> void:
	_event(int(p.get(key, -1)), event, p)


func _event(id: int, event: StringName, p: Dictionary) -> void:
	var run := _run(id)
	if not run.is_empty():
		run["fx"].on_event(run["ctx"], event, p)


## Zabity w chwili odpalenia stoi do uderzenia efektu.
func _on_killed(p: Dictionary) -> void:
	var id := int(p.get("machine", -1))
	if id != _casting or id < 0 or Settings.reduce_motion or not _runs.has(id) or _runs[id]["ctx"].hit_done:
		return
	var vid := int(p.get("victim", -1))
	var row: Dictionary = _kept.get_or_add(id, {"ids": [], "t": 0.0})
	row["ids"].append(vid)
	wall.keep[vid] = true


func _let_go(id: int) -> void:
	for vid: int in _kept.get(id, {}).get("ids", []):
		wall.keep.erase(vid)
	_kept.erase(id)


# --- bariery i strefy ------------------------------------------------------------------------------------------

func _on_zone_spawned(p: Dictionary) -> void:
	var run := _run(int(p.get("machine", -1)))
	if run.is_empty():
		return
	var v: Control = run["fx"].zone_view(run["ctx"], p)
	v.setup(run["ctx"], p)
	_zones[int(p.get("zone", p.get("id", -1)))] = v
	run["ctx"].add(v, v.layer)
	v.on_start()


func _on_zone_hit(p: Dictionary) -> void:
	var v := zone_view(int(p["zone"]))
	if v != null:
		v.hit(p)
	_route(p, &"zone_hit", "machine")


func _on_zone_ended(p: Dictionary) -> void:
	_end_zone(int(p["zone"]), str(p.get("reason", "")))


func _end_zone(id: int, reason: String) -> void:
	var v := zone_view(id)
	_zones.erase(id)
	if v != null:
		v.end(reason)


## Widok trwającej strefy (null = nie ma).
func zone_view(id: int) -> Control:
	var v: Variant = _zones.get(id, null)
	return v if is_instance_valid(v) else null


func _sync_zones(list: Array) -> void:
	var seen := {}
	for j: Dictionary in list:
		var id := int(j["id"])
		seen[id] = true
		if not _zones.has(id):  # wczytany zapis: strefa stoi, a zdarzenia nie było
			_on_zone_spawned(j)
		var v := zone_view(id)
		if v != null:
			v.sync(j)
	for id: int in _zones.keys():
		var v := zone_view(id)
		if v == null or not seen.has(id) and v.t > NEW_S:
			_end_zone(id, "gone")


# --- skrypty pułapek -------------------------------------------------------------------------------------------

func has_fx(trap: String) -> bool:
	return ResourceLoader.exists(trap_dir + trap + ".gd")


## Kontekst i skrypt tej sztuki; {} – nie widać jej na posadzce.
func _run(id: int) -> Dictionary:
	if _runs.has(id):
		return _runs[id]
	var v := floor_view.view(id)
	if v == null:
		return {}
	var c := CTX.new()
	c.hub = self
	c.machine = id
	c.trap = str(v.machine.get("def", ""))
	c.family = StringName(str(v.machine.get("family", "")))
	var tint: Array = FAMILY_COLOR.get(c.family, FAMILY_COLOR[&"mech"])
	c.color = tint[0]
	c.color_dark = tint[1]
	c.under = _under
	c.mid = _mid
	c.over = self
	c.still = Settings.reduce_motion
	c.snap = _snap
	c.cfg = _config(c.trap)
	c.impacted.connect(_let_go.bind(id))
	_runs[id] = {"ctx": c, "fx": _script(c.trap).new()}
	return _runs[id]


func _script(trap: String) -> GDScript:
	if has_fx(trap):
		var s := load(trap_dir + trap + ".gd") as GDScript
		if s != null and s.can_instantiate():
			return s
		push_warning("trap_abilities: %s.gd się nie wczytuje" % trap)
	return BASE


func _config(trap: String) -> Dictionary:
	var path := data_dir + trap + ".json"
	if not FileAccess.file_exists(path):
		return {}
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if d is Dictionary:
		return d
	push_warning("trap_ability_fx: nieczytelny %s" % path)
	return {}


func _drop(id: int) -> void:
	var run: Dictionary = _runs[id]
	_runs.erase(id)
	run["ctx"].kill()
	_let_go(id)


# --- co klatkę -------------------------------------------------------------------------------------------------

## Z Piwnicy: cały snapshot ({} – nic).
func sync(snap: Dictionary) -> void:
	_snap = snap
	_on = not snap.is_empty() and Run.phase != null and Run.phase.is_fighting()
	if snap.is_empty():
		return
	var here := {}
	for m: Dictionary in snap.get("machines", []):
		var id := int(m["id"])
		here[id] = true
		if _on and not _runs.has(id) and not (m.get("ability", {}) as Dictionary).is_empty():
			_run(id)
		if _runs.has(id):
			_runs[id]["ctx"].snap = snap
			if _on:
				_runs[id]["fx"].sync(_runs[id]["ctx"], m)
	for id: int in _runs.keys():
		if not here.has(id):
			_drop(id)
	_sync_zones(snap.get("zones", []))


func _process(delta: float) -> void:
	_casting = -1
	_idle_t = 0.0 if _on else _idle_t + delta
	if _idle_t > AFTER_S:
		for id: int in _runs.keys():
			_drop(id)
	for id: int in _kept.keys():
		_kept[id]["t"] = float(_kept[id]["t"]) + delta
		if float(_kept[id]["t"]) > KEEP_MAX_S:
			_let_go(id)
	for f in _follows.duplicate():
		_tick_follow(f, delta)
	for s in _says.duplicate():
		s["t"] = float(s["t"]) + delta
		var n := s["node"] as Control
		if not Settings.reduce_motion:
			n.position.y = roundf(float(s["y"]) - SAY_RISE * minf(1.0, float(s["t"]) / SAY_S * 3.0))
		if float(s["t"]) >= SAY_S:
			n.queue_free()
			_says.erase(s)
	queue_redraw()


## Przyklejenie węzła do stwora albo pułapki (ctx.follow_*).
func follow(n: Node, kind: String, id: int, opts: Dictionary) -> void:
	var f := {"node": n, "kind": kind, "id": id, "opts": opts, "t": 0.0}
	_follows.append(f)
	_tick_follow(f, 0.0)


func _tick_follow(f: Dictionary, delta: float) -> void:
	if not is_instance_valid(f["node"]):
		_follows.erase(f)
		return
	f["t"] = float(f["t"]) + delta
	var o: Dictionary = f["opts"]
	var id := int(f["id"])
	var is_victim := str(f["kind"]) == "victim"
	var g := victim_geom(id) if is_victim else trap_geom(id)
	var over := g.is_empty() or float(f["t"]) > float(o.get("seconds", INF))
	if not over and float(f["t"]) > NEW_S:
		if is_victim and o.has("status"):
			over = not _has_id(victim_json(id).get("statuses", []), str(o["status"]))
		elif not is_victim and o.has("buff"):
			over = not _has_id(machine_json(id).get("buffs", []), str(o["buff"]))
	if over:
		(f["node"] as Node).queue_free()
		_follows.erase(f)
		return
	f["node"].position = CTX.snapped2((g[str(o["at"])] as Vector2) + o.get("offset", Vector2.ZERO))


static func _has_id(list: Array, id: String) -> bool:
	return list.any(func(d: Dictionary) -> bool: return str(d["id"]) == id)


## Dymek nad pułapką; nowy zastępuje poprzedni tej samej.
func say(id: int, text: String, edge: Color) -> void:
	var g := trap_geom(id)
	if g.is_empty() or text == "":
		return
	for s in _says.duplicate():
		if int(s["id"]) == id:
			(s["node"] as Node).queue_free()
			_says.erase(s)
	var box := SchemBits.box(Pal.VOID, 3, Vector4(8, 4, 8, 4), edge)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := UiBits.label(text, &"LabelLabel", Pal.BONE)
	l.uppercase = true
	box.add_child(l)
	box.z_index = 1
	add_child(box)
	box.reset_size()
	var f := field_rect()
	var at := (g["head"] as Vector2) - Vector2(box.size.x * 0.5, SAY_UP + box.size.y)
	box.position = Vector2(clampf(at.x, f.position.x + U, f.end.x - box.size.x - U), at.y).round()
	_says.append({"id": id, "node": box, "t": 0.0, "y": box.position.y})


# --- geometria (świat) -----------------------------------------------------------------------------------------

func trap_geom(id: int) -> Dictionary:
	var v := floor_view.view(id)
	if v == null:
		return {}
	var art := v.art_node()
	var body := Rect2(v.position + art.position, art.size)
	var cells: Array = v.machine.get("cells", [])
	var bar := v.health.bar_rect()
	return {"id": id, "def": str(v.machine.get("def", "")), "rect": body, "center": body.get_center().round(),
		"feet": v.position + MachineView.V6_BASE, "muzzle": v.muzzle_point().round(),
		"head": v.position + Vector2(MachineView.SIZE.x * 0.5, bar.position.y),
		"cell": int(cells[0]) if not cells.is_empty() else -1}


func trap_on_cell(cell: int) -> Dictionary:
	for m: Dictionary in _snap.get("machines", []) if not _snap.is_empty() else SurvivorBits.state().get("machines", []):
		if (m.get("cells", []) as Array).has(cell):
			return trap_geom(int(m["id"]))
	return {}


func victim_geom(id: int) -> Dictionary:
	var r := wall.victim_box(id)
	if not r.has_area():
		return {}
	return {"id": id, "rect": r, "chest": TrapFx._chest(r), "feet": TrapFx._feet(r),
		"head": Vector2(r.get_center().x, r.position.y).round(), "boss": wall.is_boss(id)}


func all_victims() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for vid in wall.victim_ids():
		_push_geom(out, victim_geom(vid))
	return out


static func _push_geom(to: Array[Dictionary], g: Dictionary) -> void:
	if not g.is_empty():
		to.append(g)


func cell_rect(cell: int) -> Rect2:
	var cells: Array = ((_snap if not _snap.is_empty() else SurvivorBits.state()).get("floor", {}) as Dictionary)\
		.get("cells", [])
	if cell < 0 or cell >= cells.size():
		return Rect2()
	return Rect2(float(cells[cell]["x"]), float(cells[cell]["y"]), float(DB.balance.get_value("floor.cell_w_px", 0)),
		float(DB.balance.get_value("floor.cell_h_px", 0)))


func ring_feet(ring: int) -> Vector2:
	return WallView.ring_feet(ring)


## Lewy koniec linii przy tylnej ścianie (szyna pieczęci Archiwum) – stały, niezależny od stworów.
func back_line() -> Vector2:
	return Vector2(WallView.RING_X[0], WallView.VICTIM_FEET_Y)


func field_rect() -> Rect2:
	return floor_view.bg_rect()


func ground_rect() -> Rect2:
	return WallView.lane().grow_individual(0, FEET_BAND * 0.5, 0, FEET_BAND * 0.5)


func machine_json(id: int) -> Dictionary:
	for m: Dictionary in _snap.get("machines", []):
		if int(m["id"]) == id:
			return m
	return {}


func victim_json(id: int) -> Dictionary:
	for v: Variant in (_snap.get("chute", {}) as Dictionary).get("rings", []):
		if v != null and int(v["id"]) == id:
			return v
	return {}


# --- rysunek wspólny -------------------------------------------------------------------------------------------

func _draw() -> void:
	for id: int in _zones:
		var v := zone_view(id)
		if v != null and v.show_meter and v.hp_max > 0:
			_draw_meter(v.meter_at(), v.hp_part(), v.ctx.color)
	if not _on:
		return
	for v: Variant in (_snap.get("chute", {}) as Dictionary).get("rings", []):
		if v != null and not (v.get("statuses", []) as Array).is_empty():
			_draw_marks(v)


## Życie bariery: szerszy i niższy niż pasek pułapki, stalowy, krawędź w barwie rodziny.
func _draw_meter(at: Vector2, part: float, edge: Color) -> void:
	var r := Rect2((at - METER * 0.5).round(), METER)
	draw_rect(Rect2(r.position + Vector2(U, U), METER), Color(Pal.INK, 0.6))
	draw_rect(r, Pal.VOID)
	draw_rect(r.grow_individual(-U, 0, -U, 0), edge)
	draw_rect(r.grow_individual(0, -U, 0, -U), edge)
	var box := r.grow(-U)
	draw_rect(box, Pal.VOID_DEEP)
	draw_rect(Rect2(box.position, Vector2(snappedf(box.size.x * part, U), box.size.y)), Pal.STEEL)


func _draw_marks(d: Dictionary) -> void:
	var r := wall.victim_box(int(d["id"]))
	if not r.has_area():
		return
	var ids: Array[StringName] = []
	for s: Dictionary in d["statuses"]:
		if MARKS.has(StringName(str(s["id"]))):
			ids.append(StringName(str(s["id"])))
	var up := MARK_UP_2 if bool(d.get("weakened", false)) or bool(d.get("slowed", false)) else MARK_UP
	for i in ids.size():
		var x := r.get_center().x + (i - (ids.size() - 1) * 0.5) * MARK_STEP
		_draw_mark(ids[i], CTX.snapped2(Vector2(x, r.position.y - up)))


## Znak na ciemnym obrysie; `at` = środek dolnej krawędzi.
func _draw_mark(id: StringName, at: Vector2) -> void:
	var spec: Array = MARKS[id]
	var rows: Array = spec[2]
	var from := at - Vector2(str(rows[0]).length() * 0.5, rows.size()) * MARK_PX
	from = CTX.snapped2(from)
	for pass_i in 2:
		for y in rows.size():
			var line := str(rows[y])
			for x in line.length():
				if line[x] == ".":
					continue
				var px := Rect2(from + Vector2(x, y) * MARK_PX, Vector2(MARK_PX, MARK_PX))
				if pass_i == 0:
					draw_rect(px.grow(MARK_PX), Pal.VOID)
				else:
					draw_rect(px, spec[0] if line[x] == "#" else spec[1])
