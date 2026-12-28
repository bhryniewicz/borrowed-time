# Dozorca kotlowni. LATARNIA: Maszyny w promieniu light_radius_px od bossa sa wylaczone, dopoki stoi obok (najblizsze
# najpierw; min_working zawsze zostaje). Utrata burst_pct zycia w burst_window_s gasi ja na out_s.
# ZAWORY: valve_count Maszyn od lewej ma numery 1..n (widac przed PLAY); po kolei traca zasilanie na valve_closed_s.
# Zgaszona latarnia przerywa zakrecanie i zatrzymuje zegar zaworow. Zdarzenia (boss_ability_fired.ability): light_on,
# light_out, light_dim, valve_closed, valve_stopped.
extends RefCounted

const Clock := preload("res://scripts/systems/boss_abilities/_clock.gd")
const PHASE_IDLE := "idle"
const PHASE_LIGHTING := "lighting"
const PHASE_LIT := "lit"
const PHASE_OUT := "out"
const WHY_LIGHT := "light"
const WHY_VALVE_NEXT := "valve_next"
const WHY_VALVE_CLOSED := "valve_closed"
const NONE := -1
const PCT := 100.0

var ctx: Dictionary = {}
var cfg: Dictionary = {}
var fighting: bool = false
## Do zapalenia latarni (0 = swieci); steady_left: jeszcze nie da sie jej zgasic.
var flame_left: float = 0.0
var steady_left: float = 0.0
var pulse_left: float = 0.0
## Maszyny wylaczone swiatlem przy ostatnim sprawdzeniu.
var dimmed: Array[int] = []
## Numery zaworow: id Maszyn od lewej, ustalone na starcie walki.
var order: Array[int] = []
var cursor: int = 0
## Do nastepnej zapowiedzi zaworu; valve_id >= 0 = trwa zapowiedz (valve_left do skutku).
var valve_wait: float = 0.0
var valve_id: int = NONE
var valve_left: float = 0.0
var closed_id: int = NONE
var closed_left: float = 0.0
var last_hp: float = 0.0
## Swieze straty zycia bossa: [ile, ile sekund jeszcze sie licza].
var losses: Array = []


func setup(p_ctx: Dictionary, p_cfg: Dictionary) -> void:
	ctx = p_ctx
	cfg = p_cfg


func preview() -> Array:
	return [
		{"icon": cfg["icon_light"], "text_key": cfg["light_text_key"], "args": {"n": int(cfg["min_working"])}},
		{"icon": cfg["icon_burst"], "text_key": cfg["burst_text_key"], "args": {
			"pct": roundi(_f("burst_pct") * PCT), "window": int(cfg["burst_window_s"]), "s": int(cfg["out_s"]),
			"hold": int(cfg["steady_s"])}},
		{"icon": cfg["icon_valve"], "text_key": cfg["valve_text_key"], "args": {
			"n": int(cfg["valve_count"]), "every": int(cfg["valve_every_s"]), "s": int(cfg["valve_closed_s"])}},
	]


func on_fight_start() -> void:
	fighting = true
	order = _leftmost()
	cursor = 0
	valve_wait = _f("valve_first_s")
	last_hp = ctx.boss_hp.call()
	flame_left = _f("light_lead_s")
	_announce_light()


func tick(dt: float) -> void:
	steady_left = maxf(0.0, Clock.down(steady_left, dt))
	_tick_losses(dt)
	_tick_closed(dt)
	if flame_left > 0.0:
		_tick_flame(dt)
		return
	_tick_light(dt)
	_tick_valve(dt)


func on_hp_changed(hp: float, hp_max: float) -> void:
	var lost := last_hp - hp
	last_hp = hp
	if lost <= 0.0 or flame_left > 0.0 or steady_left > 0.0:
		return
	losses.append([lost, _f("burst_window_s")])
	if _burst() >= hp_max * _f("burst_pct"):
		_put_out()


func on_fight_end(_won: bool) -> void:
	fighting = false
	flame_left = 0.0
	dimmed = []
	losses = []
	valve_id = NONE
	closed_id = NONE
	closed_left = 0.0


## Stan dla UI; dziala tez przed PLAY (phase idle, numery zaworow wg biezacego ustawienia Maszyn).
func snapshot() -> Dictionary:
	var hp_max: float = ctx.boss_hp_max.call()
	return {"phase": _phase(), "radius_px": _f("light_radius_px"), "flame_left_s": flame_left,
		"next_in_s": valve_left if valve_id != NONE else valve_wait + _f("valve_lead_s") if fighting else 0.0,
		"targets": _targets(), "valves": _valves(),
		"burst": {"lost": _burst(), "need": hp_max * _f("burst_pct"), "steady_left_s": steady_left}}


func to_dict() -> Dictionary:
	return {"fighting": fighting, "flame_left": flame_left, "steady_left": steady_left, "pulse_left": pulse_left,
		"dimmed": dimmed.duplicate(), "order": order.duplicate(), "cursor": cursor, "valve_wait": valve_wait,
		"valve_id": valve_id, "valve_left": valve_left, "closed_id": closed_id, "closed_left": closed_left,
		"last_hp": last_hp, "losses": losses.duplicate(true)}


func from_dict(d: Dictionary) -> void:
	fighting = bool(d.get("fighting", false))
	flame_left = float(d.get("flame_left", 0.0))
	steady_left = float(d.get("steady_left", 0.0))
	pulse_left = float(d.get("pulse_left", 0.0))
	dimmed = _ints(d.get("dimmed", []))
	order = _ints(d.get("order", []))
	cursor = int(d.get("cursor", 0))
	valve_wait = float(d.get("valve_wait", 0.0))
	valve_id = int(d.get("valve_id", NONE))
	valve_left = float(d.get("valve_left", 0.0))
	closed_id = int(d.get("closed_id", NONE))
	closed_left = float(d.get("closed_left", 0.0))
	last_hp = float(d.get("last_hp", 0.0))
	losses = (d.get("losses", []) as Array).duplicate(true)


# --- latarnia ----------------------------------------------------------------------------------------------------

func _phase() -> String:
	if not fighting:
		return PHASE_IDLE
	if flame_left <= 0.0:
		return PHASE_LIT
	return PHASE_LIGHTING if flame_left <= _f("light_lead_s") else PHASE_OUT


func _tick_flame(dt: float) -> void:
	var lead := _f("light_lead_s")
	var before := flame_left
	flame_left = maxf(0.0, Clock.down(flame_left, dt))
	if before > lead and flame_left <= lead:
		_announce_light()
	if flame_left <= 0.0:
		pulse_left = 0.0
		ctx.emit.call("light_on", {"radius_px": _f("light_radius_px")})


func _announce_light() -> void:
	ctx.announce.call(cfg["light_warn_key"], {"ability": WHY_LIGHT, "s": int(cfg["light_lead_s"])}, _f("light_lead_s"))


func _tick_light(dt: float) -> void:
	pulse_left = Clock.down(pulse_left, dt)
	if pulse_left > 0.0:
		return
	pulse_left = _f("pulse_s")
	var now: Array[int] = []
	for id: int in _in_light():
		if ctx.hold_machine.call(id):
			now.append(id)
			if not dimmed.has(id):
				ctx.emit.call("light_dim", {"machine": id})
	_release(dimmed.filter(func(id: int) -> bool: return not now.has(id)))
	dimmed = now


func _release(ids: Array) -> void:
	for id: int in ids:
		ctx.release_machine.call(id)


## Sprawne Maszyny w swietle, od najblizszej; tyle, zeby poza swiatlem i zaworem dzialalo jeszcze min_working.
func _in_light() -> Array[int]:
	var at: Vector2 = ctx.boss_pos.call()
	var out: Array[int] = []
	if not at.is_finite():
		return out
	var rows: Array = _alive().filter(func(m: Dictionary) -> bool: return int(m["index"]) != closed_id)
	var room := rows.size() - int(cfg["min_working"])
	rows = rows.filter(func(m: Dictionary) -> bool: return _dist(m, at) <= _f("light_radius_px"))
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return _dist(a, at) < _dist(b, at))
	for m: Dictionary in rows.slice(0, maxi(0, room)):
		out.append(int(m["index"]))
	return out


func _put_out() -> void:
	flame_left = _f("out_s")
	steady_left = flame_left + _f("steady_s")
	_release(dimmed)
	dimmed = []
	losses = []
	ctx.emit.call("light_out", {"duration_s": flame_left})
	if valve_id != NONE:
		ctx.cancel_announce.call("valve")
		ctx.emit.call("valve_stopped", {"machine": valve_id})
		valve_id = NONE


func _burst() -> float:
	var sum := 0.0
	for l: Array in losses:
		sum += float(l[0])
	return sum


func _tick_losses(dt: float) -> void:
	for l: Array in losses:
		l[1] = Clock.down(l[1], dt)
	losses = losses.filter(func(l: Array) -> bool: return float(l[1]) > 0.0)


# --- zawory ------------------------------------------------------------------------------------------------------

func _tick_closed(dt: float) -> void:
	closed_left = maxf(0.0, Clock.down(closed_left, dt))
	if closed_left <= 0.0:
		closed_id = NONE


func _tick_valve(dt: float) -> void:
	if valve_id != NONE:
		valve_left = Clock.down(valve_left, dt)
		if valve_left <= 0.0:
			_close_valve()
		return
	valve_wait = Clock.down(valve_wait, dt)
	if valve_wait > 0.0:
		return
	valve_wait = _f("valve_every_s") - _f("valve_lead_s")
	valve_id = _next_valve()
	if valve_id != NONE:
		valve_left = _f("valve_lead_s")
		ctx.announce.call(cfg["valve_warn_key"], {"ability": "valve", "machine": valve_id,
			"n": order.find(valve_id) + 1, "s": int(cfg["valve_lead_s"])}, valve_left)


## Nastepna sprawna Maszyna z numerem (NONE = nie ma albo nie zostaloby min_working).
func _next_valve() -> int:
	var alive := _alive().map(func(m: Dictionary) -> int: return int(m["index"]))
	if alive.size() <= int(cfg["min_working"]):
		return NONE
	for _i in order.size():
		var id := order[cursor % order.size()]
		cursor = (cursor + 1) % order.size()
		if alive.has(id):
			return id
	return NONE


func _close_valve() -> void:
	var id := valve_id
	valve_id = NONE
	var enough := _alive().size() > int(cfg["min_working"])
	var done: bool = enough and ctx.disable_machine.call(id, _f("valve_closed_s"))
	if done:
		closed_id = id
		closed_left = _f("valve_closed_s")
		pulse_left = 0.0  # swiatlo od razu liczy na nowo, ile moze zgasic
	ctx.emit.call("valve_closed", {"machine": id, "duration_s": _f("valve_closed_s"), "applied": done})


func _leftmost() -> Array[int]:
	var rows := _alive()
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return a["x"] < b["x"] or (a["x"] == b["x"] and a["y"] < b["y"]))
	return _ints(rows.slice(0, int(cfg["valve_count"])).map(func(m: Dictionary) -> int: return int(m["index"])))


# --- odczyt ------------------------------------------------------------------------------------------------------

func _valves() -> Array:
	var ids := order if fighting else _leftmost()
	return range(ids.size()).map(func(i: int) -> Dictionary: return {"index": ids[i], "n": i + 1})


func _targets() -> Array:
	var out: Array = []
	for id: int in dimmed:
		out.append({"index": id, "why": WHY_LIGHT, "left_s": 0.0})
	if valve_id != NONE:
		out.append({"index": valve_id, "why": WHY_VALVE_NEXT, "left_s": valve_left})
	if closed_id != NONE:
		out.append({"index": closed_id, "why": WHY_VALVE_CLOSED, "left_s": closed_left})
	return out


func _alive() -> Array:
	return (ctx.machines.call() as Array).filter(func(m: Dictionary) -> bool: return m["alive"])


func _f(key: String) -> float:
	return float(cfg[key])


static func _dist(m: Dictionary, at: Vector2) -> float:
	return at.distance_to(Vector2(m["x"], m["y"]))


static func _ints(raw: Array) -> Array[int]:
	var out: Array[int] = []
	for v: Variant in raw:
		out.append(int(v))
	return out
